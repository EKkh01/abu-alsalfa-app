package services

import (
	"errors"
	"math"
	"time"

	"abu-alsalfa/internal/database"
	"abu-alsalfa/internal/models"

	"github.com/google/uuid"
)

// DrawSlot يمثل فتحة واحدة في القرعة
type DrawSlot struct {
	MemberID   uuid.UUID
	MemberName string
	ShareCount float64
	IsHalfPair bool // هل هذا ضمن زوج نصف سهم؟
}

// DrawService يدير منطق القرعة الذكي
type DrawService struct{}

// GetRemainingSlots يجلب المشتركين المتبقين للقرعة مع مضاعفة الأسهم
// - سهم كامل: فتحة واحدة
// - سهمين: فتحتان (نفس الاسم يظهر مرتين)
// - نصف سهم مشترك: فتحة واحدة مشتركة بين شخصين
func (s *DrawService) GetRemainingSlots(salfaID uuid.UUID) ([]DrawSlot, error) {
	var members []models.Member
	if err := database.DB.Where("salfa_id = ? AND is_drawn = false", salfaID).
		Find(&members).Error; err != nil {
		return nil, err
	}

	var slots []DrawSlot
	processedHalfPairs := map[uuid.UUID]bool{}

	for _, m := range members {
		// تجاهل نصف سهم إذا كان قد تمت معالجة شريكه
		if m.ShareCount == 0.5 && m.PartnerMemberID != nil {
			if processedHalfPairs[*m.PartnerMemberID] {
				continue
			}
			processedHalfPairs[m.ID] = true

			// جلب اسم الشريك
			partnerName := s.getPartnerName(*m.PartnerMemberID)
			combinedName := m.Name + " / " + partnerName
			slots = append(slots, DrawSlot{
				MemberID:   m.ID,
				MemberName: combinedName,
				ShareCount: 0.5,
				IsHalfPair: true,
			})
			continue
		}

		// سهم كامل = فتحة واحدة
		// سهمين = فتحتان
		count := int(math.Round(m.ShareCount))
		if count < 1 {
			count = 1
		}
		for i := 0; i < count; i++ {
			slots = append(slots, DrawSlot{
				MemberID:   m.ID,
				MemberName: m.Name,
				ShareCount: m.ShareCount,
			})
		}
	}

	return slots, nil
}

func (s *DrawService) getPartnerName(partnerID uuid.UUID) string {
	var partner models.Member
	if err := database.DB.First(&partner, "id = ?", partnerID).Error; err != nil {
		return "شريك"
	}
	return partner.Name
}

// RecordDraw يسجّل نتيجة سحب واحد
func (s *DrawService) RecordDraw(salfaID, memberID uuid.UUID, drawOrder int) (*models.DrawResult, error) {
	// جلب بيانات السلفة
	var salfa models.Salfa
	if err := database.DB.First(&salfa, "id = ?", salfaID).Error; err != nil {
		return nil, errors.New("السلفة غير موجودة")
	}

	// جلب بيانات المشترك
	var member models.Member
	if err := database.DB.First(&member, "id = ? AND salfa_id = ?", memberID, salfaID).Error; err != nil {
		return nil, errors.New("المشترك غير موجود")
	}

	if member.IsDrawn {
		return nil, errors.New("هذا المشترك تم سحبه مسبقاً")
	}

	// حساب شهر الاستلام: البداية + (drawOrder - 1) شهر
	receiveMonth := salfa.StartDate.AddDate(0, drawOrder-1, 0)
	// نضبطها على أول اليوم من الشهر
	receiveMonth = time.Date(receiveMonth.Year(), receiveMonth.Month(), 1, 0, 0, 0, 0, receiveMonth.Location())

	// حساب المبلغ (نصف السهم = نصف المبلغ)
	receiveAmount := salfa.TotalShareAmount * member.ShareCount

	// إنشاء نتيجة القرعة
	result := &models.DrawResult{
		SalfaID:       salfaID,
		MemberID:      memberID,
		DrawOrder:     drawOrder,
		ReceiveMonth:  receiveMonth,
		ReceiveAmount: receiveAmount,
		IsConfirmed:   true,
		DrawnAt:       time.Now(),
	}

	if err := database.DB.Create(result).Error; err != nil {
		return nil, err
	}

	// تحديث حالة المشترك
	if err := database.DB.Model(&member).Update("is_drawn", true).Error; err != nil {
		return nil, err
	}

	// إذا كان نصف سهم مشترك، نحدّث الشريك أيضاً
	if member.ShareCount == 0.5 && member.PartnerMemberID != nil {
		partnerResult := &models.DrawResult{
			SalfaID:       salfaID,
			MemberID:      *member.PartnerMemberID,
			DrawOrder:     drawOrder,
			ReceiveMonth:  receiveMonth,
			ReceiveAmount: receiveAmount,
			IsConfirmed:   true,
			DrawnAt:       time.Now(),
		}
		database.DB.Create(partnerResult)
		database.DB.Model(&models.Member{}).
			Where("id = ?", member.PartnerMemberID).
			Update("is_drawn", true)
	}

	database.DB.Preload("Member").First(result, "id = ?", result.ID)
	return result, nil
}

// GetNextDrawOrder يجلب رقم الدور التالي في القرعة
func (s *DrawService) GetNextDrawOrder(salfaID uuid.UUID) int {
	var count int64
	database.DB.Model(&models.DrawResult{}).
		Where("salfa_id = ?", salfaID).
		Count(&count)
	return int(count) + 1
}

// GetTimeline يجلب جدول الاستلام الكامل للسلفة
func (s *DrawService) GetTimeline(salfaID uuid.UUID) ([]models.DrawResult, error) {
	var results []models.DrawResult
	err := database.DB.
		Preload("Member").
		Where("salfa_id = ?", salfaID).
		Order("draw_order ASC").
		Find(&results).Error
	return results, err
}

// ConfirmLastMember يؤكد المشترك الأخير بدون قرعة
func (s *DrawService) ConfirmLastMember(salfaID uuid.UUID) (*models.DrawResult, error) {
	slots, err := s.GetRemainingSlots(salfaID)
	if err != nil {
		return nil, err
	}

	// يجب أن يتبقى مشترك واحد فقط
	uniqueMembers := map[uuid.UUID]bool{}
	for _, slot := range slots {
		uniqueMembers[slot.MemberID] = true
	}

	if len(uniqueMembers) != 1 {
		return nil, errors.New("لا يمكن تأكيد المركز الأخير إلا إذا تبقى مشترك واحد")
	}

	lastMemberID := slots[0].MemberID
	nextOrder := s.GetNextDrawOrder(salfaID)

	return s.RecordDraw(salfaID, lastMemberID, nextOrder)
}

// ToggleReceived يبدل حالة استلام المبلغ
func (s *DrawService) ToggleReceived(resultID uuid.UUID) (*models.DrawResult, error) {
	var result models.DrawResult
	if err := database.DB.First(&result, "id = ?", resultID).Error; err != nil {
		return nil, errors.New("نتيجة القرعة غير موجودة")
	}
	result.IsReceived = !result.IsReceived
	if err := database.DB.Save(&result).Error; err != nil {
		return nil, err
	}
	database.DB.Preload("Member").First(&result, "id = ?", result.ID)
	return &result, nil
}

var Draw = &DrawService{}
