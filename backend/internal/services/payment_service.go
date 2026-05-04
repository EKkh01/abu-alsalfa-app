package services

import (
	"errors"
	"time"

	"abu-alsalfa/internal/database"
	"abu-alsalfa/internal/models"

	"github.com/google/uuid"
)

type PaymentService struct{}

// GenerateMonthlyPayments ينشئ سجلات الدفع لكل المشتركين لشهر معين
func (s *PaymentService) GenerateMonthlyPayments(salfaID uuid.UUID, monthDate time.Time) error {
	// جلب السلفة
	var salfa models.Salfa
	if err := database.DB.First(&salfa, "id = ?", salfaID).Error; err != nil {
		return errors.New("السلفة غير موجودة")
	}

	// جلب المشتركين
	var members []models.Member
	database.DB.Where("salfa_id = ? AND deleted_at IS NULL", salfaID).Find(&members)

	// تطبيع التاريخ لأول اليوم من الشهر
	normalizedMonth := time.Date(monthDate.Year(), monthDate.Month(), 1, 0, 0, 0, 0, monthDate.Location())

	for _, m := range members {
		// التحقق من عدم وجود دفعة سابقة لنفس الشهر
		var existing models.Payment
		result := database.DB.Where("salfa_id = ? AND member_id = ? AND month_date = ?",
			salfaID, m.ID, normalizedMonth).First(&existing)

		if result.Error == nil {
			continue // الدفعة موجودة مسبقاً
		}

		amountDue := salfa.MonthlyInstallment * m.ShareCount
		payment := models.Payment{
			SalfaID:   salfaID,
			MemberID:  m.ID,
			MonthDate: normalizedMonth,
			AmountDue: amountDue,
			Status:    models.PaymentStatusPending,
		}
		database.DB.Create(&payment)
	}

	return nil
}

// MarkAsPaid يسجّل دفعة مشترك
func (s *PaymentService) MarkAsPaid(paymentID uuid.UUID, amountPaid float64, notes string) (*models.Payment, error) {
	var payment models.Payment
	if err := database.DB.First(&payment, "id = ?", paymentID).Error; err != nil {
		return nil, errors.New("الدفعة غير موجودة")
	}

	now := time.Now()
	payment.AmountPaid = amountPaid
	payment.Status = models.PaymentStatusPaid
	payment.PaidAt = &now
	payment.Notes = notes

	if err := database.DB.Save(&payment).Error; err != nil {
		return nil, err
	}

	return &payment, nil
}

// MarkAsUnpaid يلغي تسجيل دفعة مشترك
func (s *PaymentService) MarkAsUnpaid(paymentID uuid.UUID) (*models.Payment, error) {
	var payment models.Payment
	if err := database.DB.First(&payment, "id = ?", paymentID).Error; err != nil {
		return nil, errors.New("الدفعة غير موجودة")
	}

	payment.AmountPaid = 0
	payment.Status = models.PaymentStatusPending
	payment.PaidAt = nil
	payment.Notes = ""

	if err := database.DB.Save(&payment).Error; err != nil {
		return nil, err
	}

	return &payment, nil
}

// GetMonthPayments يجلب دفعات شهر معين لسلفة
func (s *PaymentService) GetMonthPayments(salfaID uuid.UUID, monthDate time.Time) ([]models.Payment, error) {
	normalizedMonth := time.Date(monthDate.Year(), monthDate.Month(), 1, 0, 0, 0, 0, monthDate.Location())

	var payments []models.Payment
	err := database.DB.
		Preload("Member").
		Where("salfa_id = ? AND month_date = ?", salfaID, normalizedMonth).
		Order("created_at ASC").
		Find(&payments).Error
	return payments, err
}

// GetMonthSummary يجلب ملخص الدفعات لشهر معين
type MonthSummary struct {
	TotalMembers int     `json:"total_members"`
	PaidCount    int     `json:"paid_count"`
	PendingCount int     `json:"pending_count"`
	TotalDue     float64 `json:"total_due"`
	TotalPaid    float64 `json:"total_paid"`
}

func (s *PaymentService) GetMonthSummary(salfaID uuid.UUID, monthDate time.Time) MonthSummary {
	payments, _ := s.GetMonthPayments(salfaID, monthDate)
	summary := MonthSummary{TotalMembers: len(payments)}
	for _, p := range payments {
		summary.TotalDue += p.AmountDue
		summary.TotalPaid += p.AmountPaid
		if p.Status == models.PaymentStatusPaid {
			summary.PaidCount++
		} else {
			summary.PendingCount++
		}
	}
	return summary
}

var Payments = &PaymentService{}
