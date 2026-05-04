package models

import (
	"time"

	"github.com/google/uuid"
	"gorm.io/gorm"
)

type VIPCode struct {
	ID        uuid.UUID      `gorm:"type:varchar(36);primaryKey" json:"id"`
	Code      string         `gorm:"type:varchar(50);uniqueIndex;not null" json:"code"`
	IsUsed    bool           `gorm:"default:false" json:"is_used"`
	UserID    uuid.UUID      `gorm:"type:varchar(36);index;not null" json:"user_id"`
	User      User           `gorm:"foreignKey:UserID" json:"-"`
	UsedAt    *time.Time     `json:"used_at"`
	CreatedAt time.Time      `json:"created_at"`
	UpdatedAt time.Time      `json:"updated_at"`
	DeletedAt gorm.DeletedAt `gorm:"index" json:"-"`
}

func (v *VIPCode) BeforeCreate(tx *gorm.DB) error {
	if v.ID == uuid.Nil {
		v.ID = uuid.New()
	}
	return nil
}
