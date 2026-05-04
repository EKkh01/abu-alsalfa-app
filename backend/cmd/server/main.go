package main

import (
	"log"
	"net/http"

	"abu-alsalfa/internal/config"
	"abu-alsalfa/internal/database"
	"abu-alsalfa/internal/handlers"
	"abu-alsalfa/internal/middleware"

	"github.com/gin-gonic/gin"
)

func main() {
	// تحميل الإعدادات
	config.Load()

	// الاتصال بقاعدة البيانات
	database.Connect()

	// إعداد Gin
	gin.SetMode(config.App.GinMode)
	router := gin.Default()

	// CORS للسماح بالتواصل مع التطبيق
	router.Use(corsMiddleware())

	// Health check
	router.GET("/health", func(c *gin.Context) {
		c.JSON(http.StatusOK, gin.H{
			"status":  "ok",
			"message": "أبو السلفة API يعمل بشكل ممتاز! 🚀",
		})
	})

	// تهيئة الـ Handlers
	authHandler := &handlers.AuthHandler{}
	salfaHandler := &handlers.SalfaHandler{}
	memberHandler := &handlers.MemberHandler{}
	drawHandler := &handlers.DrawHandler{}
	paymentHandler := &handlers.PaymentHandler{}
	vipHandler := &handlers.VIPHandler{}

	// ============================================================
	// Routes: المصادقة (لا تحتاج توكن)
	// ============================================================
	auth := router.Group("/api/auth")
	{
		auth.POST("/send-otp", authHandler.SendOTP)
		auth.POST("/verify-otp", authHandler.VerifyOTP)
		auth.POST("/admin/login", authHandler.AdminLogin)
		auth.POST("/member/login", authHandler.MemberLoginByCode)
		auth.POST("/setup-admin", authHandler.SetupFirstAdmin) // مرة واحدة فقط
	}

	// ============================================================
	// Routes: المحمية بـ JWT
	// ============================================================
	api := router.Group("/api", middleware.AuthRequired())
	{
		// --- السلفات ---
		salafs := api.Group("/salafs")
		{
			salafs.POST("", middleware.AdminRequired(), salfaHandler.Create)
			salafs.GET("", salfaHandler.List)
			salafs.GET("/:id", salfaHandler.Get)
			salafs.PUT("/:id", middleware.AdminRequired(), salfaHandler.Update)
			salafs.PATCH("/:id/activate", middleware.AdminRequired(), salfaHandler.Activate)
			salafs.DELETE("/:id", middleware.AdminRequired(), salfaHandler.Delete)

			// --- المشتركين ---
			salafs.POST("/:id/members", middleware.AdminRequired(), memberHandler.AddMember)
			salafs.GET("/:id/members", memberHandler.ListMembers)
			salafs.DELETE("/:id/members/:memberId", middleware.AdminRequired(), memberHandler.DeleteMember)

			// --- القرعة ---
			salafs.GET("/:id/draw/remaining", drawHandler.GetRemainingSlots)
			salafs.POST("/:id/draw", middleware.AdminRequired(), drawHandler.PerformDraw)
			salafs.POST("/:id/draw/from-box", middleware.AdminRequired(), drawHandler.DrawFromBox)
			salafs.POST("/:id/draw/confirm-last", middleware.AdminRequired(), drawHandler.ConfirmLast)

			// --- الجدول الزمني ---
			salafs.GET("/:id/timeline", drawHandler.GetTimeline)

			// --- الجباية ---
			salafs.POST("/:id/payments/generate", middleware.AdminRequired(), paymentHandler.GenerateMonthPayments)
			salafs.GET("/:id/payments", paymentHandler.GetMonthPayments)
		}

		// --- الدفعات الفردية ---
		api.PATCH("/payments/:paymentId/pay", middleware.AdminRequired(), paymentHandler.MarkAsPaid)
		api.PATCH("/payments/:paymentId/unpay", middleware.AdminRequired(), paymentHandler.MarkAsUnpaid)
		// --- تبديل حالة الاستلام ---
		api.PATCH("/draw/:resultId/toggle-received", middleware.AdminRequired(), drawHandler.ToggleReceived)

		// --- اشتراكات VIP ---
		api.POST("/vip/request", vipHandler.RequestCode)
		api.POST("/vip/activate", vipHandler.ActivateCode)
	}

	// تشغيل السيرفر
	addr := ":" + config.App.Port
	log.Printf("🚀 أبو السلفة API يعمل على http://localhost%s", addr)
	log.Printf("📚 API Docs: http://localhost%s/health", addr)

	if err := router.Run(addr); err != nil {
		log.Fatalf("❌ فشل تشغيل السيرفر: %v", err)
	}
}

// corsMiddleware يسمح بالطلبات من التطبيق
func corsMiddleware() gin.HandlerFunc {
	return func(c *gin.Context) {
		c.Header("Access-Control-Allow-Origin", "*")
		c.Header("Access-Control-Allow-Methods", "GET, POST, PUT, PATCH, DELETE, OPTIONS")
		c.Header("Access-Control-Allow-Headers", "Origin, Content-Type, Authorization")

		if c.Request.Method == "OPTIONS" {
			c.AbortWithStatus(http.StatusNoContent)
			return
		}

		c.Next()
	}
}
