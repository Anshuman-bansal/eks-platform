output "cluster_name" {
  description = "Name of the EKS cluster."
  value       = module.eks.cluster_name
}

output "cluster_endpoint" {
  description = "Kubernetes API endpoint."
  value       = module.eks.cluster_endpoint
}

output "kubeconfig_command" {
  description = "Command that adds this cluster to your local kubeconfig."
  value       = "aws eks update-kubeconfig --region eu-central-1 --name ${module.eks.cluster_name}"
}

output "vpc_id" {
  description = "ID of the VPC."
  value       = module.vpc.vpc_id
}

output "site_bucket" {
  description = "Bucket the demo app reads from. Put this name in the k8s overlay."
  value       = aws_s3_bucket.site.bucket
}

output "web_role_arn" {
  description = "IAM role the web service account receives through Pod Identity."
  value       = aws_iam_role.web.arn
}
