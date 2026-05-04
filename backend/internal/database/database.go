package database

import (
	"log"
	"abu-alsalfa/internal/config"
	"abu-alsalfa/internal/models"

	"gorm.io/driver/mysql"
	"gorm.io/gorm"
	"gorm.io/gorm/logger"
)

var DB *gorm.DB

func Connect() {
	var err error
	DB, err = gorm.Open(mysql.Open(config.App.DBDSN), &gorm.Config{
		Logger: logger.Default.LogMode(logger.Info),
	})
	if err != nil {
		log.Fatalf("❌ فشل الاتصال بقاعدة البيانات MySQL: %v\n⚠️ تأكد من تشغيل خادم MySQL وإنشاء قاعدة البيانات '%s' في MySQL Workbench", err, config.App.DBName)
	}

	log.Println("✅ تم الاتصال بقاعدة البيانات MySQL بنجاح")
	autoMigrate()
}

func autoMigrate() {
	err := DB.AutoMigrate(
		&models.User{},
		&models.Salfa{},
		&models.Member{},
		&models.DrawResult{},
		&models.Payment{},
		&models.VIPCode{},
	)
	if err != nil {
		log.Fatalf("❌ فشل AutoMigrate: %v", err)
	}
	log.Println("✅ تم تحديث هيكل قاعدة البيانات بنجاح")

	// تم التحقق من هيكل قاعدة البيانات بنجاح
}
