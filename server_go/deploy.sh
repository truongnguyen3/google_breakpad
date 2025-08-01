#!/bin/bash

# Breakpad Go Server Quick Deployment Script
# Usage: ./deploy.sh [--build] [--docker] [--production]

set -e

echo "🚀 Breakpad Go Server Deployment"
echo "================================"

# Parse command line arguments
BUILD_FROM_SOURCE=false
USE_DOCKER=false
PRODUCTION_MODE=false

while [[ $# -gt 0 ]]; do
    case $1 in
        --build)
            BUILD_FROM_SOURCE=true
            shift
            ;;
        --docker)
            USE_DOCKER=true
            shift
            ;;
        --production)
            PRODUCTION_MODE=true
            shift
            ;;
        -h|--help)
            echo "Usage: $0 [OPTIONS]"
            echo ""
            echo "Options:"
            echo "  --build        Build from source instead of using pre-built binary"
            echo "  --docker       Deploy using Docker"
            echo "  --production   Enable production mode (systemd service)"
            echo "  -h, --help     Show this help message"
            exit 0
            ;;
        *)
            echo "Unknown option: $1"
            echo "Use --help for usage information"
            exit 1
            ;;
    esac
done

# Check prerequisites
check_prerequisites() {
    echo "🔍 Checking prerequisites..."
    
    if [[ "$USE_DOCKER" == true ]]; then
        if ! command -v docker &> /dev/null; then
            echo "❌ Docker not found. Please install Docker first."
            exit 1
        fi
        echo "✅ Docker found"
        return
    fi
    
    if [[ "$BUILD_FROM_SOURCE" == true ]]; then
        if ! command -v go &> /dev/null; then
            echo "❌ Go not found. Please install Go 1.21+ or use pre-built binary."
            exit 1
        fi
        
        if ! command -v make &> /dev/null; then
            echo "❌ Make not found. Please install make or use pre-built binary."
            exit 1
        fi
        
        echo "✅ Go and Make found"
    fi
}

# Create required directories
setup_directories() {
    echo "📁 Creating directories..."
    mkdir -p data/{crashes,symbols,processed}
    mkdir -p logs
    chmod 755 data/{crashes,symbols,processed}
    echo "✅ Directories created"
}

# Build from source
build_application() {
    if [[ "$BUILD_FROM_SOURCE" == true ]]; then
        echo "🔨 Building from source..."
        make deps
        make build
        echo "✅ Build completed"
    else
        echo "📦 Using pre-built binary (if available)"
        if [[ ! -f "build/breakpad-server" ]]; then
            echo "❌ No pre-built binary found. Use --build to build from source."
            exit 1
        fi
    fi
}

# Deploy with Docker
deploy_docker() {
    echo "🐳 Deploying with Docker..."
    
    # Build Docker image
    make docker-build
    
    # Create docker-compose.yml if it doesn't exist
    if [[ ! -f "docker-compose.yml" ]]; then
        cat > docker-compose.yml << 'EOF'
version: '3.8'

services:
  breakpad-server:
    build: .
    ports:
      - "8080:8080"
    volumes:
      - ./data:/app/data
      - ./logs:/app/logs
    environment:
      - BREAKPAD_DEBUG=false
      - BREAKPAD_HOST=0.0.0.0
      - BREAKPAD_PORT=8080
    restart: unless-stopped
    healthcheck:
      test: ["CMD", "wget", "--no-verbose", "--tries=1", "--spider", "http://localhost:8080/health"]
      interval: 30s
      timeout: 10s
      retries: 3
      start_period: 40s
EOF
        echo "✅ Created docker-compose.yml"
    fi
    
    # Start container
    docker-compose up -d
    
    echo "✅ Docker deployment completed"
    echo "🌐 Server running at: http://localhost:8080"
    return
}

# Create configuration file
create_config() {
    if [[ ! -f "config.yaml" ]]; then
        echo "⚙️ Creating configuration file..."
        cat > config.yaml << EOF
# Breakpad Server Configuration
port: "8080"
host: "0.0.0.0"
database: "./data/breakpad.db"
storage: "./data"
debug: false

processing:
  max_file_size: 100
  workers: 2
  cleanup:
    retain_days: 90
    interval_hours: 24

logging:
  level: "info"
  format: "text"

web:
  enabled: true
  page_size: 20

security:
  cors_enabled: true
  cors_origins: []
  rate_limit_enabled: false
  rate_limit_rpm: 60
EOF
        echo "✅ Configuration file created"
    else
        echo "✅ Configuration file already exists"
    fi
}

