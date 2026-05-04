package handlers

import (
	"net/http"
	"time"

	"abu-alsalfa/internal/services"

	"github.com/gin-gonic/gin"
	"github.com/google/uuid"
)

type PaymentHandler struct{}

// GenerateMonthPayments - POST /api/salafs/:id/payments/generate
// ينشئ سجلات الدفع لجميع المشتركين لشهر معين
func (h *PaymentHandler) GenerateMonthPayments(c *gin.Context) {
	salfaID, err := uuid.Parse(c.Param("id"))
	if err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "معرف السلفة غير صحيح"})
		return
	}

	var req struct {
		Month time.Time `json:"month" binding:"required"` // مثال: "2024-07-01T00:00:00Z"
	}

	if err := c.ShouldBindJSON(&req); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "تاريخ الشهر مطلوب"})
		return
	}

	if err := services.Payments.GenerateMonthlyPayments(salfaID, req.Month); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": err.Error()})
		return
	}

	// جلب الدفعات التي تم إنشاؤها
	payments, _ := services.Payments.GetMonthPayments(salfaID, req.Month)
	summary := services.Payments.GetMonthSummary(salfaID, req.Month)

	c.JSON(http.StatusOK, gin.H{
		"message":  "تم إنشاء سجلات الدفع للشهر ✅",
		"payments": payments,
		"summary":  summary,
	})
}

// GetMonthPayments - GET /api/salafs/:id/payments?month=2024-07
// يجلب دفعات شهر معين
func (h *PaymentHandler) GetMonthPayments(c *gin.Context) {
	salfaID, err := uuid.Parse(c.Param("id"))
	if err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "معرف السلفة غير صحيح"})
		return
	}

	monthStr := c.Query("month")
	if monthStr == "" {
		// الشهر الحالي إذا لم يُحدد
		now := time.Now()
		monthStr = now.Format("2006-01")
	}

	monthDate, err := time.Parse("2006-01", monthStr)
	if err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "صيغة الشهر غير صحيحة، استخدم: YYYY-MM"})
		return
	}

	payments, err := services.Payments.GetMonthPayments(salfaID, monthDate)
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "فشل جلب الدفعات"})
		return
	}

	summary := services.Payments.GetMonthSummary(salfaID, monthDate)

	c.JSON(http.StatusOK, gin.H{
		"payments": payments,
		"summary":  summary,
		"month":    monthStr,
	})
}

// MarkAsPaid - PATCH /api/payments/:paymentId/pay
// يسجّل دفعة مشترك
func (h *PaymentHandler) MarkAsPaid(c *gin.Context) {
	paymentID, err := uuid.Parse(c.Param("paymentId"))
	if err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "معرف الدفعة غير صحيح"})
		return
	}

	var req struct {
		AmountPaid float64 `json:"amount_paid"` // اختياري، إذا لم يُحدد يستخدم AmountDue
		Notes      string  `json:"notes"`
	}

	c.ShouldBindJSON(&req)

	payment, err := services.Payments.MarkAsPaid(paymentID, req.AmountPaid, req.Notes)
	if err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": err.Error()})
		return
	}

	c.JSON(http.StatusOK, gin.H{
		"message": "تم تسجيل الدفعة ✅",
		"payment": payment,
	})
}

// MarkAsUnpaid - PATCH /api/payments/:paymentId/unpay
// يلغي تسجيل دفعة مشترك
func (h *PaymentHandler) MarkAsUnpaid(c *gin.Context) {
	paymentID, err := uuid.Parse(c.Param("paymentId"))
	if err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "معرف الدفعة غير صحيح"})
		return
	}

	payment, err := services.Payments.MarkAsUnpaid(paymentID)
	if err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": err.Error()})
		return
	}

	c.JSON(http.StatusOK, gin.H{
		"message": "تم إلغاء الدفعة ✅",
		"payment": payment,
	})
}
