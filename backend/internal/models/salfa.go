package models

import (
	"crypto/rand"
	"encoding/hex"
	"strings"
	"time"

	"github.com/google/uuid"
	"gorm.io/gorm"
)

// SalfaStatus حالة السلفة
type SalfaStatus string

const (
	SalfaStatusSetup     SalfaStatus = "setup"     // في مرحلة الإعداد
	SalfaStatusActive    SalfaStatus = "active"     // جارية
	SalfaStatusCompleted SalfaStatus = "completed"  // منتهية
)

// Salfa نموذج السلفة الرئيسي
type Salfa struct {
	ID                 uuid.UUID      `gorm:"type:varchar(36);primaryKey" json:"id"`
	Name               string         `gorm:"not null;size:100" json:"name"`                            // اسم السلفة
	TotalShareAmount   float64        `gorm:"not null" json:"total_share_amount"`                        // المبلغ الكلي للسهم الواحد
	MonthlyInstallment float64        `gorm:"not null" json:"monthly_installment"`                       // القسط الشهري للسهم الكامل
	TotalMonths        int            `gorm:"not null" json:"total_months"`                              // عدد الأشهر
	StartDate          time.Time      `gorm:"not null" json:"start_date"`                                // تاريخ البداية
	EndDate            time.Time      `json:"end_date"`                                                  // محسوب تلقائياً
	Status             SalfaStatus    `gorm:"type:varchar(20);default:'setup'" json:"status"`
	CreatedByID        uuid.UUID      `gorm:"type:varchar(36);not null" json:"created_by_id"`                   // أبو السلفة
	JoinCode           string         `gorm:"type:varchar(50);uniqueIndex" json:"join_code"`                     // كود الانضمام المميز
	CreatedBy          User           `gorm:"foreignKey:CreatedByID" json:"created_by,omitempty"`
	Members            []Member       `gorm:"foreignKey:SalfaID" json:"members,omitempty"`
	DrawResults        []DrawResult   `gorm:"foreignKey:SalfaID" json:"draw_results,omitempty"`
	CreatedAt          time.Time      `json:"created_at"`
	UpdatedAt          time.Time      `json:"updated_at"`
	DeletedAt          gorm.DeletedAt `gorm:"index" json:"-"`
}

func (s *Salfa) BeforeCreate(tx *gorm.DB) error {
	if s.ID == uuid.Nil {
		s.ID = uuid.New()
	}
	// حساب تاريخ الانتهاء تلقائياً إذا لم يتم إدخاله
	if s.EndDate.IsZero() {
		s.EndDate = s.StartDate.AddDate(0, s.TotalMonths, 0)
	}
	// توليد كود انضمام فريد للسلفة
	if s.JoinCode == "" {
		bytes := make([]byte, 3)
		if _, err := rand.Read(bytes); err == nil {
			s.JoinCode = "SALFA-" + strings.ToUpper(hex.EncodeToString(bytes))
		}
	}
	return nil
}
