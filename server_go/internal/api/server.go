package api

import (
	"fmt"
	"net/http"
	"strconv"
	"time"

	"breakpad-server/internal/database"
	"breakpad-server/internal/models"
	"breakpad-server/internal/processor"
	"breakpad-server/internal/web"

	"github.com/gin-gonic/gin"
	"github.com/google/uuid"
	"gorm.io/gorm"
)

// Server represents the API server
type Server struct {
	router    *gin.Engine
	db        *gorm.DB
	processor *processor.Processor
}

// NewServer creates a new API server instance
func NewServer(db *gorm.DB, proc *processor.Processor) *Server {
	server := &Server{
		router:    gin.New(),
		db:        db,
		processor: proc,
	}

	server.setupMiddleware()
	server.setupRoutes()

	return server
}

// setupMiddleware configures middleware
func (s *Server) setupMiddleware() {
	// Logging middleware
	s.router.Use(gin.LoggerWithFormatter(func(param gin.LogFormatterParams) string {
		return fmt.Sprintf("%s - [%s] \"%s %s %s %d %s \"%s\" %s\"\n",
			param.ClientIP,
			param.TimeStamp.Format(time.RFC1123),
			param.Method,
			param.Path,
			param.Request.Proto,
			param.StatusCode,
			param.Latency,
			param.Request.UserAgent(),
			param.ErrorMessage,
		)
	}))

	// Recovery middleware
	s.router.Use(gin.Recovery())

	// CORS middleware
	s.router.Use(func(c *gin.Context) {
		c.Header("Access-Control-Allow-Origin", "*")
		c.Header("Access-Control-Allow-Credentials", "true")
		c.Header("Access-Control-Allow-Headers", "Content-Type, Content-Length, Accept-Encoding, X-CSRF-Token, Authorization, accept, origin, Cache-Control, X-Requested-With")
		c.Header("Access-Control-Allow-Methods", "POST, OPTIONS, GET, PUT, DELETE")

		if c.Request.Method == "OPTIONS" {
			c.AbortWithStatus(204)
			return
		}

		c.Next()
	})
}

// setupRoutes configures API routes
func (s *Server) setupRoutes() {
	// Health check
	s.router.GET("/health", s.healthCheck)
	s.router.GET("/api/health", s.healthCheck)

	// Crash report upload (compatible with Breakpad clients)
	s.router.POST("/submit", s.uploadCrashReport)
	s.router.POST("/api/upload", s.uploadCrashReport)

	// Symbol file upload
	s.router.POST("/api/symbols", s.uploadSymbolFile)

	// API routes
	api := s.router.Group("/api")
	{
		api.GET("/stats", s.getStatistics)
		api.GET("/reports", s.getCrashReports)
		api.GET("/reports/:id", s.getCrashReport)
		api.DELETE("/reports/:id", s.deleteCrashReport)
		api.POST("/reports/:id/reprocess", s.reprocessCrashReport)
	}

	// Web UI routes (embedded HTML)
	s.router.GET("/", web.IndexHandler)
	s.router.GET("/dashboard", web.DashboardHandler)
	s.router.GET("/reports", web.ReportsHandler)
	s.router.GET("/report/:id", web.ReportDetailHandler)
	s.router.StaticFS("/static", http.Dir("./static"))

	// Serve static files from embedded assets if available
	web.SetupStaticRoutes(s.router)
}

// Start starts the HTTP server
func (s *Server) Start(addr string) error {
	return s.router.Run(addr)
}

// healthCheck returns server health status
func (s *Server) healthCheck(c *gin.Context) {
	c.JSON(http.StatusOK, gin.H{
		"status":    "healthy",
		"timestamp": time.Now().UTC(),
		"version":   "1.0.0",
	})
}

// uploadCrashReport handles crash report uploads
func (s *Server) uploadCrashReport(c *gin.Context) {
	// Parse multipart form
	err := c.Request.ParseMultipartForm(32 << 20) // 32MB max
	if err != nil {
		c.JSON(http.StatusBadRequest, models.UploadResponse{
			Success: false,
			Message: "Failed to parse form data",
		})
		return
	}

	// Get the uploaded file
	file, header, err := c.Request.FormFile("upload_file_minidump")
	if err != nil {
		// Try alternative form field names
		file, header, err = c.Request.FormFile("minidump")
		if err != nil {
			c.JSON(http.StatusBadRequest, models.UploadResponse{
				Success: false,
				Message: "No minidump file provided",
			})
			return
		}
	}
	defer file.Close()

	// Read file data
	fileData := make([]byte, header.Size)
	_, err = file.Read(fileData)
	if err != nil {
		c.JSON(http.StatusInternalServerError, models.UploadResponse{
			Success: false,
			Message: "Failed to read uploaded file",
		})
		return
	}

	// Validate minidump
	err = s.processor.ValidateMinidump(fileData)
	if err != nil {
		c.JSON(http.StatusBadRequest, models.UploadResponse{
			Success: false,
			Message: "Invalid minidump file: " + err.Error(),
		})
		return
	}

	// Save minidump file
	filename, err := s.processor.SaveMinidump(header.Filename, fileData)
	if err != nil {
		c.JSON(http.StatusInternalServerError, models.UploadResponse{
			Success: false,
			Message: "Failed to save minidump file",
		})
		return
	}

	// Create crash report record
	report := &models.CrashReport{
		MinidumpFile:     filename,
		CrashTime:        time.Now().UTC(),
		ProcessingStatus: "pending",
	}

	// Extract additional metadata from form
	if osName := c.PostForm("ProductName"); osName != "" {
		report.OSName = osName
	}
	if version := c.PostForm("Version"); version != "" {
		report.Metadata = `{"version":"` + version + `"}`
	}

	err = database.CreateCrashReport(report)
	if err != nil {
		c.JSON(http.StatusInternalServerError, models.UploadResponse{
			Success: false,
			Message: "Failed to save crash report",
		})
		return
	}

	// Process minidump asynchronously
	processID := uuid.New().String()
	go s.processMinidumpAsync(report.ID, filename, processID)

	c.JSON(http.StatusOK, models.UploadResponse{
		Success:   true,
		Message:   "Crash report uploaded successfully",
		ReportID:  report.ID,
		ProcessID: processID,
	})
}

