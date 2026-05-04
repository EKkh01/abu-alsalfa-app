package config

import (
	"fmt"
	"log"
	"os"
	"strconv"

	"github.com/joho/godotenv"
)

type Config struct {
	// Database
	DBHost     string
	DBPort     string
	DBUser     string
	DBPassword string
	DBName     string
	DBDSN      string

	// Server
	Port    string
	GinMode string

	// JWT
	JWTSecret      string
	JWTExpiryHours int

	// Admin
	AdminPhone    string
	AdminPassword string

	// OTP
	OTPSecret         string
	OTPExpiryMinutes  int
}

var App *Config

func Load() {
	// حاول تحميل .env (يتجاهل الخطأ إذا غير موجود في الإنتاج)
	if err := godotenv.Load(); err != nil {
		log.Println("⚠️  لم يتم العثور على ملف .env - يتم استخدام متغيرات البيئة")
	}

	jwtExpiry, _ := strconv.Atoi(getEnv("JWT_EXPIRY_HOURS", "720"))
	otpExpiry, _ := strconv.Atoi(getEnv("OTP_EXPIRY_MINUTES", "5"))

	dbHost := getEnv("DB_HOST", "localhost")
	dbPort := getEnv("DB_PORT", "5432")
	dbUser := getEnv("DB_USER", "postgres")
	dbPassword := getEnv("DB_PASSWORD", "password")
	dbName := getEnv("DB_NAME", "abu_alsalfa_db")

	App = &Config{
		DBHost:     dbHost,
		DBPort:     dbPort,
		DBUser:     dbUser,
		DBPassword: dbPassword,
		DBName:     dbName,
		DBDSN: fmt.Sprintf(
			"host=%s user=%s password=%s dbname=%s port=%s sslmode=disable TimeZone=Asia/Baghdad",
			dbHost, dbUser, dbPassword, dbName, dbPort,
		),
		Port:             getEnv("PORT", "8080"),
		GinMode:          getEnv("GIN_MODE", "debug"),
		JWTSecret:        getEnv("JWT_SECRET", "change_this_secret"),
		JWTExpiryHours:   jwtExpiry,
		AdminPhone:       getEnv("ADMIN_PHONE", "07700000000"),
		AdminPassword:    getEnv("ADMIN_PASSWORD", "admin123"),
		OTPSecret:        getEnv("OTP_SECRET", "otp_secret"),
		OTPExpiryMinutes: otpExpiry,
	}

	log.Printf("✅ تم تحميل الإعدادات | Server: :%s | DB: %s@%s/%s",
		App.Port, App.DBUser, App.DBHost, App.DBName)
}

func getEnv(key, defaultVal string) string {
	if val := os.Getenv(key); val != "" {
		return val
	}
	return defaultVal
}
