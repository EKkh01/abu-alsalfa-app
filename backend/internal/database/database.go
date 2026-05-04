package database

import (
	"log"
	"abu-alsalfa/internal/models"

	"github.com/glebarez/sqlite"
	"gorm.io/gorm"
	"gorm.io/gorm/logger"
)

var DB *gorm.DB

func Connect() {
	var err error
	DB, err = gorm.Open(sqlite.Open("abu_alsalfa.db"), &gorm.Config{
		Logger: logger.Default.LogMode(logger.Info),
	})
	if err != nil {
		log.Fatalf("❌ فشل الاتصال بقاعدة البيانات: %v", err)
	}

	log.Println("✅ تم الاتصال بقاعدة البيانات SQLite بنجاح")
	autoMigrate()
}

func autoMigrate() {
	err := DB.AutoMigrate(
		&models.User{},
		&models.Salfa{},
		&models.Member{},
		&models.DrawResult{},
		&models.Payment{},
	)
	if err != nil {
		log.Fatalf("❌ فشل AutoMigrate: %v", err)
	}
	log.Println("✅ تم تحديث هيكل قاعدة البيانات بنجاح")
}
