include "root" {
  path = find_in_parent_folders("root.hcl")
}

inputs = {
  vpc_cidr           = "10.20.0.0/16"
  kubernetes_version = "1.36"

  # Small and cheap. Two nodes so a node drain does not take the app down.
  node_instance_type = "t3.medium"
  node_min_size      = 2
  node_max_size      = 3

  admin_role_arn = "arn:aws:iam::111122223333:role/platform-admin"

  # Change this to your own public IP range before applying.
  api_allowed_cidrs = ["203.0.113.0/24"]
}
