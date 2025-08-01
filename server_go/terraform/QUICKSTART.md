# Quick Start Guide - Terraform Deployment

This guide will help you deploy the Breakpad Go Server in under 10 minutes.

## 1. Prerequisites ✅

Choose your cloud provider and set up authentication:

### AWS

```bash
# Install AWS CLI and configure
aws configure
```

### Google Cloud Platform

```bash
# Install gcloud and authenticate
gcloud auth application-default login
```

### Azure

```bash
# Install Azure CLI and authenticate
az login
```

## 2. Deploy with One Command 🚀

```bash
# Navigate to terraform directory
cd server_go/terraform

# Deploy to AWS (default)
./deploy-terraform.sh aws dev

# Deploy to GCP
./deploy-terraform.sh gcp dev

# Deploy to Azure
./deploy-terraform.sh azure dev
```

## 3. Access Your Application 🌐

After deployment completes, you'll see output like:

```
✅ Deployment completed!

📊 Deployment Information:
application_url = "https://your-app-url.com"
dashboard_url = "https://your-app-url.com"
upload_endpoint = "https://your-app-url.com/api/upload"

🌐 Application URL: https://your-app-url.com
📊 Dashboard URL: https://your-app-url.com
📤 Upload Endpoint: https://your-app-url.com/api/upload
```

## 4. Test the Deployment ✨

```bash
# Health check
curl https://your-app-url.com/health

# Access web dashboard
open https://your-app-url.com
```

## 5. Configuration Options ⚙️

The deployment script will create a `terraform.tfvars` file from examples. Edit
this file to customize:

```bash
# Edit configuration
vim terraform.tfvars
```

Key settings to review:

- `allowed_cidr_blocks` - Restrict access (default allows all)
- `enable_https` - Enable SSL (AWS only, others have built-in HTTPS)
- `app_config` - Application-specific settings

## 6. Clean Up 🗑️

To remove all resources:

```bash
./deploy-terraform.sh aws dev destroy
```

## Troubleshooting 🔧

### Common Issues:

1. **Authentication Error**: Verify cloud provider credentials
2. **Resource Limits**: Check quotas in cloud console
3. **Image Not Found**: Ensure Docker image is built and accessible

### Get Help:

```bash
# View current deployment status
./deploy-terraform.sh aws dev output

# Plan changes before applying
./deploy-terraform.sh aws dev plan
```

## What Gets Deployed 📦

### AWS

- EC2 instance with auto-configuration
- Application Load Balancer
- EBS volumes for data persistence
- VPC with security groups

### Google Cloud Platform

- Cloud Run service (serverless)
- Cloud Storage buckets
- Automatic HTTPS and scaling

### Azure

- Container Instance
- Storage Account with file shares
- Network Security Groups

## Estimated Costs 💰

- **AWS**: $30-60/month
- **GCP**: $10-30/month (pay-per-use)
- **Azure**: $20-50/month

All estimates are for development workloads. Production costs may vary.

---

**Need more details?** See the full [README.md](README.md) for comprehensive
documentation.