# Setup systemd service (production mode)
setup_systemd_service() {
    echo "🔧 Setting up systemd service..."
    
    # Get current directory and user
    CURRENT_DIR=$(pwd)
    CURRENT_USER=$(whoami)
    
    # Create systemd service file
    sudo tee /etc/systemd/system/breakpad-server.service > /dev/null << EOF
[Unit]
Description=Breakpad Crash Reporting Server
Documentation=https://github.com/your-repo/breakpad-server
After=network.target
Wants=network.target

[Service]
Type=simple
User=$CURRENT_USER
Group=$CURRENT_USER
WorkingDirectory=$CURRENT_DIR
ExecStart=$CURRENT_DIR/build/breakpad-server --config $CURRENT_DIR/config.yaml
ExecReload=/bin/kill -HUP \$MAINPID
KillMode=mixed
KillSignal=SIGTERM
TimeoutStopSec=5
Restart=always
RestartSec=5
StartLimitInterval=0

# Security settings
NoNewPrivileges=yes
PrivateTmp=yes
ProtectSystem=strict
ReadWritePaths=$CURRENT_DIR/data $CURRENT_DIR/logs
ProtectHome=yes

# Logging
StandardOutput=journal
StandardError=journal
SyslogIdentifier=breakpad-server

[Install]
WantedBy=multi-user.target
EOF
    
    # Reload systemd and enable service
    sudo systemctl daemon-reload
    sudo systemctl enable breakpad-server
    
    echo "✅ Systemd service created and enabled"
}

# Start the service
start_service() {
    if [[ "$PRODUCTION_MODE" == true ]]; then
        echo "🚀 Starting systemd service..."
        sudo systemctl start breakpad-server
        sleep 2
        
        # Check service status
        if sudo systemctl is-active --quiet breakpad-server; then
            echo "✅ Service started successfully"
            sudo systemctl status breakpad-server --no-pager -l
        else
            echo "❌ Service failed to start"
            sudo systemctl status breakpad-server --no-pager -l
            echo ""
            echo "Check logs with: sudo journalctl -u breakpad-server -f"
            exit 1
        fi
    else
        echo "🚀 Starting server..."
        echo "Note: Use Ctrl+C to stop the server"
        echo ""
        ./build/breakpad-server --config config.yaml
    fi
}

# Get server info
get_server_info() {
    echo ""
    echo "🎉 Deployment completed successfully!"
    echo ""
    echo "📋 Server Information:"
    
    if [[ "$USE_DOCKER" == true ]]; then
        echo "   🐳 Running in Docker container"
        echo "   📊 View logs: docker-compose logs -f"
        echo "   🛑 Stop server: docker-compose down"
    elif [[ "$PRODUCTION_MODE" == true ]]; then
        echo "   🔧 Running as systemd service"
        echo "   📊 View logs: sudo journalctl -u breakpad-server -f"
        echo "   🛑 Stop server: sudo systemctl stop breakpad-server"
        echo "   🔄 Restart server: sudo systemctl restart breakpad-server"
    else
        echo "   🖥️  Running in foreground mode"
        echo "   🛑 Stop server: Press Ctrl+C"
    fi
    
    echo ""
    echo "🌐 Access Points:"
    echo "   📊 Web Dashboard: http://localhost:8080"
    echo "   🔧 Health Check: http://localhost:8080/health"
    echo "   📝 API Documentation: http://localhost:8080/api"
    echo ""
    echo "📁 Important Paths:"
    echo "   💥 Crash Reports: ./data/crashes/"
    echo "   🔣 Symbol Files: ./data/symbols/"
    echo "   📊 Processed Reports: ./data/processed/"
    echo "   🗄️  Database: ./data/breakpad.db"
    echo "   ⚙️  Configuration: ./config.yaml"
    
    if [[ "$PRODUCTION_MODE" == true ]]; then
        echo "   📋 Service Logs: sudo journalctl -u breakpad-server"
    fi
    
    echo ""
    echo "🔧 Management Commands:"
    if [[ "$USE_DOCKER" == true ]]; then
        echo "   📊 View stats: docker-compose exec breakpad-server wget -qO- http://localhost:8080/api/stats"
        echo "   🔄 Restart: docker-compose restart"
        echo "   📋 Logs: docker-compose logs -f breakpad-server"
    elif [[ "$PRODUCTION_MODE" == true ]]; then
        echo "   📊 Service status: sudo systemctl status breakpad-server"
        echo "   🔄 Restart: sudo systemctl restart breakpad-server"
        echo "   📋 Logs: sudo journalctl -u breakpad-server -f"
    fi
    
    echo ""
    echo "📚 Next Steps:"
    echo "   1. Configure your mobile apps to upload to: http://your-server:8080/submit"
    echo "   2. Upload symbol files via: http://your-server:8080/api/symbols"
    echo "   3. Monitor crashes via web dashboard"
    echo ""
    echo "🆘 Support:"
    echo "   📖 Documentation: ./README.md"
    echo "   🐛 Issues: https://github.com/your-repo/issues"
    echo ""
    echo "✨ Happy crash reporting!"
}

# Main deployment flow
main() {
    check_prerequisites
    setup_directories
    
    if [[ "$USE_DOCKER" == true ]]; then
        deploy_docker
        get_server_info
        return
    fi
    
    build_application
    create_config
    
    if [[ "$PRODUCTION_MODE" == true ]]; then
        setup_systemd_service
    fi
    
    start_service
    get_server_info
}

# Handle script interruption
trap 'echo ""; echo "⚠️ Deployment interrupted"; exit 1' INT

# Run main function
main