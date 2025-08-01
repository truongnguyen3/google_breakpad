package processor

import (
	"bufio"
	"encoding/json"
	"fmt"
	"os"
	"os/exec"
	"path/filepath"
	"regexp"
	"strings"
	"time"

	"breakpad-server/internal/models"

	"github.com/google/uuid"
)

// Processor handles crash dump processing
type Processor struct {
	storageDir    string
	symbolsDir    string
	processedDir  string
	minidumpStackwalkPath string
}

// New creates a new processor instance
func New(storageDir string) *Processor {
	p := &Processor{
		storageDir:   storageDir,
		symbolsDir:   filepath.Join(storageDir, "symbols"),
		processedDir: filepath.Join(storageDir, "processed"),
	}

	// Create required directories
	os.MkdirAll(p.storageDir, 0755)
	os.MkdirAll(p.symbolsDir, 0755)
	os.MkdirAll(p.processedDir, 0755)

	// Try to find minidump_stackwalk binary
	p.findMinidumpStackwalk()

	return p
}

// findMinidumpStackwalk tries to locate the minidump_stackwalk binary
func (p *Processor) findMinidumpStackwalk() {
	// Common locations for minidump_stackwalk
	locations := []string{
		"/usr/local/bin/minidump_stackwalk",
		"/usr/bin/minidump_stackwalk",
		"./minidump_stackwalk",
		"../src/processor/minidump_stackwalk",
		"./tools/minidump_stackwalk",
	}

	for _, location := range locations {
		if _, err := os.Stat(location); err == nil {
			p.minidumpStackwalkPath = location
			return
		}
	}

	// Try to find in PATH
	if path, err := exec.LookPath("minidump_stackwalk"); err == nil {
		p.minidumpStackwalkPath = path
	}
}

// SaveMinidump saves an uploaded minidump file
func (p *Processor) SaveMinidump(filename string, data []byte) (string, error) {
	// Generate unique filename
	id := uuid.New().String()
	ext := filepath.Ext(filename)
	if ext == "" {
		ext = ".dmp"
	}
	
	uniqueFilename := fmt.Sprintf("%s_%s%s", id, strings.TrimSuffix(filename, ext), ext)
	filePath := filepath.Join(p.storageDir, uniqueFilename)

	// Write file
	err := os.WriteFile(filePath, data, 0644)
	if err != nil {
		return "", err
	}

	return uniqueFilename, nil
}

// ProcessMinidump processes a minidump file and returns crash information
func (p *Processor) ProcessMinidump(minidumpPath string) (*ProcessingResult, error) {
	result := &ProcessingResult{
		ProcessedAt: time.Now().UTC(),
		Success:     false,
	}

	// Check if minidump_stackwalk is available
	if p.minidumpStackwalkPath == "" {
		result.Error = "minidump_stackwalk binary not found"
		return result, fmt.Errorf("minidump_stackwalk binary not found")
	}

	// Full path to minidump file
	fullMinidumpPath := filepath.Join(p.storageDir, minidumpPath)
	if !filepath.IsAbs(minidumpPath) {
		fullMinidumpPath = filepath.Join(p.storageDir, minidumpPath)
	} else {
		fullMinidumpPath = minidumpPath
	}

	// Check if file exists
	if _, err := os.Stat(fullMinidumpPath); os.IsNotExist(err) {
		result.Error = "minidump file not found"
		return result, fmt.Errorf("minidump file not found: %s", fullMinidumpPath)
	}

	// Run minidump_stackwalk
	cmd := exec.Command(p.minidumpStackwalkPath, fullMinidumpPath, p.symbolsDir)
	output, err := cmd.CombinedOutput()
	
	if err != nil {
		// Even if there's an error, we might have useful output
		result.Error = fmt.Sprintf("minidump_stackwalk error: %v", err)
	}

	result.RawOutput = string(output)

	// Parse the output
	p.parseStackwalkOutput(result, string(output))

	// Save processed output
	processedFile, err := p.saveProcessedOutput(minidumpPath, result)
	if err == nil {
		result.ProcessedFile = processedFile
	}

	result.Success = result.CrashReason != "" || result.StackTrace != ""

	return result, nil
}

// parseStackwalkOutput parses minidump_stackwalk output
func (p *Processor) parseStackwalkOutput(result *ProcessingResult, output string) {
	lines := strings.Split(output, "\n")
	var stackTraceLines []string
	inStackTrace := false

	for _, line := range lines {
		line = strings.TrimSpace(line)
		
		// Parse crash reason
		if strings.HasPrefix(line, "Crash reason:") {
			result.CrashReason = strings.TrimSpace(strings.TrimPrefix(line, "Crash reason:"))
		}
		
		// Parse crash address
		if strings.HasPrefix(line, "Crash address:") {
			result.CrashAddress = strings.TrimSpace(strings.TrimPrefix(line, "Crash address:"))
		}
		
		// Parse OS info
		if strings.HasPrefix(line, "Operating system:") {
			result.OSName = strings.TrimSpace(strings.TrimPrefix(line, "Operating system:"))
		}
		
		// Parse CPU architecture
		if strings.HasPrefix(line, "CPU:") {
			result.CPUArch = strings.TrimSpace(strings.TrimPrefix(line, "CPU:"))
		}
		
		// Stack trace detection
		if strings.HasPrefix(line, "Thread ") && strings.Contains(line, "(crashed)") {
			inStackTrace = true
			stackTraceLines = append(stackTraceLines, line)
			continue
		}
		
		if inStackTrace {
			if strings.HasPrefix(line, "Thread ") && !strings.Contains(line, "(crashed)") {
				// End of crashed thread stack trace
				break
			}
			if line != "" {
				stackTraceLines = append(stackTraceLines, line)
			}
		}
	}

	result.StackTrace = strings.Join(stackTraceLines, "\n")
	
	// Extract additional metadata
	result.Metadata = p.extractMetadata(output)
}

