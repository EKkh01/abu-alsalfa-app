package models

import (
	"time"

	"github.com/google/uuid"
	"gorm.io/gorm"
)

// DrawResult نتيجة القرعة لكل مشترك
type DrawResult struct {
	ID           uuid.UUID      `gorm:"type:varchar(36);primaryKey" json:"id"`
	SalfaID      uuid.UUID      `gorm:"type:varchar(36);not null;index" json:"salfa_id"`
	MemberID     uuid.UUID      `gorm:"type:varchar(36);not null;uniqueIndex:idx_salfa_member" json:"member_id"`
	Member       Member         `gorm:"foreignKey:MemberID" json:"member,omitempty"`
	DrawOrder    int            `gorm:"not null" json:"draw_order"`        // الترتيب: 1, 2, 3...
	ReceiveMonth time.Time      `gorm:"not null" json:"receive_month"`     // شهر الاستلام (أول اليوم من الشهر)
	ReceiveAmount float64       `json:"receive_amount"`                    // المبلغ الذي سيستلمه
	IsConfirmed  bool           `gorm:"default:false" json:"is_confirmed"` // هل تم التأكيد؟
	IsReceived   bool           `gorm:"default:false" json:"is_received"`  // هل استلم المبلغ فعلاً؟
	DrawnAt      time.Time      `json:"drawn_at"`                          // وقت السحب
	CreatedAt    time.Time      `json:"created_at"`
	UpdatedAt    time.Time      `json:"updated_at"`
	DeletedAt    gorm.DeletedAt `gorm:"index" json:"-"`
}

func (d *DrawResult) BeforeCreate(tx *gorm.DB) error {
	if d.ID == uuid.Nil {
		d.ID = uuid.New()
	}
	if d.DrawnAt.IsZero() {
		d.DrawnAt = time.Now()
	}
	return nil
}
