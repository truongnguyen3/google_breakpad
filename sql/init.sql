-- Initialize Breakpad crash reporting database

-- Create crash_reports table
CREATE TABLE IF NOT EXISTS crash_reports (
    id SERIAL PRIMARY KEY,
    minidump_file VARCHAR(255) NOT NULL,
    processed_file VARCHAR(255),
    crash_time TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    os_name VARCHAR(100),
    cpu_arch VARCHAR(100),
    crash_reason TEXT,
    crash_address VARCHAR(100),
    stack_trace TEXT,
    metadata JSONB,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Create symbol_files table
CREATE TABLE IF NOT EXISTS symbol_files (
    id SERIAL PRIMARY KEY,
    module_name VARCHAR(255) NOT NULL,
    debug_id VARCHAR(100) NOT NULL,
    file_path VARCHAR(500) NOT NULL,
    upload_time TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    file_size BIGINT,
    UNIQUE(module_name, debug_id)
);

-- Create indexes for better performance
CREATE INDEX IF NOT EXISTS idx_crash_reports_crash_time ON crash_reports(crash_time);
CREATE INDEX IF NOT EXISTS idx_crash_reports_os_name ON crash_reports(os_name);
CREATE INDEX IF NOT EXISTS idx_crash_reports_crash_reason ON crash_reports(crash_reason);
CREATE INDEX IF NOT EXISTS idx_symbol_files_module_debug ON symbol_files(module_name, debug_id);

-- Create a view for crash statistics
CREATE OR REPLACE VIEW crash_statistics AS
SELECT 
    DATE(crash_time) as crash_date,
    os_name,
    cpu_arch,
    crash_reason,
    COUNT(*) as crash_count
FROM crash_reports 
GROUP BY DATE(crash_time), os_name, cpu_arch, crash_reason;

-- Insert sample data (optional - remove in production)
-- This is just for testing the dashboard
INSERT INTO crash_reports (minidump_file, os_name, cpu_arch, crash_reason, crash_address, stack_trace) VALUES
('sample_crash_1.dmp', 'Android', 'arm64', 'SIGSEGV', '0x00000000', 'Sample stack trace for testing'),
('sample_crash_2.dmp', 'iOS', 'arm64', 'EXC_BAD_ACCESS', '0x12345678', 'Another sample stack trace')
ON CONFLICT DO NOTHING;