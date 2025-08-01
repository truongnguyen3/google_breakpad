#!/bin/bash

# User data script for Breakpad Go Server on Amazon Linux 2

# Update system
yum update -y

# Install Docker
yum install -y docker
systemctl start docker
systemctl enable docker
usermod -a -G docker ec2-user

# Install tools
yum install -y htop curl wget unzip

# Wait for EBS volumes to be attached
sleep 30

# Format and mount database volume
if ! blkid ${database_device}; then
    mkfs.ext4 ${database_device}
fi
mkdir -p /opt/breakpad/database
mount ${database_device} /opt/breakpad/database
echo "${database_device} /opt/breakpad/database ext4 defaults,nofail 0 2" >> /etc/fstab

# Format and mount data volume
if ! blkid ${data_device}; then
    mkfs.ext4 ${data_device}
fi
mkdir -p /opt/breakpad/data
mount ${data_device} /opt/breakpad/data
echo "${data_device} /opt/breakpad/data ext4 defaults,nofail 0 2" >> /etc/fstab

# Set permissions
chown -R ec2-user:ec2-user /opt/breakpad

# Create application configuration
cat > /opt/breakpad/config.yaml << EOF
# Breakpad Server Configuration
port: "${app_port}"
host: "0.0.0.0"
debug: ${app_config.debug}

# Database settings
database: "/opt/breakpad/database/breakpad.db"

# Storage settings
storage: "/opt/breakpad/data"

# Processing settings
processing:
  max_file_size: ${app_config.max_file_size}
  workers: ${app_config.workers}
  cleanup:
    retain_days: ${app_config.retain_days}
    interval_hours: ${app_config.cleanup_hours}

# Logging settings
logging:
  level: "${app_config.log_level}"
  format: "json"

# Web UI settings
web:
  enabled: true
  page_size: ${app_config.page_size}

# Security settings
security:
  cors_enabled: true
  cors_origins: []
EOF

# Create Docker Compose file
cat > /opt/breakpad/docker-compose.yml << EOF
version: '3.8'

services:
  breakpad-server:
    image: ${app_image}
    container_name: breakpad-server
    restart: unless-stopped
    ports:
      - "${app_port}:${app_port}"
    volumes:
      - /opt/breakpad/config.yaml:/app/config.yaml:ro
      - /opt/breakpad/database:/app/database
      - /opt/breakpad/data:/app/data
    environment:
      - CONFIG_FILE=/app/config.yaml
    healthcheck:
      test: ["CMD", "curl", "-f", "http://localhost:${app_port}/health"]
      interval: 30s
      timeout: 10s
      retries: 3
      start_period: 40s
    logging:
      driver: "json-file"
      options:
        max-size: "10m"
        max-file: "3"
EOF

# Create systemd service for Docker Compose
cat > /etc/systemd/system/breakpad-server.service << EOF
[Unit]
Description=Breakpad Server
Requires=docker.service
After=docker.service

[Service]
Type=oneshot
RemainAfterExit=yes
WorkingDirectory=/opt/breakpad
ExecStart=/usr/local/bin/docker-compose up -d
ExecStop=/usr/local/bin/docker-compose down
TimeoutStartSec=0

[Install]
WantedBy=multi-user.target
EOF

# Install Docker Compose
curl -L "https://github.com/docker/compose/releases/latest/download/docker-compose-$(uname -s)-$(uname -m)" -o /usr/local/bin/docker-compose
chmod +x /usr/local/bin/docker-compose

# Start the service
systemctl daemon-reload
systemctl enable breakpad-server
systemctl start breakpad-server

# Create health check script
cat > /opt/breakpad/health-check.sh << 'EOF'
#!/bin/bash
# Simple health check script

HEALTH_URL="http://localhost:${app_port}/health"
MAX_RETRIES=3
RETRY_DELAY=5

for i in $(seq 1 $MAX_RETRIES); do
    if curl -f "$HEALTH_URL" >/dev/null 2>&1; then
        echo "Health check passed"
        exit 0
    fi
    echo "Health check failed (attempt $i/$MAX_RETRIES)"
    sleep $RETRY_DELAY
done

echo "Health check failed after $MAX_RETRIES attempts"
exit 1
EOF

chmod +x /opt/breakpad/health-check.sh

# Set up log rotation
cat > /etc/logrotate.d/breakpad << EOF
/var/log/breakpad/*.log {
    daily
    missingok
    rotate 7
    compress
    delaycompress
    notifempty
    create 644 ec2-user ec2-user
}
EOF

# Create backup script
cat > /opt/breakpad/backup.sh << 'EOF'
#!/bin/bash
# Backup script for Breakpad data

BACKUP_DIR="/opt/breakpad/backups"
DATE=$(date +%Y%m%d_%H%M%S)
DATABASE_FILE="/opt/breakpad/database/breakpad.db"

mkdir -p $BACKUP_DIR

# Backup database
if [ -f "$DATABASE_FILE" ]; then
    cp "$DATABASE_FILE" "$BACKUP_DIR/breakpad_db_$DATE.db"
    echo "Database backup created: $BACKUP_DIR/breakpad_db_$DATE.db"
fi

# Backup data directory (tar.gz)
tar -czf "$BACKUP_DIR/breakpad_data_$DATE.tar.gz" -C /opt/breakpad/data .
echo "Data backup created: $BACKUP_DIR/breakpad_data_$DATE.tar.gz"

# Clean up old backups (keep last 7 days)
find $BACKUP_DIR -type f -mtime +7 -delete

echo "Backup completed: $DATE"
EOF

chmod +x /opt/breakpad/backup.sh

# Add backup to crontab (daily at 2 AM)
echo "0 2 * * * /opt/breakpad/backup.sh >> /var/log/breakpad-backup.log 2>&1" | crontab -u ec2-user -

# Final status check
sleep 60
systemctl status breakpad-server

echo "Breakpad Go Server installation completed!"
echo "Application should be available at http://$(curl -s http://169.254.169.254/latest/meta-data/public-hostname):${app_port}"
