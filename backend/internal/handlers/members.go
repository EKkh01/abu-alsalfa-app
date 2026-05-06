package handlers

import (
	"net/http"

	"abu-alsalfa/internal/database"
	"abu-alsalfa/internal/models"

	"github.com/gin-gonic/gin"
	"github.com/google/uuid"
)

type MemberHandler struct{}

// AddMember - POST /api/salafs/:id/members
func (h *MemberHandler) AddMember(c *gin.Context) {
	salfaID, err := uuid.Parse(c.Param("id"))
	if err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "معرف السلفة غير صحيح"})
		return
	}

	var req struct {
		Name            string     `json:"name" binding:"required"`
		Phone           string     `json:"phone"`
		ShareCount      float64    `json:"share_count" binding:"required"`
		PartnerMemberID *uuid.UUID `json:"partner_member_id"` // لنصف السهم المشترك
	}

	if err := c.ShouldBindJSON(&req); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "البيانات غير صحيحة"})
		return
	}

	// --- التحقق من قيود النسخة المجانية للمشتركين ---
	var salfa models.Salfa
	if err := database.DB.First(&salfa, "id = ?", salfaID).Error; err == nil {
		var creator models.User
		database.DB.First(&creator, "id = ?", salfa.CreatedByID)

		if !creator.IsVIP {
			var currentMembersCount int64
			database.DB.Model(&models.Member{}).Where("salfa_id = ?", salfaID).Count(&currentMembersCount)
			if currentMembersCount >= 5 {
				c.JSON(http.StatusForbidden, gin.H{
					"error": "الحد الأقصى للمشتركين في السلفة الواحدة للنسخة المجانية هو 5 أشخاص. يرجى الاشتراك لزيادة العدد. 👥",
				})
				return
			}
		}
	}

	// التحقق من قيم السهم المسموح بها
	validShares := map[float64]bool{0.5: true, 1.0: true, 2.0: true}
	if !validShares[req.ShareCount] {
		c.JSON(http.StatusBadRequest, gin.H{"error": "قيمة السهم يجب أن تكون 0.5 أو 1.0 أو 2.0"})
		return
	}

	// إذا كان نصف سهم وتم تحديد شريك، تحقق من وجوده
	if req.ShareCount == 0.5 && req.PartnerMemberID != nil {
		var partner models.Member
		if err := database.DB.First(&partner, "id = ? AND salfa_id = ?", *req.PartnerMemberID, salfaID).Error; err != nil {
			c.JSON(http.StatusBadRequest, gin.H{"error": "الشريك غير موجود في هذه السلفة"})
			return
		}
		if partner.ShareCount != 0.5 {
			c.JSON(http.StatusBadRequest, gin.H{"error": "الشريك يجب أن يملك نصف سهم أيضاً"})
			return
		}
	}

	// ربط بحساب المستخدم إذا كان الهاتف موجوداً
	var userID *uuid.UUID
	if req.Phone != "" {
		var user models.User
		if err := database.DB.Where("phone = ?", req.Phone).First(&user).Error; err == nil {
			userID = &user.ID
		}
	}

	member := models.Member{
		SalfaID:         salfaID,
		Name:            req.Name,
		Phone:           req.Phone,
		ShareCount:      req.ShareCount,
		PartnerMemberID: req.PartnerMemberID,
		UserID:          userID,
	}

	if err := database.DB.Create(&member).Error; err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "فشل إضافة المشترك"})
		return
	}

	// إذا كان نصف سهم مشترك، نحدّث الشريك ليشير إلى هذا الشخص
	if req.ShareCount == 0.5 && req.PartnerMemberID != nil {
		database.DB.Model(&models.Member{}).
			Where("id = ?", req.PartnerMemberID).
			Update("partner_member_id", member.ID)
	}

	c.JSON(http.StatusCreated, gin.H{
		"message": "تم إضافة المشترك بنجاح ✅",
		"member":  member,
	})
}

// ListMembers - GET /api/salafs/:id/members
func (h *MemberHandler) ListMembers(c *gin.Context) {
	salfaID, err := uuid.Parse(c.Param("id"))
	if err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "معرف السلفة غير صحيح"})
		return
	}

	var members []models.Member
	if err := database.DB.
		Preload("DrawResult").
		Where("salfa_id = ?", salfaID).
		Order("created_at ASC").
		Find(&members).Error; err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "فشل جلب المشتركين"})
		return
	}

	// إحصائيات
	var totalShares float64
	for _, m := range members {
		totalShares += m.ShareCount
	}

	c.JSON(http.StatusOK, gin.H{
		"members":      members,
		"count":        len(members),
		"total_shares": totalShares,
	})
}

// DeleteMember - DELETE /api/salafs/:id/members/:memberId
func (h *MemberHandler) DeleteMember(c *gin.Context) {
	salfaID, err := uuid.Parse(c.Param("id"))
	if err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "معرف السلفة غير صحيح"})
		return
	}

	memberID, err := uuid.Parse(c.Param("memberId"))
	if err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "معرف المشترك غير صحيح"})
		return
	}

	var member models.Member
	if err := database.DB.First(&member, "id = ? AND salfa_id = ?", memberID, salfaID).Error; err != nil {
		c.JSON(http.StatusNotFound, gin.H{"error": "المشترك غير موجود"})
		return
	}

	if member.IsDrawn {
		c.JSON(http.StatusBadRequest, gin.H{"error": "لا يمكن حذف مشترك تم سحبه في القرعة"})
		return
	}

	database.DB.Delete(&member)
	c.JSON(http.StatusOK, gin.H{"message": "تم حذف المشترك"})
}
