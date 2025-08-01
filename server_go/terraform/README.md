# Terraform Deployment for Breakpad Go Server

This directory contains Terraform configurations for deploying the Breakpad Go
Server to multiple cloud platforms.

## Supported Platforms

- **AWS** - EC2 with Application Load Balancer and EBS volumes
- **Google Cloud Platform** - Cloud Run with Cloud Storage
- **Azure** - Container Instances with Azure Storage

## Quick Start

### Prerequisites

1. **Install Terraform** (>= 1.0)
   ```bash
   # macOS
   brew install terraform

   # Linux
   wget https://releases.hashicorp.com/terraform/1.6.0/terraform_1.6.0_linux_amd64.zip
   unzip terraform_1.6.0_linux_amd64.zip
   sudo mv terraform /usr/local/bin/
   ```

2. **Cloud Provider Authentication**

   **AWS:**
   ```bash
   aws configure
   # OR set environment variables
   export AWS_ACCESS_KEY_ID="your-access-key"
   export AWS_SECRET_ACCESS_KEY="your-secret-key"
   export AWS_DEFAULT_REGION="us-west-2"
   ```

   **GCP:**
   ```bash
   gcloud auth application-default login
   # OR set service account key
   export GOOGLE_APPLICATION_CREDENTIALS="path/to/service-account-key.json"
   ```

   **Azure:**
   ```bash
   az login
   # OR set environment variables
   export ARM_CLIENT_ID="your-client-id"
   export ARM_CLIENT_SECRET="your-client-secret"
   export ARM_SUBSCRIPTION_ID="your-subscription-id"
   export ARM_TENANT_ID="your-tenant-id"
   ```

### Deployment Steps

1. **Clone and navigate to terraform directory**
   ```bash
   cd server_go/terraform
   ```

2. **Choose your deployment platform and copy example variables**
   ```bash
   # For AWS
   cp terraform.tfvars.aws.example terraform.tfvars

   # For GCP
   cp terraform.tfvars.gcp.example terraform.tfvars

   # For Azure
   cp terraform.tfvars.azure.example terraform.tfvars
   ```

3. **Edit terraform.tfvars** with your specific configuration
   ```bash
   vim terraform.tfvars
   ```

4. **Initialize Terraform**
   ```bash
   terraform init
   ```

5. **Plan the deployment**
   ```bash
   terraform plan
   ```

6. **Apply the configuration**
   ```bash
   terraform apply
   ```

7. **Get deployment information**
   ```bash
   terraform output
   ```

## Platform-Specific Details

### AWS Deployment

**Architecture:**

- VPC with public subnets across 2 AZs
- EC2 instance running Docker Compose
- Application Load Balancer for high availability
- EBS volumes for persistent storage
- Security groups for network access control
- Optional SSL certificate for HTTPS

**Resources Created:**

- VPC and networking components
- EC2 instance (t3.small by default)
- Application Load Balancer
- EBS volumes (10GB database, 20GB data)
- Security groups
- IAM roles and policies

**Estimated Monthly Cost:** $30-60 USD (varies by region and usage)

### GCP Deployment

**Architecture:**

- Cloud Run for serverless container deployment
- Cloud Storage buckets for data and backups
- Service account with appropriate permissions
- Cloud Scheduler for automated cleanup
- Built-in HTTPS and auto-scaling

**Resources Created:**

- Cloud Run service
- Cloud Storage buckets
- Service account and IAM bindings
- Cloud Scheduler job

**Estimated Monthly Cost:** $10-30 USD (pay-per-use model)

### Azure Deployment

**Architecture:**

- Azure Container Instances for container deployment
- Azure Storage Account with blob containers and file share
- Network Security Group for access control
- Log Analytics and Application Insights for monitoring

**Resources Created:**

- Resource Group
- Container Instance
- Storage Account with containers and file share
- Network Security Group
- Log Analytics Workspace
- Application Insights

**Estimated Monthly Cost:** $20-50 USD (varies by region and usage)

## Configuration Variables

### Common Variables

