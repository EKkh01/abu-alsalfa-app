package handlers

import (
	"crypto/rand"
	"encoding/hex"
	"fmt"
	"net/http"
	"os"
	"strings"
	"time"

	"abu-alsalfa/internal/database"
	"abu-alsalfa/internal/middleware"
	"abu-alsalfa/internal/models"

	"github.com/gin-gonic/gin"
)

type VIPHandler struct{}

func NewVIPHandler() *VIPHandler {
	return &VIPHandler{}
}

// RequestCode generates a VIP code specifically for the requesting user and logs it to a file
func (h *VIPHandler) RequestCode(c *gin.Context) {
	// الـ middleware يخزن user_id كـ uuid.UUID مباشرةً
	userID := middleware.GetCurrentUserID(c)

	// Fetch user details to log their phone and name
	var user models.User
	if err := database.DB.First(&user, "id = ?", userID).Error; err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "المستخدم غير موجود"})
		return
	}

	if user.IsVIP {
		c.JSON(http.StatusBadRequest, gin.H{"error": "أنت مشترك VIP بالفعل!"})
		return
	}

	// Check if user already has an active, unused code
	var existingCode models.VIPCode
	if err := database.DB.Where("user_id = ? AND is_used = ?", userID, false).First(&existingCode).Error; err == nil {
		c.JSON(http.StatusOK, gin.H{
			"message": "لديك طلب اشتراك مسبق! يرجى مراسلتنا على الانستغرام @qimadev لاستلام كودك.",
		})
		return
	}

	// Generate new code
	bytes := make([]byte, 3) // 6 hex characters
	rand.Read(bytes)
	codeStr := "VIP-" + strings.ToUpper(hex.EncodeToString(bytes))

	vipCode := models.VIPCode{
		Code:   codeStr,
		UserID: userID,
		IsUsed: false,
	}

	if err := database.DB.Create(&vipCode).Error; err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "حدث خطأ أثناء رفع الطلب"})
		return
	}

	// Write to vip_requests.txt file for the admin and print to terminal
	logVIPRequestToFile(user.Name, user.Phone, codeStr)
	fmt.Printf("\n👑 [طلب اشتراك VIP جديد] الاسم: %s | الرقم: %s | الكود: %s\n\n", user.Name, user.Phone, codeStr)

	c.JSON(http.StatusOK, gin.H{
		"message": "تم رفع طلبك بنجاح! يرجى مراسلتنا على الانستغرام @qimadev لتفعيل الاشتراك واستلام الكود.",
	})
}

// ActivateCode activates the VIP code, ensuring it belongs to the user
func (h *VIPHandler) ActivateCode(c *gin.Context) {
	userID := middleware.GetCurrentUserID(c)

	var req struct {
		Code string `json:"code" binding:"required"`
	}

	if err := c.ShouldBindJSON(&req); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "بيانات غير صالحة"})
		return
	}

	codeStr := strings.TrimSpace(req.Code)

	tx := database.DB.Begin()

	var vipCode models.VIPCode
	// Verify that the code exists AND it is specifically for this user
	if err := tx.Where("code = ? AND user_id = ?", codeStr, userID).First(&vipCode).Error; err != nil {
		tx.Rollback()
		c.JSON(http.StatusBadRequest, gin.H{"error": "الكود غير صحيح أو لا يخص هذا الحساب"})
		return
	}

	if vipCode.IsUsed {
		tx.Rollback()
		c.JSON(http.StatusBadRequest, gin.H{"error": "هذا الكود مستخدم من قبل"})
		return
	}

	now := time.Now()
	vipCode.IsUsed = true
	vipCode.UsedAt = &now

	if err := tx.Save(&vipCode).Error; err != nil {
		tx.Rollback()
		c.JSON(http.StatusInternalServerError, gin.H{"error": "فشل تفعيل الكود"})
		return
	}

	if err := tx.Model(&models.User{}).Where("id = ?", userID).Update("is_vip", true).Error; err != nil {
		tx.Rollback()
		c.JSON(http.StatusInternalServerError, gin.H{"error": "فشل ترقية الحساب"})
		return
	}

	tx.Commit()

	c.JSON(http.StatusOK, gin.H{
		"message": "مبروك! تمت ترقية حسابك إلى VIP بنجاح 👑",
		"is_vip":  true,
	})
}

// logVIPRequestToFile writes the request to a text file for the admin to see
func logVIPRequestToFile(name, phone, code string) {
	file, err := os.OpenFile("vip_requests.txt", os.O_APPEND|os.O_CREATE|os.O_WRONLY, 0644)
	if err != nil {
		return
	}
	defer file.Close()

	timestamp := time.Now().Format("2006-01-02 15:04:05")
	logEntry := fmt.Sprintf("[%s] طلب جديد | الاسم: %s | الرقم: %s | الكود: %s\n", timestamp, name, phone, code)
	file.WriteString(logEntry)
}
