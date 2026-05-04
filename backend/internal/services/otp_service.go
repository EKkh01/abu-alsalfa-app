package services

import (
	"crypto/hmac"
	"crypto/sha256"
	"encoding/base64"
	"fmt"
	"math/rand"
	"strconv"
	"time"

	"abu-alsalfa/internal/config"
)

// OTPService يدير إنشاء والتحقق من رموز OTP
type OTPService struct{}

// Generate ينشئ رمز OTP مكون من 6 أرقام
func (s *OTPService) Generate(phone string) string {
	// في بيئة الإنتاج، استبدل هذا بـ SMS API حقيقي
	seed := time.Now().Unix() / int64(config.App.OTPExpiryMinutes*60)
	h := hmac.New(sha256.New, []byte(config.App.OTPSecret+strconv.FormatInt(seed, 10)))
	h.Write([]byte(phone))
	hash := h.Sum(nil)

	// أخذ 6 أرقام من الـ hash
	num := int(hash[0])<<16 | int(hash[1])<<8 | int(hash[2])
	otp := fmt.Sprintf("%06d", num%1000000)
	return otp
}

// GenerateRandom ينشئ OTP عشوائي (للتطوير فقط)
func (s *OTPService) GenerateRandom() string {
	r := rand.New(rand.NewSource(time.Now().UnixNano()))
	return fmt.Sprintf("%06d", r.Intn(1000000))
}

// Verify يتحقق من صحة OTP
func (s *OTPService) Verify(phone, otp string) bool {
	expected := s.Generate(phone)
	return expected == otp
}

// EncodeForLog يحول OTP لصيغة آمنة للـ logs (مثلاً للتطوير)
func (s *OTPService) EncodeForLog(otp string) string {
	return base64.StdEncoding.EncodeToString([]byte(otp))
}

var OTP = &OTPService{}
