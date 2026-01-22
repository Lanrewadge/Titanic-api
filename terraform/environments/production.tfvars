# Production Environment Configuration

environment = "production"
aws_region  = "us-east-1"

# VPC
vpc_cidr           = "10.2.0.0/16"
availability_zones = ["us-east-1a", "us-east-1b", "us-east-1c"]

# EKS - production-grade
eks_cluster_version     = "1.28"
eks_node_instance_types = ["t3.large", "t3.xlarge"]
eks_node_desired_size   = 3
eks_node_min_size       = 3
eks_node_max_size       = 10

# RDS - production-grade with Multi-AZ
db_instance_class    = "db.t3.medium"
db_allocated_storage = 100

tags = {
  CostCenter  = "production"
  Compliance  = "required"
  BackupPolicy = "daily"
}
