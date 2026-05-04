package handlers

import (
	"log"
	"net/http"
	"strings"

	"abu-alsalfa/internal/config"
	"abu-alsalfa/internal/database"
	"abu-alsalfa/internal/middleware"
	"abu-alsalfa/internal/models"
	"abu-alsalfa/internal/services"

	"github.com/gin-gonic/gin"
	"golang.org/x/crypto/bcrypt"
)

type AuthHandler struct{}

// SendOTP - POST /api/auth/send-otp
// يرسل رمز OTP لرقم الهاتف المشترك
func (h *AuthHandler) SendOTP(c *gin.Context) {
	var req struct {
		Phone string `json:"phone" binding:"required"`
	}

	if err := c.ShouldBindJSON(&req); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "رقم الهاتف مطلوب"})
		return
	}

	req.Phone = strings.TrimSpace(req.Phone)

	// توليد OTP
	otp := services.OTP.Generate(req.Phone)

	// في بيئة الإنتاج: إرسال SMS هنا
	// للتطوير: نرجع OTP في الاستجابة
	log.Printf("📱 OTP لرقم %s: %s", req.Phone, otp)

	response := gin.H{
		"message": "تم إرسال رمز التحقق",
		"phone":   req.Phone,
	}

	// في وضع التطوير، نُرجع الـ OTP مباشرة
	if config.App.GinMode == "debug" {
		response["otp_debug"] = otp // احذف هذا في الإنتاج!
	}

	c.JSON(http.StatusOK, response)
}

// VerifyOTP - POST /api/auth/verify-otp
// يتحقق من OTP وينشئ/يجلب المستخدم ويرجع JWT
func (h *AuthHandler) VerifyOTP(c *gin.Context) {
	var req struct {
		Phone string `json:"phone" binding:"required"`
		OTP   string `json:"otp" binding:"required"`
		Name  string `json:"name"` // اختياري للتسجيل الأول
	}

	if err := c.ShouldBindJSON(&req); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "البيانات غير مكتملة"})
		return
	}

	// التحقق من OTP
	if !services.OTP.Verify(req.Phone, req.OTP) {
		c.JSON(http.StatusUnauthorized, gin.H{"error": "رمز التحقق غير صحيح أو منتهي الصلاحية"})
		return
	}

	// جلب أو إنشاء المستخدم
	var user models.User
	result := database.DB.Where("phone = ?", req.Phone).First(&user)

	if result.Error != nil {
		// مستخدم جديد
		name := req.Name
		if name == "" {
			name = "مشترك " + req.Phone[len(req.Phone)-4:]
		}
		user = models.User{
			Phone: req.Phone,
			Name:  name,
			Role:  models.RoleMember,
		}
		if err := database.DB.Create(&user).Error; err != nil {
			c.JSON(http.StatusInternalServerError, gin.H{"error": "فشل إنشاء الحساب"})
			return
		}
	}

	// إنشاء JWT
	token, err := middleware.GenerateToken(user.ID, user.Phone, user.Role)
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "فشل إنشاء التوكن"})
		return
	}

	c.JSON(http.StatusOK, gin.H{
		"message": "تم تسجيل الدخول بنجاح",
		"token":   token,
		"user": gin.H{
			"id":    user.ID,
			"name":  user.Name,
			"phone": user.Phone,
			"role":  user.Role,
		},
	})
}

// AdminLogin - POST /api/auth/admin/login
// دخول أبو السلفة بكلمة المرور
func (h *AuthHandler) AdminLogin(c *gin.Context) {
	var req struct {
		Phone    string `json:"phone" binding:"required"`
		Password string `json:"password" binding:"required"`
	}

	if err := c.ShouldBindJSON(&req); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "البيانات غير مكتملة"})
		return
	}

	// جلب المستخدم
	var user models.User
	if err := database.DB.Where("phone = ? AND role = ?", req.Phone, models.RoleAdmin).
		First(&user).Error; err != nil {
		// تحقق من الإعدادات للآدمن الأول
		if req.Phone == config.App.AdminPhone && req.Password == config.App.AdminPassword {
			// إنشاء حساب الآدمن الأول تلقائياً
			hashedPassword, _ := bcrypt.GenerateFromPassword([]byte(req.Password), bcrypt.DefaultCost)
			user = models.User{
				Phone:    req.Phone,
				Name:     "أبو السلفة",
				Role:     models.RoleAdmin,
				Password: string(hashedPassword),
			}
			database.DB.Create(&user)
		} else {
			c.JSON(http.StatusUnauthorized, gin.H{"error": "بيانات الدخول غير صحيحة"})
			return
		}
	}

	// التحقق من كلمة المرور
	if err := bcrypt.CompareHashAndPassword([]byte(user.Password), []byte(req.Password)); err != nil {
		// التحقق من الـ default password للآدمن
		if req.Phone == config.App.AdminPhone && req.Password == config.App.AdminPassword && user.Password == "" {
			// أول دخول - تحديث كلمة المرور
			hashedPassword, _ := bcrypt.GenerateFromPassword([]byte(req.Password), bcrypt.DefaultCost)
			database.DB.Model(&user).Update("password", string(hashedPassword))
		} else {
			c.JSON(http.StatusUnauthorized, gin.H{"error": "كلمة المرور غير صحيحة"})
			return
		}
	}

	token, err := middleware.GenerateToken(user.ID, user.Phone, user.Role)
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "فشل إنشاء التوكن"})
		return
	}

	c.JSON(http.StatusOK, gin.H{
		"message": "مرحباً أبو السلفة! 👋",
		"token":   token,
		"user": gin.H{
			"id":    user.ID,
			"name":  user.Name,
			"phone": user.Phone,
			"role":  user.Role,
		},
	})
}

// SetupFirstAdmin - POST /api/auth/setup-admin
// إعداد أبو السلفة للمرة الأولى
func (h *AuthHandler) SetupFirstAdmin(c *gin.Context) {
	var req struct {
		Phone    string `json:"phone" binding:"required"`
		Name     string `json:"name" binding:"required"`
		Password string `json:"password" binding:"required"`
	}

	if err := c.ShouldBindJSON(&req); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "البيانات غير مكتملة"})
		return
	}

	// التحقق من عدم وجود آدمن مسبقاً
	var count int64
	database.DB.Model(&models.User{}).Where("role = ?", models.RoleAdmin).Count(&count)
	if count > 0 {
		c.JSON(http.StatusConflict, gin.H{"error": "أبو السلفة مسجل مسبقاً"})
		return
	}

	hashedPassword, err := bcrypt.GenerateFromPassword([]byte(req.Password), bcrypt.DefaultCost)
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "فشل تشفير كلمة المرور"})
		return
	}

	admin := models.User{
		Phone:    req.Phone,
		Name:     req.Name,
		Role:     models.RoleAdmin,
		Password: string(hashedPassword),
	}

	if err := database.DB.Create(&admin).Error; err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "فشل إنشاء حساب أبو السلفة"})
		return
	}

	token, _ := middleware.GenerateToken(admin.ID, admin.Phone, admin.Role)

	c.JSON(http.StatusCreated, gin.H{
		"message": "تم إنشاء حساب أبو السلفة بنجاح 🎉",
		"token":   token,
		"user": gin.H{
			"id":    admin.ID,
			"name":  admin.Name,
			"phone": admin.Phone,
		},
	})
}
