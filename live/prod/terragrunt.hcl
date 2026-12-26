include "root" {
  path = find_in_parent_folders("root.hcl")
}

inputs = {
  # A different range from dev, so the two VPCs could be peered later.
  vpc_cidr           = "10.30.0.0/16"
  kubernetes_version = "1.36"

  # One node per AZ as a floor. m6i.large gives more pod slots per node than
  # the t3.medium in dev (29 vs 17) and steady CPU without burst credits.
  node_instance_type = "m6i.large"
  node_min_size      = 3
  node_max_size      = 6

  admin_role_arn = "arn:aws:iam::111122223333:role/platform-admin"

  # Change this to your office or VPN range before applying.
  api_allowed_cidrs = ["203.0.113.0/24"]
}
