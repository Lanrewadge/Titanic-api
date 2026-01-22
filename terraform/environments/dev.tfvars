# Development Environment Configuration

environment = "dev"
aws_region  = "us-east-1"

# VPC
vpc_cidr           = "10.0.0.0/16"
availability_zones = ["us-east-1a", "us-east-1b"]

# EKS - minimal for dev
eks_cluster_version     = "1.28"
eks_node_instance_types = ["t3.medium"]
eks_node_desired_size   = 2
eks_node_min_size       = 1
eks_node_max_size       = 3

# RDS - minimal for dev
db_instance_class    = "db.t3.micro"
db_allocated_storage = 20

tags = {
  CostCenter = "development"
}
