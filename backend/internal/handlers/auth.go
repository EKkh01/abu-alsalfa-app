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
func (h *AuthHandler) AdminLogin(c *gin.Context) {
	var req struct {
		Name  string `json:"name" binding:"required"`
		Phone string `json:"phone" binding:"required"`
	}

	if err := c.ShouldBindJSON(&req); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "البيانات غير مكتملة"})
		return
	}

	// جلب المستخدم أو إنشاء مستخدم جديد
	var user models.User
	if err := database.DB.Where("phone = ?", req.Phone).First(&user).Error; err != nil {
		user = models.User{
			Phone: req.Phone,
			Name:  req.Name,
			Role:  models.RoleAdmin,
		}
		if err := database.DB.Create(&user).Error; err != nil {
			c.JSON(http.StatusInternalServerError, gin.H{"error": "فشل إنشاء حساب الآدمن"})
			return
		}
	} else {
		// تحديث الاسم أو الدور إذا تغيرا
		if user.Role != models.RoleAdmin {
			database.DB.Model(&user).Update("role", models.RoleAdmin)
			user.Role = models.RoleAdmin
		}
		if user.Name != req.Name {
			database.DB.Model(&user).Update("name", req.Name)
			user.Name = req.Name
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

// MemberLoginByCode - POST /api/auth/member/login
func (h *AuthHandler) MemberLoginByCode(c *gin.Context) {
	var req struct {
		Phone string `json:"phone" binding:"required"`
		Code  string `json:"code" binding:"required"`
	}

	if err := c.ShouldBindJSON(&req); err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "البيانات غير مكتملة"})
		return
	}

	req.Phone = strings.TrimSpace(req.Phone)
	req.Code = strings.TrimSpace(req.Code)

	// 1. Find the Salfa by JoinCode
	var salfa models.Salfa
	if err := database.DB.Where("join_code = ?", req.Code).First(&salfa).Error; err != nil {
		c.JSON(http.StatusNotFound, gin.H{"error": "كود السلفة غير صحيح"})
		return
	}

	// 2. Find the Member in that Salfa by Phone
	var member models.Member
	if err := database.DB.Where("salfa_id = ? AND phone = ?", salfa.ID, req.Phone).First(&member).Error; err != nil {
		c.JSON(http.StatusNotFound, gin.H{"error": "رقم الهاتف هذا غير مضاف في السلفة"})
		return
	}

	// 3. Find or Create User for the member
	var user models.User
	if err := database.DB.Where("phone = ?", req.Phone).First(&user).Error; err != nil {
		user = models.User{
			Phone: req.Phone,
			Name:  member.Name,
			Role:  models.RoleMember,
		}
		if err := database.DB.Create(&user).Error; err != nil {
			log.Printf("MemberLoginByCode create user error: %v", err)
			c.JSON(http.StatusInternalServerError, gin.H{"error": "فشل إنشاء حساب المشترك: " + err.Error()})
			return
		}
		// Update the member to link the user_id
		if err := database.DB.Model(&models.Member{}).Where("id = ?", member.ID).Update("user_id", user.ID.String()).Error; err != nil {
			log.Printf("MemberLoginByCode update member error: %v", err)
		}
	} else {
		if err := database.DB.Model(&models.Member{}).Where("id = ?", member.ID).Update("user_id", user.ID.String()).Error; err != nil {
			log.Printf("MemberLoginByCode update member for existing user error: %v", err)
		}
	}

	// 4. Generate JWT Token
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
		"salfa": salfa,
	})
}

