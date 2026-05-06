package handlers

import (
	"net/http"
	"time"

	"abu-alsalfa/internal/database"
	"abu-alsalfa/internal/middleware"
	"abu-alsalfa/internal/models"

	"github.com/gin-gonic/gin"
	"github.com/google/uuid"
)

type SalfaHandler struct{}

// Create - POST /api/salafs
func (h *SalfaHandler) Create(c *gin.Context) {
	var req struct {
		Name               string    `json:"name" binding:"required"`
		TotalShareAmount   float64   `json:"total_share_amount" binding:"required,gt=0"`
		MonthlyInstallment float64   `json:"monthly_installment" binding:"required,gt=0"`
		TotalMonths        int       `json:"total_months" binding:"required,gt=0"`
		StartDate          time.Time `json:"start_date" binding:"required"`
		EndDate            time.Time `json:"end_date" binding:"required"`
	}

	if err := c.ShouldBindJSON(&req); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "البيانات غير صحيحة", "details": err.Error()})
		return
	}

	adminID := middleware.GetCurrentUserID(c)

	// --- جلب بيانات المستخدم للتحقق من حالة الـ VIP والقيود ---
	var user models.User
	database.DB.First(&user, "id = ?", adminID)

	if !user.IsVIP {
		// 1. القيد على عدد السلفات (واحدة فقط مجانية)
		var activeSalfasCount int64
		database.DB.Model(&models.Salfa{}).Where("created_by_id = ? AND status != ?", adminID, models.SalfaStatusCompleted).Count(&activeSalfasCount)
		if activeSalfasCount >= 1 {
			c.JSON(http.StatusForbidden, gin.H{
				"error": "لقد وصلت للحد الأقصى للسلفات المجانية (سلفة واحدة). يرجى الاشتراك في النسخة الممتازة لإضافة سلفات غير محدودة. 🚀",
			})
			return
		}

		// 2. القيد على المبلغ الكلي (مليون دينار كحد أقصى)
		if req.TotalShareAmount > 1000000 {
			c.JSON(http.StatusForbidden, gin.H{
				"error": "الحد الأقصى لمبلغ السلفة في النسخة المجانية هو 1,000,000 د.ع. يرجى الاشتراك للتمتع بمبالغ غير محدودة. 💰",
			})
			return
		}
	}

	salfa := models.Salfa{
		Name:               req.Name,
		TotalShareAmount:   req.TotalShareAmount,
		MonthlyInstallment: req.MonthlyInstallment,
		TotalMonths:        req.TotalMonths,
		StartDate:          req.StartDate,
		EndDate:            req.EndDate,
		Status:             models.SalfaStatusSetup,
		CreatedByID:        adminID,
	}

	if err := database.DB.Create(&salfa).Error; err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "فشل إنشاء السلفة"})
		return
	}

	c.JSON(http.StatusCreated, gin.H{
		"message": "تم إنشاء السلفة بنجاح 🎉",
		"salfa":   salfa,
	})
}

// List - GET /api/salafs
func (h *SalfaHandler) List(c *gin.Context) {
	adminID := middleware.GetCurrentUserID(c)

	var salafsCreated []models.Salfa
	if err := database.DB.Preload("Members").Where("created_by_id = ?", adminID).Find(&salafsCreated).Error; err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "فشل جلب السلفات"})
		return
	}

	var salafIDs []string
	database.DB.Model(&models.Member{}).Where("user_id = ?", adminID).Pluck("salfa_id", &salafIDs)

	var salafsAsMember []models.Salfa
	if len(salafIDs) > 0 {
		database.DB.Preload("Members").Where("id IN ?", salafIDs).Find(&salafsAsMember)
	}

	var salafs []models.Salfa
	salafs = append(salafs, salafsCreated...)

	seen := make(map[string]bool)
	for _, s := range salafsCreated {
		seen[s.ID.String()] = true
	}

	for _, s := range salafsAsMember {
		if !seen[s.ID.String()] {
			salafs = append(salafs, s)
			seen[s.ID.String()] = true
		}
	}

	c.JSON(http.StatusOK, gin.H{"salafs": salafs, "count": len(salafs)})
}

