package middleware

import (
	"net/http"
	"strings"
	"time"

	"abu-alsalfa/internal/config"
	"abu-alsalfa/internal/models"

	"github.com/gin-gonic/gin"
	"github.com/golang-jwt/jwt/v5"
	"github.com/google/uuid"
)

// Claims هيكل بيانات JWT
type Claims struct {
	UserID uuid.UUID        `json:"user_id"`
	Phone  string           `json:"phone"`
	Role   models.UserRole  `json:"role"`
	jwt.RegisteredClaims
}

// GenerateToken ينشئ JWT token جديد
func GenerateToken(userID uuid.UUID, phone string, role models.UserRole) (string, error) {
	expiry := time.Now().Add(time.Duration(config.App.JWTExpiryHours) * time.Hour)

	claims := Claims{
		UserID: userID,
		Phone:  phone,
		Role:   role,
		RegisteredClaims: jwt.RegisteredClaims{
			ExpiresAt: jwt.NewNumericDate(expiry),
			IssuedAt:  jwt.NewNumericDate(time.Now()),
		},
	}

	token := jwt.NewWithClaims(jwt.SigningMethodHS256, claims)
	return token.SignedString([]byte(config.App.JWTSecret))
}

// AuthRequired middleware للتحقق من الـ JWT
func AuthRequired() gin.HandlerFunc {
	return func(c *gin.Context) {
		authHeader := c.GetHeader("Authorization")
		if authHeader == "" {
			c.JSON(http.StatusUnauthorized, gin.H{"error": "مطلوب توكن المصادقة"})
			c.Abort()
			return
		}

		parts := strings.SplitN(authHeader, " ", 2)
		if len(parts) != 2 || parts[0] != "Bearer" {
			c.JSON(http.StatusUnauthorized, gin.H{"error": "صيغة التوكن غير صحيحة"})
			c.Abort()
			return
		}

		claims := &Claims{}
		token, err := jwt.ParseWithClaims(parts[1], claims, func(t *jwt.Token) (interface{}, error) {
			return []byte(config.App.JWTSecret), nil
		})

		if err != nil || !token.Valid {
			c.JSON(http.StatusUnauthorized, gin.H{"error": "التوكن غير صالح أو منتهي الصلاحية"})
			c.Abort()
			return
		}

		c.Set("user_id", claims.UserID)
		c.Set("phone", claims.Phone)
		c.Set("role", claims.Role)
		c.Next()
	}
}

// AdminRequired middleware للتحقق من أن المستخدم هو أبو السلفة
func AdminRequired() gin.HandlerFunc {
	return func(c *gin.Context) {
		role, exists := c.Get("role")
		if !exists {
			c.JSON(http.StatusUnauthorized, gin.H{"error": "غير مصرح"})
			c.Abort()
			return
		}

		if role.(models.UserRole) != models.RoleAdmin {
			c.JSON(http.StatusForbidden, gin.H{"error": "هذه العملية متاحة لأبو السلفة فقط"})
			c.Abort()
			return
		}

		c.Next()
	}
}

// GetCurrentUserID مساعد لجلب معرف المستخدم الحالي من الـ context
func GetCurrentUserID(c *gin.Context) uuid.UUID {
	id, _ := c.Get("user_id")
	return id.(uuid.UUID)
}

// GetCurrentRole مساعد لجلب دور المستخدم الحالي
func GetCurrentRole(c *gin.Context) models.UserRole {
	role, _ := c.Get("role")
	return role.(models.UserRole)
}
