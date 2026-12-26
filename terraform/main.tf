locals {
  name = "platform-${var.environment}"
  azs  = ["eu-central-1a", "eu-central-1b", "eu-central-1c"]
}

module "vpc" {
  source  = "terraform-aws-modules/vpc/aws"
  version = "6.7.3"

  name = local.name
  cidr = var.vpc_cidr
  azs  = local.azs

  # Three /20s for nodes and pods (the VPC CNI gives every pod a VPC IP, so
  # private subnets need room) and three small /24s for load balancers.
  private_subnets = [cidrsubnet(var.vpc_cidr, 4, 0), cidrsubnet(var.vpc_cidr, 4, 1), cidrsubnet(var.vpc_cidr, 4, 2)]
  public_subnets  = [cidrsubnet(var.vpc_cidr, 8, 48), cidrsubnet(var.vpc_cidr, 8, 49), cidrsubnet(var.vpc_cidr, 8, 50)]

  # One NAT gateway for the whole VPC instead of one per AZ. Each extra
  # gateway costs roughly 40 USD a month before data charges. The catch: if
  # the AZ holding the NAT gateway goes down, nodes in the other two AZs lose
  # outbound internet too (image pulls, AWS APIs without VPC endpoints).
  enable_nat_gateway = true
  single_nat_gateway = true

  # These tags tell EKS and the AWS Load Balancer Controller which subnets
  # to use for internet-facing and internal load balancers.
  public_subnet_tags = {
    "kubernetes.io/role/elb" = 1
  }
  private_subnet_tags = {
    "kubernetes.io/role/internal-elb" = 1
  }
}

module "eks" {
  source  = "terraform-aws-modules/eks/aws"
  version = "21.29.0"

  name               = local.name
  kubernetes_version = var.kubernetes_version

  vpc_id     = module.vpc.vpc_id
  subnet_ids = module.vpc.private_subnets

  # Public endpoint so I can use kubectl from my laptop, but only from the
  # CIDRs I list. Nodes still talk to the API over the private endpoint.
  endpoint_public_access       = true
  endpoint_public_access_cidrs = var.api_allowed_cidrs

  # Access entries only, no aws-auth ConfigMap. The identity that runs
  # Terraform does not become cluster admin by accident; admins are listed here.
  authentication_mode                      = "API"
  enable_cluster_creator_admin_permissions = false

  access_entries = {
    admin = {
      principal_arn = var.admin_role_arn
      policy_associations = {
        cluster_admin = {
          policy_arn = "arn:aws:eks::aws:cluster-access-policy/AmazonEKSClusterAdminPolicy"
          access_scope = {
            type = "cluster"
          }
        }
      }
    }
  }

  # Pod Identity replaces IRSA here, so the OIDC provider is not needed.
  enable_irsa = false

  # vpc-cni and the Pod Identity agent must be running before nodes join,
  # otherwise pods on the first nodes come up without networking or credentials.
  # metrics-server is not a core addon, but the HPA in k8s/ needs it.
  addons = {
    vpc-cni = {
      before_compute = true
    }
    eks-pod-identity-agent = {
      before_compute = true
    }
    coredns        = {}
    kube-proxy     = {}
    metrics-server = {}
  }

  eks_managed_node_groups = {
    default = {
      ami_type       = "AL2023_x86_64_STANDARD"
      instance_types = [var.node_instance_type]
      min_size       = var.node_min_size
      max_size       = var.node_max_size
      desired_size   = var.node_min_size
    }
  }

  cloudwatch_log_group_retention_in_days = 30
}