// Get - GET /api/salafs/:id
func (h *SalfaHandler) Get(c *gin.Context) {
	salfaID, err := uuid.Parse(c.Param("id"))
	if err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "معرف السلفة غير صحيح"})
		return
	}

	var salfa models.Salfa
	if err := database.DB.
		Preload("Members").
		Preload("DrawResults.Member").
		First(&salfa, "id = ?", salfaID).Error; err != nil {
		c.JSON(http.StatusNotFound, gin.H{"error": "السلفة غير موجودة"})
		return
	}

	// إحصائيات سريعة
	var totalPaid int64
	database.DB.Model(&models.Payment{}).
		Where("salfa_id = ? AND status = 'paid'", salfaID).Count(&totalPaid)

	var totalMembers int64
	database.DB.Model(&models.Member{}).Where("salfa_id = ?", salfaID).Count(&totalMembers)

	c.JSON(http.StatusOK, gin.H{
		"salfa": salfa,
		"stats": gin.H{
			"total_members":    totalMembers,
			"total_paid":       totalPaid,
			"drawn_count":      len(salfa.DrawResults),
			"remaining_draws":  salfa.TotalMonths - len(salfa.DrawResults),
		},
	})
}

// Update - PUT /api/salafs/:id
func (h *SalfaHandler) Update(c *gin.Context) {
	salfaID, err := uuid.Parse(c.Param("id"))
	if err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "معرف السلفة غير صحيح"})
		return
	}

	var salfa models.Salfa
	if err := database.DB.First(&salfa, "id = ?", salfaID).Error; err != nil {
		c.JSON(http.StatusNotFound, gin.H{"error": "السلفة غير موجودة"})
		return
	}

	// فقط السلفات في مرحلة الإعداد يمكن تعديلها
	if salfa.Status != models.SalfaStatusSetup {
		c.JSON(http.StatusBadRequest, gin.H{"error": "لا يمكن تعديل سلفة نشطة"})
		return
	}

	var req struct {
		Name               string    `json:"name"`
		TotalShareAmount   float64   `json:"total_share_amount"`
		MonthlyInstallment float64   `json:"monthly_installment"`
		TotalMonths        int       `json:"total_months"`
		StartDate          time.Time `json:"start_date"`
	}

	if err := c.ShouldBindJSON(&req); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "البيانات غير صحيحة"})
		return
	}

	if req.Name != "" {
		salfa.Name = req.Name
	}
	if req.TotalShareAmount > 0 {
		salfa.TotalShareAmount = req.TotalShareAmount
	}
	if req.MonthlyInstallment > 0 {
		salfa.MonthlyInstallment = req.MonthlyInstallment
	}
	if req.TotalMonths > 0 {
		salfa.TotalMonths = req.TotalMonths
	}
	if !req.StartDate.IsZero() {
		salfa.StartDate = req.StartDate
		salfa.EndDate = req.StartDate.AddDate(0, salfa.TotalMonths, 0)
	}

	database.DB.Save(&salfa)
	c.JSON(http.StatusOK, gin.H{"message": "تم تحديث السلفة", "salfa": salfa})
}

// Activate - PATCH /api/salafs/:id/activate
func (h *SalfaHandler) Activate(c *gin.Context) {
	salfaID, _ := uuid.Parse(c.Param("id"))

	var salfa models.Salfa
	if err := database.DB.First(&salfa, "id = ?", salfaID).Error; err != nil {
		c.JSON(http.StatusNotFound, gin.H{"error": "السلفة غير موجودة"})
		return
	}

	// التحقق من وجود مشتركين
	var memberCount int64
	database.DB.Model(&models.Member{}).Where("salfa_id = ?", salfaID).Count(&memberCount)
	if memberCount == 0 {
		c.JSON(http.StatusBadRequest, gin.H{"error": "يجب إضافة مشتركين قبل تفعيل السلفة"})
		return
	}

	database.DB.Model(&salfa).Update("status", models.SalfaStatusActive)
	c.JSON(http.StatusOK, gin.H{"message": "تم تفعيل السلفة ✅", "salfa": salfa})
}

// Delete - DELETE /api/salafs/:id
func (h *SalfaHandler) Delete(c *gin.Context) {
	salfaID, err := uuid.Parse(c.Param("id"))
	if err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "معرف السلفة غير صحيح"})
		return
	}

	var salfa models.Salfa
	if err := database.DB.First(&salfa, "id = ?", salfaID).Error; err != nil {
		c.JSON(http.StatusNotFound, gin.H{"error": "السلفة غير موجودة"})
		return
	}

	// Delete connected records manually or via cascades
	tx := database.DB.Begin()
	tx.Where("salfa_id = ?", salfaID).Delete(&models.Payment{})
	tx.Where("salfa_id = ?", salfaID).Delete(&models.DrawResult{})
	tx.Where("salfa_id = ?", salfaID).Delete(&models.Member{})
	
	if err := tx.Delete(&salfa).Error; err != nil {
		tx.Rollback()
		c.JSON(http.StatusInternalServerError, gin.H{"error": "فشل حذف السلفة"})
		return
	}

	tx.Commit()

	c.JSON(http.StatusOK, gin.H{"message": "تم حذف السلفة بنجاح"})
}

