# AWS Nginx Reverse Proxy with Auto Scaling (Terraform)

## Architecture

```mermaid
flowchart TD
    U[Internet] --> P[Public ALB :80]
    P --> N[Nginx reverse proxy ASG - public subnets]
    N --> I[Internal ALB :80]
    I --> A[Application ASG - private subnets]
```

- VPC with 2 public and 2 private subnets across 2 Availability Zones
- Internet Gateway for public traffic, one NAT Gateway for private outbound traffic
- Security groups that accept traffic only from the previous tier
- Target tracking scaling on average CPU (50%)
- Separate `dev` and `prod` environments using Terraform workspaces

## Requirements

- Terraform
- AWS CLI with configured credentials

## Usage

```bash
terraform init
terraform workspace new dev      # or: terraform workspace select dev
terraform plan -var-file="dev.tfvars"
terraform apply -var-file="dev.tfvars"
terraform output website_url
```

For production, use the `prod` workspace and its variable values.

## Cleanup

The NAT Gateway, load balancers and EC2 instances incur charges.

```bash
terraform destroy -var-file="dev.tfvars"
```

## Limitations

- HTTP only (no HTTPS listener or certificate)
- Single NAT Gateway
- Local state