// extractMetadata extracts additional metadata from stackwalk output
func (p *Processor) extractMetadata(output string) string {
	metadata := make(map[string]interface{})
	
	// Regular expressions for various information
	patterns := map[string]*regexp.Regexp{
		"gpu_info":      regexp.MustCompile(`GPU:\s*(.+)`),
		"process_id":    regexp.MustCompile(`Process ID:\s*(\d+)`),
		"thread_count":  regexp.MustCompile(`Thread (\d+)`),
		"module_count":  regexp.MustCompile(`Loaded modules:\s*(\d+)`),
	}

	for key, pattern := range patterns {
		if match := pattern.FindStringSubmatch(output); len(match) > 1 {
			metadata[key] = match[1]
		}
	}

	// Count threads
	threadCount := len(regexp.MustCompile(`Thread \d+`).FindAllString(output, -1))
	if threadCount > 0 {
		metadata["thread_count"] = threadCount
	}

	// Extract loaded modules
	modules := p.extractLoadedModules(output)
	if len(modules) > 0 {
		metadata["loaded_modules"] = modules
	}

	if len(metadata) == 0 {
		return ""
	}

	jsonData, _ := json.Marshal(metadata)
	return string(jsonData)
}

// extractLoadedModules extracts loaded modules from stackwalk output
func (p *Processor) extractLoadedModules(output string) []map[string]string {
	var modules []map[string]string
	lines := strings.Split(output, "\n")
	inModulesSection := false

	for _, line := range lines {
		line = strings.TrimSpace(line)
		
		if strings.HasPrefix(line, "Loaded modules:") {
			inModulesSection = true
			continue
		}
		
		if inModulesSection && line == "" {
			break
		}
		
		if inModulesSection && strings.Contains(line, "|") {
			// Parse module line: address_range|module_name|version|debug_info
			parts := strings.Split(line, "|")
			if len(parts) >= 2 {
				module := map[string]string{
					"address_range": strings.TrimSpace(parts[0]),
					"name":         strings.TrimSpace(parts[1]),
				}
				if len(parts) > 2 {
					module["version"] = strings.TrimSpace(parts[2])
				}
				if len(parts) > 3 {
					module["debug_info"] = strings.TrimSpace(parts[3])
				}
				modules = append(modules, module)
			}
		}
	}

	return modules
}

// saveProcessedOutput saves the processed output to a file
func (p *Processor) saveProcessedOutput(minidumpPath string, result *ProcessingResult) (string, error) {
	// Generate processed filename
	baseName := strings.TrimSuffix(filepath.Base(minidumpPath), filepath.Ext(minidumpPath))
	processedFilename := fmt.Sprintf("%s_processed.txt", baseName)
	processedPath := filepath.Join(p.processedDir, processedFilename)

	// Create processed output content
	content := fmt.Sprintf("Breakpad Crash Report Processing Results\n")
	content += fmt.Sprintf("========================================\n")
	content += fmt.Sprintf("Processed at: %s\n", result.ProcessedAt.Format(time.RFC3339))
	content += fmt.Sprintf("Minidump file: %s\n", minidumpPath)
	content += fmt.Sprintf("Success: %t\n", result.Success)
	
	if result.Error != "" {
		content += fmt.Sprintf("Error: %s\n", result.Error)
	}
	
	content += fmt.Sprintf("\nCrash Information:\n")
	content += fmt.Sprintf("- Reason: %s\n", result.CrashReason)
	content += fmt.Sprintf("- Address: %s\n", result.CrashAddress)
	content += fmt.Sprintf("- OS: %s\n", result.OSName)
	content += fmt.Sprintf("- CPU: %s\n", result.CPUArch)
	
	if result.StackTrace != "" {
		content += fmt.Sprintf("\nStack Trace:\n%s\n", result.StackTrace)
	}
	
	if result.Metadata != "" {
		content += fmt.Sprintf("\nMetadata:\n%s\n", result.Metadata)
	}
	
	content += fmt.Sprintf("\nRaw minidump_stackwalk Output:\n")
	content += fmt.Sprintf("=====================================\n")
	content += result.RawOutput

	// Write to file
	err := os.WriteFile(processedPath, []byte(content), 0644)
	if err != nil {
		return "", err
	}

	return processedFilename, nil
}

// ProcessingResult holds the results of minidump processing
type ProcessingResult struct {
	ProcessedAt   time.Time `json:"processed_at"`
	Success       bool      `json:"success"`
	Error         string    `json:"error,omitempty"`
	CrashReason   string    `json:"crash_reason"`
	CrashAddress  string    `json:"crash_address"`
	OSName        string    `json:"os_name"`
	CPUArch       string    `json:"cpu_arch"`
	StackTrace    string    `json:"stack_trace"`
	Metadata      string    `json:"metadata"`
	RawOutput     string    `json:"raw_output"`
	ProcessedFile string    `json:"processed_file"`
}

// ValidateMinidump performs basic validation on a minidump file
func (p *Processor) ValidateMinidump(data []byte) error {
	if len(data) < 32 {
		return fmt.Errorf("file too small to be a valid minidump")
	}

	// Check for minidump signature (MDMP)
	signature := string(data[:4])
	if signature != "MDMP" {
		return fmt.Errorf("invalid minidump signature, expected MDMP, got %s", signature)
	}

	return nil
}