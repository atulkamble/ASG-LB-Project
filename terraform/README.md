# AWS Application Load Balancer + EC2 Auto Scaling Group using Terraform

A beginner-friendly, self-contained Terraform project. It creates a small Apache website behind an internet-facing **Application Load Balancer (ALB)**. An **EC2 Auto Scaling Group (ASG)** runs two instances by default, distributes them across two Availability Zones and scales based on average CPU utilization.

## Architecture

```text
Internet
   |
   v
Application Load Balancer (HTTP :80)
   |
   v
Target Group (HTTP :80 / health check: /)
   |
   v
Auto Scaling Group (min 2, desired 2, max 4)
   |                              |
   v                              v
EC2 Apache / AZ 1          EC2 Apache / AZ 2
   \______________________________/
            Public subnets
                  |
                VPC + IGW
```

The lab creates its own VPC (`10.20.0.0/16`), two public subnets, an internet gateway, routing and separate security groups. The ALB accepts public HTTP requests; web instances accept inbound HTTP **only from the ALB security group**. No inbound SSH rule is created.

**Lab-only design:** EC2 instances are in public subnets so they can install Apache without a NAT gateway. For production, put instances in private subnets, use HTTPS/ACM, a managed state backend, tighter egress and appropriate monitoring. Resources incur AWS charges.

## Files

- `versions.tf`: Terraform and AWS provider configuration
- `variables.tf`: region, instance type, capacity and CPU target
- `main.tf`: VPC, security groups, ALB, launch template, ASG and scaling policy
- `user_data.sh`: bootstraps Apache and a basic HTML app
- `outputs.tf`: ALB URL, ASG name and target group ARN
- `terraform.tfvars.example`: optional example inputs
- `.gitignore`: excludes local state, provider caches and secrets

## Prerequisites

- Terraform >= 1.5
- AWS CLI configured with credentials authorized to create VPC, EC2, ELB, Auto Scaling, CloudWatch scaling resources and read the Amazon Linux 2023 SSM AMI parameter
- AWS region with at least two available AZs (default: `us-east-1`)

## Deploy

```bash
git clone https://github.com/atulkamble/ASG-LB-Project.git
cd ASG-LB-Project/terraform

aws sts get-caller-identity
cp terraform.tfvars.example terraform.tfvars
terraform init
terraform fmt -check
terraform validate
terraform plan
terraform apply
```

Review the plan and type `yes` to create the resources. Get the site URL:

```bash
terraform output website_url
curl "$(terraform output -raw website_url)"
```

The web page displays the EC2 instance ID. Reload to observe load distribution; routing may keep hitting the same node for a short period. Allow a few minutes after apply for user data and target-group health checks.

## Verify and explore scaling

```bash
aws autoscaling describe-auto-scaling-groups \
  --auto-scaling-group-names "$(terraform output -raw autoscaling_group_name)" \
  --query 'AutoScalingGroups[0].{Desired:DesiredCapacity,Min:MinSize,Max:MaxSize,Instances:Instances[*].LifecycleState}'

aws elbv2 describe-target-health \
  --target-group-arn "$(terraform output -raw target_group_arn)" \
  --query 'TargetHealthDescriptions[*].{Instance:Target.Id,Health:TargetHealth.State}'
```

By default the ASG starts with **2** instances (minimum **2**, maximum **4**). The target-tracking scaling policy aims at **50% average CPU**, so actual scaling depends on workload and CloudWatch metrics. To change capacity, edit `terraform.tfvars`, then run `terraform plan` and `terraform apply`.

## Cleanup

```bash
terraform destroy
```

Review the destruction plan, then confirm. This removes billable lab resources. Terraform state must be preserved until cleanup is complete; do not commit `terraform.tfstate` or secret values to Git.

## Notes

- This is an HTTP-only training example, **not a production deployment**.
- The EC2 AMI is resolved from the AWS public Amazon Linux 2023 SSM parameter in the selected region.
- `t3.micro` and ALB are not guaranteed free: check the AWS pricing applicable to your account.
- Ensure `project_name` is short enough for AWS ALB and target group name limits (32 characters).
