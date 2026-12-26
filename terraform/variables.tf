variable "environment" {
  description = "Short environment name (dev or prod), used in resource names and the demo page."
  type        = string

  validation {
    condition     = contains(["dev", "prod"], var.environment)
    error_message = "environment must be dev or prod."
  }
}

variable "vpc_cidr" {
  description = "CIDR block for the VPC. Use a /16 so the subnet maths in main.tf works."
  type        = string
}

variable "kubernetes_version" {
  description = "EKS Kubernetes version, for example 1.36. Upgrade one minor version at a time."
  type        = string
}

variable "node_instance_type" {
  description = "EC2 instance type for the managed node group."
  type        = string
}

variable "node_min_size" {
  description = "Minimum number of nodes. The group also starts at this size."
  type        = number
}

variable "node_max_size" {
  description = "Maximum number of nodes."
  type        = number
}

variable "admin_role_arn" {
  description = "IAM role that gets cluster admin through an EKS access entry."
  type        = string
}

variable "api_allowed_cidrs" {
  description = "CIDR ranges allowed to reach the public Kubernetes API endpoint."
  type        = list(string)
}
