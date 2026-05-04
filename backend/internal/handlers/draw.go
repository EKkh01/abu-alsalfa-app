package handlers

import (
	"net/http"

	"abu-alsalfa/internal/services"

	"github.com/gin-gonic/gin"
	"github.com/google/uuid"
)

type DrawHandler struct{}

// GetRemainingSlots - GET /api/salafs/:id/draw/remaining
// يجلب المشتركين المتبقين في القرعة مع أوزانهم
func (h *DrawHandler) GetRemainingSlots(c *gin.Context) {
	salfaID, err := uuid.Parse(c.Param("id"))
	if err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "معرف السلفة غير صحيح"})
		return
	}

	slots, err := services.Draw.GetRemainingSlots(salfaID)
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "فشل جلب المشتركين"})
		return
	}

	// حساب عدد المشتركين الفريدين
	uniqueMembers := map[uuid.UUID]bool{}
	for _, s := range slots {
		uniqueMembers[s.MemberID] = true
	}

	c.JSON(http.StatusOK, gin.H{
		"slots":           slots,
		"total_slots":     len(slots),        // عدد الفتحات (يشمل مضاعفة الأسهم)
		"unique_members":  len(uniqueMembers), // عدد الأشخاص الفعليين
		"can_confirm_last": len(uniqueMembers) == 1,
	})
}

// PerformDraw - POST /api/salafs/:id/draw
// يسجّل نتيجة السحب لمشترك معين
func (h *DrawHandler) PerformDraw(c *gin.Context) {
	salfaID, err := uuid.Parse(c.Param("id"))
	if err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "معرف السلفة غير صحيح"})
		return
	}

	var req struct {
		MemberID uuid.UUID `json:"member_id" binding:"required"`
	}

	if err := c.ShouldBindJSON(&req); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "معرف المشترك مطلوب"})
		return
	}

	// الحصول على رقم الدور التالي
	nextOrder := services.Draw.GetNextDrawOrder(salfaID)

	result, err := services.Draw.RecordDraw(salfaID, req.MemberID, nextOrder)
	if err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": err.Error()})
		return
	}

	// التحقق مما إذا تبقى مشترك واحد (لإظهار زر التأكيد)
	remainingSlots, _ := services.Draw.GetRemainingSlots(salfaID)
	uniqueRemaining := map[uuid.UUID]bool{}
	for _, s := range remainingSlots {
		uniqueRemaining[s.MemberID] = true
	}

	c.JSON(http.StatusOK, gin.H{
		"message":          "تم تسجيل نتيجة القرعة ✅",
		"result":           result,
		"next_order":       nextOrder + 1,
		"remaining_count":  len(uniqueRemaining),
		"show_confirm_last": len(uniqueRemaining) == 1,
		"draw_complete":    len(uniqueRemaining) == 0,
	})
}

// ConfirmLast - POST /api/salafs/:id/draw/confirm-last
// يؤكد المشترك الأخير بدون قرعة
func (h *DrawHandler) ConfirmLast(c *gin.Context) {
	salfaID, err := uuid.Parse(c.Param("id"))
	if err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "معرف السلفة غير صحيح"})
		return
	}

	result, err := services.Draw.ConfirmLastMember(salfaID)
	if err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": err.Error()})
		return
	}

	c.JSON(http.StatusOK, gin.H{
		"message":       "تم تأكيد المركز الأخير 🎉",
		"result":        result,
		"draw_complete": true,
	})
}

// GetTimeline - GET /api/salafs/:id/timeline
// يجلب جدول الاستلام الكامل
func (h *DrawHandler) GetTimeline(c *gin.Context) {
	salfaID, err := uuid.Parse(c.Param("id"))
	if err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "معرف السلفة غير صحيح"})
		return
	}

	timeline, err := services.Draw.GetTimeline(salfaID)
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "فشل جلب الجدول الزمني"})
		return
	}

	c.JSON(http.StatusOK, gin.H{
		"timeline": timeline,
		"count":    len(timeline),
	})
}

// ToggleReceived - PATCH /api/draw/:resultId/toggle-received
// يبدل حالة استلام المبلغ
func (h *DrawHandler) ToggleReceived(c *gin.Context) {
	resultID, err := uuid.Parse(c.Param("resultId"))
	if err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "معرف القرعة غير صحيح"})
		return
	}

	result, err := services.Draw.ToggleReceived(resultID)
	if err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": err.Error()})
		return
	}

	msg := "تم تسجيل الاستلام ✅"
	if !result.IsReceived {
		msg = "تم إلغاء الاستلام"
	}
	c.JSON(http.StatusOK, gin.H{"message": msg, "result": result})
}

// DrawFromBox - POST /api/salafs/:id/draw/from-box
// يسحب مشترك بعينه من الصندوق (بدون عشوائية من السيرفر)
func (h *DrawHandler) DrawFromBox(c *gin.Context) {
	salfaID, err := uuid.Parse(c.Param("id"))
	if err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "معرف السلفة غير صحيح"})
		return
	}

	var req struct {
		MemberID uuid.UUID `json:"member_id" binding:"required"`
	}
	if err := c.ShouldBindJSON(&req); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "معرف المشترك مطلوب"})
		return
	}

	nextOrder := services.Draw.GetNextDrawOrder(salfaID)
	result, err := services.Draw.RecordDraw(salfaID, req.MemberID, nextOrder)
	if err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": err.Error()})
		return
	}

	// إذا تبقى مشترك واحد، أكده تلقائياً
	remainingSlots, _ := services.Draw.GetRemainingSlots(salfaID)
	uniqueRemaining := map[uuid.UUID]bool{}
	for _, s := range remainingSlots {
		uniqueRemaining[s.MemberID] = true
	}

	autoConfirmed := false
	if len(uniqueRemaining) == 1 {
		services.Draw.ConfirmLastMember(salfaID)
		autoConfirmed = true
	}

	c.JSON(http.StatusOK, gin.H{
		"message":          "تم سحب المشترك ✅",
		"result":           result,
		"remaining_count":  len(uniqueRemaining),
		"auto_confirmed":   autoConfirmed,
	})
}
