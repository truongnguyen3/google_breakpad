package database

import (
	"time"

	"breakpad-server/internal/models"

	"gorm.io/driver/sqlite"
	"gorm.io/gorm"
	"gorm.io/gorm/logger"
)

// DB holds the database connection
var DB *gorm.DB

// Initialize sets up the SQLite database connection
func Initialize(dbPath string) (*gorm.DB, error) {
	var err error
	
	// Configure GORM with custom settings
	config := &gorm.Config{
		Logger: logger.Default.LogMode(logger.Silent),
		NowFunc: func() time.Time {
			return time.Now().UTC()
		},
	}

	// Connect to SQLite database
	DB, err = gorm.Open(sqlite.Open(dbPath), config)
	if err != nil {
		return nil, err
	}

	// Configure SQLite for better performance
	sqlDB, err := DB.DB()
	if err != nil {
		return nil, err
	}

	// SQLite optimizations
	sqlDB.Exec("PRAGMA journal_mode=WAL")
	sqlDB.Exec("PRAGMA synchronous=NORMAL")
	sqlDB.Exec("PRAGMA cache_size=1000")
	sqlDB.Exec("PRAGMA foreign_keys=ON")
	sqlDB.Exec("PRAGMA temp_store=MEMORY")

	// Set connection pool settings
	sqlDB.SetMaxIdleConns(5)
	sqlDB.SetMaxOpenConns(10)
	sqlDB.SetConnMaxLifetime(time.Hour)

	// Auto migrate the schemas
	err = DB.AutoMigrate(
		&models.CrashReport{},
		&models.SymbolFile{},
	)
	if err != nil {
		return nil, err
	}

	// Create indexes for better performance
	err = createIndexes(DB)
	if err != nil {
		return nil, err
	}

	return DB, nil
}

// createIndexes creates additional database indexes for performance
func createIndexes(db *gorm.DB) error {
	indexes := []string{
		"CREATE INDEX IF NOT EXISTS idx_crash_reports_crash_time ON crash_reports(crash_time DESC)",
		"CREATE INDEX IF NOT EXISTS idx_crash_reports_os_name ON crash_reports(os_name)",
		"CREATE INDEX IF NOT EXISTS idx_crash_reports_status ON crash_reports(processing_status)",
		"CREATE INDEX IF NOT EXISTS idx_crash_reports_created_at ON crash_reports(created_at DESC)",
		"CREATE INDEX IF NOT EXISTS idx_symbol_files_module_debug ON symbol_files(module_name, debug_id)",
		"CREATE UNIQUE INDEX IF NOT EXISTS idx_symbol_files_unique ON symbol_files(module_name, debug_id) WHERE deleted_at IS NULL",
	}

	for _, index := range indexes {
		if err := db.Exec(index).Error; err != nil {
			return err
		}
	}

	return nil
}

// GetStats returns crash statistics
func GetStats() (*models.CrashStatistics, error) {
	var stats models.CrashStatistics
	
	now := time.Now().UTC()
	today := time.Date(now.Year(), now.Month(), now.Day(), 0, 0, 0, 0, time.UTC)
	thisWeek := today.AddDate(0, 0, -int(today.Weekday()))
	thisMonth := time.Date(now.Year(), now.Month(), 1, 0, 0, 0, 0, time.UTC)

	// Total crashes
	DB.Model(&models.CrashReport{}).Count(&stats.TotalCrashes)

	// Crashes today
	DB.Model(&models.CrashReport{}).Where("crash_time >= ?", today).Count(&stats.CrashesToday)

	// Crashes this week
	DB.Model(&models.CrashReport{}).Where("crash_time >= ?", thisWeek).Count(&stats.CrashesThisWeek)

	// Crashes this month
	DB.Model(&models.CrashReport{}).Where("crash_time >= ?", thisMonth).Count(&stats.CrashesThisMonth)

	// Top crash reasons
	var crashReasons []models.CrashReasonStat
	DB.Model(&models.CrashReport{}).
		Select("crash_reason as reason, COUNT(*) as count").
		Where("crash_reason != ''").
		Group("crash_reason").
		Order("count DESC").
		Limit(10).
		Scan(&crashReasons)
	stats.TopCrashReasons = crashReasons

	// OS breakdown
	var osBreakdown []models.OSBreakdownStat
	DB.Model(&models.CrashReport{}).
		Select("os_name, COUNT(*) as count").
		Where("os_name != ''").
		Group("os_name").
		Order("count DESC").
		Scan(&osBreakdown)
	stats.OSBreakdown = osBreakdown

	// Recent crashes
	DB.Model(&models.CrashReport{}).
		Order("crash_time DESC").
		Limit(10).
		Find(&stats.RecentCrashes)

	return &stats, nil
}

// GetCrashReports returns paginated crash reports
func GetCrashReports(page, pageSize int, osFilter string) ([]models.CrashReport, int64, error) {
	var reports []models.CrashReport
	var total int64

	query := DB.Model(&models.CrashReport{})
	
	if osFilter != "" {
		query = query.Where("os_name = ?", osFilter)
	}

	// Get total count
	query.Count(&total)

	// Get paginated results
	offset := (page - 1) * pageSize
	err := query.Order("crash_time DESC").
		Offset(offset).
		Limit(pageSize).
		Find(&reports).Error

	return reports, total, err
}

// GetCrashReport returns a single crash report by ID
func GetCrashReport(id uint) (*models.CrashReport, error) {
	var report models.CrashReport
	err := DB.First(&report, id).Error
	if err != nil {
		return nil, err
	}
	return &report, nil
}

// CreateCrashReport creates a new crash report
func CreateCrashReport(report *models.CrashReport) error {
	return DB.Create(report).Error
}

// UpdateCrashReport updates an existing crash report
func UpdateCrashReport(report *models.CrashReport) error {
	return DB.Save(report).Error
}

// DeleteOldCrashReports deletes crash reports older than the specified duration
func DeleteOldCrashReports(olderThan time.Duration) (int64, error) {
	cutoff := time.Now().UTC().Add(-olderThan)
	result := DB.Where("crash_time < ?", cutoff).Delete(&models.CrashReport{})
	return result.RowsAffected, result.Error
}

// CreateSymbolFile creates a new symbol file record
func CreateSymbolFile(symbol *models.SymbolFile) error {
	return DB.Create(symbol).Error
}

// GetSymbolFile gets a symbol file by module name and debug ID
func GetSymbolFile(moduleName, debugID string) (*models.SymbolFile, error) {
	var symbol models.SymbolFile
	err := DB.Where("module_name = ? AND debug_id = ?", moduleName, debugID).First(&symbol).Error
	if err != nil {
		return nil, err
	}
	return &symbol, nil
}