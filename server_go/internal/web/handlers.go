package web

import (
	"html/template"
	"net/http"

	"github.com/gin-gonic/gin"
)

// IndexHandler serves the main dashboard page
func IndexHandler(c *gin.Context) {
	c.Header("Content-Type", "text/html")
	c.String(http.StatusOK, indexHTML)
}

// DashboardHandler serves the dashboard page
func DashboardHandler(c *gin.Context) {
	c.Header("Content-Type", "text/html")
	c.String(http.StatusOK, dashboardHTML)
}

// ReportsHandler serves the reports listing page
func ReportsHandler(c *gin.Context) {
	c.Header("Content-Type", "text/html")
	c.String(http.StatusOK, reportsHTML)
}

// ReportDetailHandler serves the individual report detail page
func ReportDetailHandler(c *gin.Context) {
	reportID := c.Param("id")
	tmpl := template.Must(template.New("report").Parse(reportDetailHTML))
	
	c.Header("Content-Type", "text/html")
	c.Status(http.StatusOK)
	
	tmpl.Execute(c.Writer, gin.H{
		"ReportID": reportID,
	})
}

// SetupStaticRoutes sets up static file routes
func SetupStaticRoutes(router *gin.Engine) {
	// Serve embedded CSS
	router.GET("/static/css/style.css", func(c *gin.Context) {
		c.Header("Content-Type", "text/css")
		c.String(http.StatusOK, cssContent)
	})

	// Serve embedded JavaScript
	router.GET("/static/js/app.js", func(c *gin.Context) {
		c.Header("Content-Type", "application/javascript")
		c.String(http.StatusOK, jsContent)
	})
}