| Variable            | Description                         | Default                | Required |
| ------------------- | ----------------------------------- | ---------------------- | -------- |
| `deployment_target` | Target platform (aws/gcp/azure)     | aws                    | Yes      |
| `environment`       | Environment name (dev/staging/prod) | dev                    | Yes      |
| `app_port`          | Application port                    | 8080                   | No       |
| `app_image`         | Docker image                        | breakpad-server:latest | No       |
| `app_cpu`           | CPU allocation (millicores)         | 500                    | No       |
| `app_memory`        | Memory allocation (MB)              | 512                    | No       |

### AWS-Specific Variables

| Variable               | Description                   | Default     |
| ---------------------- | ----------------------------- | ----------- |
| `aws_region`           | AWS region                    | us-west-2   |
| `aws_instance_type`    | EC2 instance type             | t3.small    |
| `aws_vpc_cidr`         | VPC CIDR block                | 10.0.0.0/16 |
| `database_volume_size` | Database EBS volume size (GB) | 10          |
| `data_volume_size`     | Data EBS volume size (GB)     | 20          |
| `enable_https`         | Enable HTTPS/SSL              | true        |
| `domain_name`          | Domain for SSL cert           | ""          |

### GCP-Specific Variables

| Variable         | Description    | Required |
| ---------------- | -------------- | -------- |
| `gcp_project_id` | GCP Project ID | Yes      |
| `gcp_region`     | GCP region     | No       |

### Azure-Specific Variables

| Variable                    | Description         | Default     |
| --------------------------- | ------------------- | ----------- |
| `azure_location`            | Azure location      | East US     |
| `azure_resource_group_name` | Resource group name | breakpad-rg |

## Security Considerations

### Network Security

- **AWS**: Security groups restrict access by IP/CIDR
- **GCP**: IAM and service accounts control access
- **Azure**: Network Security Groups control traffic

### Data Security

- **AWS**: EBS volumes are encrypted at rest
- **GCP**: Cloud Storage uses encryption by default
- **Azure**: Storage accounts use encryption by default

### Best Practices

1. **Restrict CIDR blocks**: Don't use `0.0.0.0/0` in production
2. **Enable HTTPS**: Use SSL certificates for production
3. **Regular backups**: Enable automated backup strategies
4. **Monitor resources**: Set up monitoring and alerting
5. **Update images**: Keep Docker images updated

## Monitoring and Maintenance

### Health Checks

All deployments include health check endpoints:

- Health check URL: `http://your-domain:8080/health`
- Readiness probe for container orchestration
- Liveness probe for automatic restarts

### Backup Strategy

- **AWS**: EBS snapshots + application-level backups
- **GCP**: Cloud Storage versioning + scheduled backups
- **Azure**: Storage account replication + container backups

### Scaling

- **AWS**: Manual scaling (change instance type or add instances behind ALB)
- **GCP**: Automatic scaling based on traffic
- **Azure**: Manual scaling (change container resources)

## Troubleshooting

### Common Issues

1. **Authentication Errors**
   ```bash
   # Verify cloud provider credentials
   aws sts get-caller-identity  # AWS
   gcloud auth list            # GCP
   az account show             # Azure
   ```

2. **Docker Image Not Found**
   - Ensure the Docker image is built and pushed to a registry
   - Update the `app_image` variable with the correct image name

3. **Resource Limits**
   - Check cloud provider quotas and limits
   - Verify billing account is active

4. **Network Connectivity**
   - Verify security group/firewall rules
   - Check CIDR block configurations

### Logs and Debugging

```bash
# View Terraform state
terraform show

# Debug Terraform operations
TF_LOG=DEBUG terraform apply

# View specific resource
terraform state show 'module.aws_deployment[0].aws_instance.app'
```

### Cleanup

To destroy all resources:

```bash
terraform destroy
```

## Advanced Configuration

### Custom Domain (AWS)

1. Set `domain_name` variable
2. Set `enable_https = true`
3. Manually validate DNS records for certificate

### Environment-Specific Configurations

Use workspace for multiple environments:

```bash
terraform workspace new production
terraform workspace select production
```

### Backend Configuration

For production, use remote state:

```hcl
terraform {
  backend "s3" {
    bucket = "your-terraform-state-bucket"
    key    = "breakpad-server/terraform.tfstate"
    region = "us-west-2"
  }
}
```

## Support

For issues or questions:

1. Check the troubleshooting section above
2. Review cloud provider documentation
3. Open an issue in the project repository

## License

This Terraform configuration is part of the Breakpad project and follows the
same licensing terms.
