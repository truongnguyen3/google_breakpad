package models

import (
	"time"
	"gorm.io/gorm"
)

// CrashReport represents a crash report entry
type CrashReport struct {
	ID            uint           `json:"id" gorm:"primaryKey"`
	MinidumpFile  string         `json:"minidump_file" gorm:"not null"`
	ProcessedFile string         `json:"processed_file"`
	CrashTime     time.Time      `json:"crash_time" gorm:"index"`
	OSName        string         `json:"os_name" gorm:"index"`
	CPUArch       string         `json:"cpu_arch"`
	CrashReason   string         `json:"crash_reason"`
	CrashAddress  string         `json:"crash_address"`
	StackTrace    string         `json:"stack_trace" gorm:"type:text"`
	Metadata      string         `json:"metadata" gorm:"type:text"` // JSON string
	ProcessingStatus string      `json:"processing_status" gorm:"default:'pending'"` // pending, processing, completed, failed
	CreatedAt     time.Time      `json:"created_at"`
	UpdatedAt     time.Time      `json:"updated_at"`
	DeletedAt     gorm.DeletedAt `json:"-" gorm:"index"`
}

// SymbolFile represents debug symbol files
type SymbolFile struct {
	ID         uint           `json:"id" gorm:"primaryKey"`
	ModuleName string         `json:"module_name" gorm:"not null;index"`
	DebugID    string         `json:"debug_id" gorm:"not null;index"`
	FilePath   string         `json:"file_path" gorm:"not null"`
	UploadTime time.Time      `json:"upload_time"`
	FileSize   int64          `json:"file_size"`
	CreatedAt  time.Time      `json:"created_at"`
	UpdatedAt  time.Time      `json:"updated_at"`
	DeletedAt  gorm.DeletedAt `json:"-" gorm:"index"`
}

// TableName sets the table name for SymbolFile
func (SymbolFile) TableName() string {
	return "symbol_files"
}

// TableName sets the table name for CrashReport
func (CrashReport) TableName() string {
	return "crash_reports"
}

// CrashStatistics represents aggregated crash statistics
type CrashStatistics struct {
	TotalCrashes     int64             `json:"total_crashes"`
	CrashesToday     int64             `json:"crashes_today"`
	CrashesThisWeek  int64             `json:"crashes_this_week"`
	CrashesThisMonth int64             `json:"crashes_this_month"`
	TopCrashReasons  []CrashReasonStat `json:"top_crash_reasons"`
	OSBreakdown      []OSBreakdownStat `json:"os_breakdown"`
	RecentCrashes    []CrashReport     `json:"recent_crashes"`
}

// CrashReasonStat represents crash reason statistics
type CrashReasonStat struct {
	Reason string `json:"reason"`
	Count  int64  `json:"count"`
}

// OSBreakdownStat represents OS breakdown statistics
type OSBreakdownStat struct {
	OSName string `json:"os_name"`
	Count  int64  `json:"count"`
}

// UploadResponse represents the response to a crash report upload
type UploadResponse struct {
	Success   bool   `json:"success"`
	Message   string `json:"message"`
	ReportID  uint   `json:"report_id,omitempty"`
	ProcessID string `json:"process_id,omitempty"`
}

// ProcessingJob represents a background processing job
type ProcessingJob struct {
	ID           string    `json:"id"`
	ReportID     uint      `json:"report_id"`
	Status       string    `json:"status"` // pending, processing, completed, failed
	Error        string    `json:"error,omitempty"`
	StartTime    time.Time `json:"start_time"`
	CompleteTime *time.Time `json:"complete_time,omitempty"`
}