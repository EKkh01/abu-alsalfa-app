package models

import (
	"time"

	"github.com/google/uuid"
	"gorm.io/gorm"
)

// Member نموذج المشترك في السلفة
// ShareCount: 0.5 = نصف سهم, 1.0 = سهم كامل, 2.0 = سهمين
type Member struct {
	ID         uuid.UUID      `gorm:"type:varchar(36);primaryKey" json:"id"`
	SalfaID    uuid.UUID      `gorm:"type:varchar(36);not null;index" json:"salfa_id"`
	Salfa      Salfa          `gorm:"foreignKey:SalfaID" json:"-"`
	UserID     *uuid.UUID     `gorm:"type:varchar(36);index" json:"user_id"` // مرتبط بحساب إذا سجّل
	Name       string         `gorm:"not null;size:100" json:"name"`
	Phone      string         `gorm:"size:20" json:"phone"`
	ShareCount float64        `gorm:"not null;default:1.0" json:"share_count"` // 0.5, 1.0, 2.0
	// للأشخاص الذين يملكون نصف سهم مشترك
	PartnerMemberID *uuid.UUID `gorm:"type:varchar(36)" json:"partner_member_id,omitempty"`
	// هل تم سحبه في القرعة؟
	IsDrawn    bool           `gorm:"default:false" json:"is_drawn"`
	CreatedAt  time.Time      `json:"created_at"`
	UpdatedAt  time.Time      `json:"updated_at"`
	DeletedAt  gorm.DeletedAt `gorm:"index" json:"-"`

	// العلاقات
	DrawResult *DrawResult `gorm:"foreignKey:MemberID" json:"draw_result,omitempty"`
	Payments   []Payment   `gorm:"foreignKey:MemberID" json:"payments,omitempty"`
}

func (m *Member) BeforeCreate(tx *gorm.DB) error {
	if m.ID == uuid.Nil {
		m.ID = uuid.New()
	}
	return nil
}

// MonthlyInstallment يحسب قسط هذا المشترك بناءً على حصته
func (m *Member) MonthlyInstallment(baseInstallment float64) float64 {
	return baseInstallment * m.ShareCount
}
