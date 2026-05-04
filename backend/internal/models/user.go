package models

import (
	"time"

	"github.com/google/uuid"
	"gorm.io/gorm"
)

// UserRole تحدد نوع المستخدم
type UserRole string

const (
	RoleAdmin  UserRole = "admin"  // أبو السلفة
	RoleMember UserRole = "member" // مشترك عادي
)

// User نموذج المستخدم في النظام
type User struct {
	ID        uuid.UUID      `gorm:"type:varchar(36);primaryKey" json:"id"`
	Phone     string         `gorm:"uniqueIndex;not null;size:20" json:"phone"`
	Name      string         `gorm:"not null;size:100" json:"name"`
	Role      UserRole       `gorm:"type:varchar(20);default:'member'" json:"role"`
	Password  string         `gorm:"size:255" json:"-"` // فقط للآدمن
	FCMToken  string         `gorm:"size:500" json:"-"` // Firebase token للإشعارات
	IsActive  bool           `gorm:"default:true" json:"is_active"`
	IsVIP     bool           `gorm:"default:false" json:"is_vip"`
	CreatedAt time.Time      `json:"created_at"`
	UpdatedAt time.Time      `json:"updated_at"`
	DeletedAt gorm.DeletedAt `gorm:"index" json:"-"`
}

func (u *User) BeforeCreate(tx *gorm.DB) error {
	if u.ID == uuid.Nil {
		u.ID = uuid.New()
	}
	return nil
}
