# Staging Environment Configuration

environment = "staging"
aws_region  = "us-east-1"

# VPC
vpc_cidr           = "10.1.0.0/16"
availability_zones = ["us-east-1a", "us-east-1b", "us-east-1c"]

# EKS
eks_cluster_version     = "1.28"
eks_node_instance_types = ["t3.medium"]
eks_node_desired_size   = 2
eks_node_min_size       = 2
eks_node_max_size       = 5

# RDS
db_instance_class    = "db.t3.small"
db_allocated_storage = 50

tags = {
  CostCenter = "staging"
}
