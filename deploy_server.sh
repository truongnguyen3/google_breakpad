#!/bin/bash

# Breakpad Server Quick Deployment Script
# Usage: ./deploy_server.sh

set -e

echo "🚀 Breakpad Server Deployment Script"
echo "===================================="

# Check if Docker is installed
if ! command -v docker &> /dev/null; then
    echo "❌ Docker not found. Please install Docker first."
    echo "   Ubuntu: sudo apt install docker.io docker-compose-v2"
    echo "   CentOS: sudo yum install docker docker-compose"
    exit 1
fi

# Check if Docker Compose is available
if ! command -v docker-compose &> /dev/null; then
    echo "❌ Docker Compose not found. Please install Docker Compose."
    exit 1
fi

echo "✅ Docker and Docker Compose found"

# Create required directories
echo "📁 Creating required directories..."
mkdir -p data/{crashes,symbols,processed}
mkdir -p ssl
mkdir -p config

# Set appropriate permissions
chmod 755 data/crashes data/symbols data/processed
echo "✅ Directories created with proper permissions"

# Create .env file if it doesn't exist
if [ ! -f .env ]; then
    echo "⚙️  Creating environment configuration..."
    cat > .env << 'EOF'
# Database Configuration
POSTGRES_USER=breakpad
POSTGRES_PASSWORD=breakpad_secure_password_change_me
POSTGRES_DB=breakpad_db

# Application Configuration
FLASK_ENV=production
SECRET_KEY=your_secret_key_change_me_in_production

# Redis Configuration
REDIS_URL=redis://redis:6379/0
EOF
    echo "✅ Created .env file (please update passwords in production)"
else
    echo "✅ .env file already exists"
fi

# Pull required images
echo "📦 Pulling Docker images..."
docker-compose pull

# Start services
echo "🚀 Starting Breakpad server services..."
docker-compose up -d

# Wait for services to start
echo "⏳ Waiting for services to start..."
sleep 10

# Check service status
echo "📊 Service Status:"
docker-compose ps

# Initialize database
echo "🗄️  Initializing database..."
docker-compose exec -T postgres psql -U breakpad -d breakpad_db -c "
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

CREATE TABLE IF NOT EXISTS symbol_files (
    id SERIAL PRIMARY KEY,
    module_name VARCHAR(255) NOT NULL,
    debug_id VARCHAR(100) NOT NULL,
    file_path VARCHAR(500) NOT NULL,
    upload_time TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    file_size BIGINT,
    UNIQUE(module_name, debug_id)
);

CREATE INDEX IF NOT EXISTS idx_crash_reports_crash_time ON crash_reports(crash_time);
CREATE INDEX IF NOT EXISTS idx_crash_reports_os_name ON crash_reports(os_name);
CREATE INDEX IF NOT EXISTS idx_symbol_files_module_debug ON symbol_files(module_name, debug_id);
"

echo ""
echo "🎉 Breakpad Server Deployment Complete!"
echo ""
echo "📋 Service Information:"
echo "   🌐 Web Dashboard: http://$(curl -s ifconfig.me || echo 'localhost')"
echo "   📊 Service Status: docker-compose ps"
echo "   📝 View Logs: docker-compose logs -f"
echo "   🛑 Stop Services: docker-compose down"
echo ""
echo "📁 Important Directories:"
echo "   💥 Crash Reports: ./data/crashes/"
echo "   🔣 Symbol Files: ./data/symbols/"
echo "   📊 Processed Reports: ./data/processed/"
echo ""
echo "🔧 Management Commands:"
echo "   📊 Monitor: docker stats"
echo "   🔍 Logs: docker-compose logs [service-name]"
echo "   🔄 Restart: docker-compose restart [service-name]"
echo ""
echo "⚠️  Security Note:"
echo "   - Update passwords in .env file for production"
echo "   - Consider setting up SSL/HTTPS for production use"
echo "   - Configure firewall to allow only necessary ports"
echo ""
echo "🚀 Your Breakpad server is now running!"