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

	dbHost := getEnv("DB_HOST", "127.0.0.1")
	dbPort := getEnv("DB_PORT", "3306")
	dbUser := getEnv("DB_USER", "root")
	dbPassword := getEnv("DB_PASSWORD", "")
	dbName := getEnv("DB_NAME", "abu_alsalfa_db")

	App = &Config{
		DBHost:     dbHost,
		DBPort:     dbPort,
		DBUser:     dbUser,
		DBPassword: dbPassword,
		DBName:     dbName,
		DBDSN: fmt.Sprintf(
			"%s:%s@tcp(%s:%s)/%s?charset=utf8mb4&parseTime=True&loc=Local",
			dbUser, dbPassword, dbHost, dbPort, dbName,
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