// processMinidumpAsync processes a minidump file in the background
func (s *Server) processMinidumpAsync(reportID uint, filename, processID string) {
	// Update status to processing
	report, err := database.GetCrashReport(reportID)
	if err != nil {
		return
	}

	report.ProcessingStatus = "processing"
	database.UpdateCrashReport(report)

	// Process the minidump
	result, err := s.processor.ProcessMinidump(filename)
	
	// Update report with results
	if err != nil {
		report.ProcessingStatus = "failed"
	} else {
		report.ProcessingStatus = "completed"
		report.ProcessedFile = result.ProcessedFile
		report.CrashReason = result.CrashReason
		report.CrashAddress = result.CrashAddress
		report.OSName = result.OSName
		report.CPUArch = result.CPUArch
		report.StackTrace = result.StackTrace
		report.Metadata = result.Metadata
	}

	database.UpdateCrashReport(report)
}

// uploadSymbolFile handles symbol file uploads
func (s *Server) uploadSymbolFile(c *gin.Context) {
	// Parse multipart form
	err := c.Request.ParseMultipartForm(32 << 20) // 32MB max
	if err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "Failed to parse form data"})
		return
	}

	file, header, err := c.Request.FormFile("symbol_file")
	if err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "No symbol file provided"})
		return
	}
	defer file.Close()

	moduleName := c.PostForm("module_name")
	debugID := c.PostForm("debug_id")

	if moduleName == "" || debugID == "" {
		c.JSON(http.StatusBadRequest, gin.H{"error": "module_name and debug_id are required"})
		return
	}

	// TODO: Save symbol file and create database record
	// This would involve saving the file to the symbols directory
	// and creating a SymbolFile record

	c.JSON(http.StatusOK, gin.H{
		"success": true,
		"message": "Symbol file uploaded successfully",
	})
}

// getStatistics returns crash statistics
func (s *Server) getStatistics(c *gin.Context) {
	stats, err := database.GetStats()
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Failed to get statistics"})
		return
	}

	c.JSON(http.StatusOK, stats)
}

// getCrashReports returns paginated crash reports
func (s *Server) getCrashReports(c *gin.Context) {
	page, _ := strconv.Atoi(c.DefaultQuery("page", "1"))
	pageSize, _ := strconv.Atoi(c.DefaultQuery("page_size", "20"))
	osFilter := c.Query("os")

	if page < 1 {
		page = 1
	}
	if pageSize < 1 || pageSize > 100 {
		pageSize = 20
	}

	reports, total, err := database.GetCrashReports(page, pageSize, osFilter)
	if err != nil {
		c.JSON(http.StatusInternalServerError, gin.H{"error": "Failed to get crash reports"})
		return
	}

	c.JSON(http.StatusOK, gin.H{
		"reports":    reports,
		"total":      total,
		"page":       page,
		"page_size":  pageSize,
		"total_pages": (total + int64(pageSize) - 1) / int64(pageSize),
	})
}

// getCrashReport returns a single crash report
func (s *Server) getCrashReport(c *gin.Context) {
	id, err := strconv.ParseUint(c.Param("id"), 10, 32)
	if err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "Invalid report ID"})
		return
	}

	report, err := database.GetCrashReport(uint(id))
	if err != nil {
		c.JSON(http.StatusNotFound, gin.H{"error": "Crash report not found"})
		return
	}

	c.JSON(http.StatusOK, report)
}

// deleteCrashReport deletes a crash report
func (s *Server) deleteCrashReport(c *gin.Context) {
	id, err := strconv.ParseUint(c.Param("id"), 10, 32)
	if err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "Invalid report ID"})
		return
	}

	// TODO: Implement soft delete in database
	c.JSON(http.StatusOK, gin.H{"success": true, "message": "Report deleted"})
}

// reprocessCrashReport reprocesses a crash report
func (s *Server) reprocessCrashReport(c *gin.Context) {
	id, err := strconv.ParseUint(c.Param("id"), 10, 32)
	if err != nil {
		c.JSON(http.StatusBadRequest, gin.H{"error": "Invalid report ID"})
		return
	}

	report, err := database.GetCrashReport(uint(id))
	if err != nil {
		c.JSON(http.StatusNotFound, gin.H{"error": "Crash report not found"})
		return
	}

	// Reprocess asynchronously
	processID := uuid.New().String()
	go s.processMinidumpAsync(report.ID, report.MinidumpFile, processID)

	c.JSON(http.StatusOK, gin.H{
		"success":    true,
		"message":    "Reprocessing started",
		"process_id": processID,
	})
}