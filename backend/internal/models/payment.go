package models

import (
	"time"

	"github.com/google/uuid"
	"gorm.io/gorm"
)

// PaymentStatus حالة الدفعة
type PaymentStatus string

const (
	PaymentStatusPending PaymentStatus = "pending" // لم يتم الدفع
	PaymentStatusPaid    PaymentStatus = "paid"    // تم الدفع
)

// Payment نموذج دفعة شهرية لمشترك
type Payment struct {
	ID         uuid.UUID      `gorm:"type:varchar(36);primaryKey" json:"id"`
	SalfaID    uuid.UUID      `gorm:"type:varchar(36);not null;index" json:"salfa_id"`
	MemberID   uuid.UUID      `gorm:"type:varchar(36);not null;index" json:"member_id"`
	Member     Member         `gorm:"foreignKey:MemberID" json:"member,omitempty"`
	// الشهر المعني (أول اليوم من الشهر، مثلاً 2024-07-01)
	MonthDate  time.Time      `gorm:"not null;index" json:"month_date"`
	// المبلغ المفروض دفعه لهذا الشهر
	AmountDue  float64        `gorm:"not null" json:"amount_due"`
	// المبلغ الذي تم دفعه فعلاً
	AmountPaid float64        `gorm:"default:0" json:"amount_paid"`
	Status     PaymentStatus  `gorm:"type:varchar(20);default:'pending'" json:"status"`
	PaidAt     *time.Time     `json:"paid_at,omitempty"`
	Notes      string         `gorm:"size:500" json:"notes,omitempty"` // ملاحظات اختيارية
	CreatedAt  time.Time      `json:"created_at"`
	UpdatedAt  time.Time      `json:"updated_at"`
	DeletedAt  gorm.DeletedAt `gorm:"index" json:"-"`
}

func (p *Payment) BeforeCreate(tx *gorm.DB) error {
	if p.ID == uuid.Nil {
		p.ID = uuid.New()
	}
	return nil
}
