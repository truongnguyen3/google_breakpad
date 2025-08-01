# 🚀 Breakpad Server Cloud Deployment Guide

This guide explains how to deploy the Breakpad crash reporting server to the cloud using Docker.

## 📋 **Overview of Docker Files**

### **1. `docker-compose.yml` - Main Orchestration File** 
- **Purpose**: Coordinates all services together
- **Use Case**: **Deploy this for complete server setup**
- **Contains**: 5 services (nginx, crash-processor, web-dashboard, postgres, redis)

### **2. `Dockerfile.processor` - Crash Processing Service**
- **Purpose**: Builds the service that processes minidump files into readable stack traces
- **Use Case**: Used automatically by docker-compose (don't deploy separately)
- **Contains**: Ubuntu-based container with Breakpad processor tools

### **3. `Dockerfile.dashboard` - Web Dashboard Service**
- **Purpose**: Builds the web interface for viewing crash reports
- **Use Case**: Used automatically by docker-compose (don't deploy separately)
- **Contains**: Python Flask web application

---

## 🎯 **For Cloud Deployment: Use `docker-compose.yml`**

**The `docker-compose.yml` is your main deployment file** - it automatically uses the other Dockerfiles to build a complete crash reporting system.

---

## ☁️ **Cloud Deployment Instructions**

### **Prerequisites**
- Cloud server with Docker and Docker Compose installed
- At least 2GB RAM and 10GB storage
- Domain name (optional but recommended)

### **Step 1: Prepare Your Server**

```bash
# SSH into your cloud server
ssh your-username@your-server-ip

# Install Docker (Ubuntu/Debian)
sudo apt update
sudo apt install -y docker.io docker-compose-v2

# Start Docker service
sudo systemctl start docker
sudo systemctl enable docker

# Add user to docker group (optional)
sudo usermod -aG docker $USER
# Log out and back in for group changes to take effect
```

### **Step 2: Upload Breakpad Files**

```bash
# Option A: Clone from your repository
git clone your-breakpad-repo
cd breakpad

# Option B: Upload via SCP
scp -r /path/to/breakpad/ your-username@your-server-ip:/home/your-username/
```

### **Step 3: Create Required Directories**

```bash
# Create data directories
mkdir -p data/{crashes,symbols,processed}
mkdir -p ssl
mkdir -p config

# Set permissions
chmod 755 data/crashes data/symbols data/processed
```

### **Step 4: Configure Environment (Optional)**

Create a `.env` file for production settings:

```bash
cat > .env << 'EOF'
# Database Configuration
POSTGRES_USER=breakpad
POSTGRES_PASSWORD=your_secure_password_here
POSTGRES_DB=breakpad_db

# Application Configuration
FLASK_ENV=production
SECRET_KEY=your_secret_key_here

# External URLs (if using domain)
EXTERNAL_URL=https://your-domain.com
EOF
```

### **Step 5: Deploy with Docker Compose**

```bash
# Start all services
docker-compose up -d

# Check service status
docker-compose ps

# View logs
docker-compose logs -f
```

### **Step 6: Initialize Database**

```bash
# Access the database container
docker-compose exec postgres psql -U breakpad -d breakpad_db

# Run the initialization SQL
\i /app/sql/init.sql
\q
```

### **Step 7: Test the Deployment**

```bash
# Check if services are running
curl http://your-server-ip/

# Upload a test crash report (optional)
curl -X POST -F "upload_file_minidump=@test.dmp" http://your-server-ip/upload
```

---

## 🌐 **Cloud Platform Specific Instructions**

### **AWS EC2**
1. Launch EC2 instance (t3.medium or larger)
2. Configure Security Group: ports 80, 443, 22
3. Use Elastic IP for static IP
4. Optional: Use ALB for load balancing

```bash
# AWS specific - Update security group
aws ec2 authorize-security-group-ingress \
    --group-id sg-xxxxxxxxx \
    --protocol tcp \
    --port 80 \
    --cidr 0.0.0.0/0
```

### **Google Cloud Platform**
1. Create Compute Engine instance (e2-medium or larger)
2. Configure firewall rules for HTTP/HTTPS
3. Use static external IP

```bash
# GCP specific - Create firewall rule
gcloud compute firewall-rules create allow-breakpad \
    --allow tcp:80,tcp:443 \
    --source-ranges 0.0.0.0/0
```

### **Digital Ocean**
1. Create Droplet (2GB RAM or larger)
2. Use floating IP for static IP
3. Configure Cloud Firewall

### **Azure**
1. Create Virtual Machine (Standard_B2s or larger)
2. Configure Network Security Group
3. Use static public IP

---

## 🔒 **Production Security Setup**

### **1. SSL/HTTPS Configuration**

```bash
# Install Certbot for Let's Encrypt
sudo apt install certbot

# Get SSL certificate
sudo certbot certonly --standalone -d your-domain.com

# Copy certificates to ssl directory
sudo cp /etc/letsencrypt/live/your-domain.com/fullchain.pem ssl/
sudo cp /etc/letsencrypt/live/your-domain.com/privkey.pem ssl/

# Update nginx configuration for HTTPS
# Edit nginx/conf.d/default.conf to enable SSL
```

### **2. Firewall Configuration**

```bash
# Ubuntu UFW firewall
sudo ufw enable
sudo ufw allow ssh
sudo ufw allow 80
sudo ufw allow 443
```

### **3. Monitoring Setup**

```bash
# Add monitoring to docker-compose.yml
docker-compose -f docker-compose.yml -f docker-compose.monitoring.yml up -d
```

---

## 📊 **Service Architecture**

```
Internet → Nginx (Port 80/443) → Web Dashboard (Port 5000)
                                → Crash Processor (Port 8080)
                                ↓
                           PostgreSQL Database
                           Redis Cache
```

## 🔧 **Management Commands**

```bash
# Start services
docker-compose up -d

# Stop services
docker-compose down

# Update services
docker-compose pull
docker-compose up -d

# View logs
docker-compose logs -f [service-name]

# Scale services
docker-compose up -d --scale crash-processor=3

# Backup database
docker-compose exec postgres pg_dump -U breakpad breakpad_db > backup.sql

# Monitor resource usage
docker stats
```

## 🚨 **Troubleshooting**

### **Common Issues**

1. **Port conflicts**: Change ports in docker-compose.yml
2. **Permission denied**: Check directory permissions for data/ folders
3. **Database connection failed**: Verify POSTGRES_* environment variables
4. **Out of disk space**: Monitor /var/lib/docker and data/ directories

### **Useful Commands**

```bash
# Check container logs
docker-compose logs crash-processor

# Restart specific service
docker-compose restart web-dashboard

# Access container shell
docker-compose exec crash-processor bash

# Monitor resource usage
docker-compose top
```

---

## 💰 **Cost Optimization**

- **Small setup**: 1GB RAM droplet ($5-10/month)
- **Medium setup**: 2GB RAM droplet ($10-20/month)  
- **Large setup**: 4GB RAM droplet ($20-40/month)

Choose based on expected crash report volume and retention needs.

---

## 📞 **Support**

If you encounter issues:
1. Check `docker-compose logs` for error messages
2. Verify all required directories exist with proper permissions
3. Ensure your cloud provider firewall allows HTTP/HTTPS traffic
4. Check available disk space and memory

**Remember**: Use `docker-compose.yml` as your main deployment file - it handles everything automatically! 🚀