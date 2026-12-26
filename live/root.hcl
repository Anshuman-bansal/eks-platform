# Shared by live/dev and live/prod. Each environment folder only sets the
# inputs that differ. path_relative_to_include() is "dev" or "prod".

locals {
  account_id  = "111122223333"
  aws_region  = "eu-central-1"
  environment = path_relative_to_include()
}

terraform {
  source = "${get_repo_root()}//terraform"
}

# The state bucket and KMS key already exist (I create them in a separate
# account baseline repo). use_lockfile locks with a file in S3, no DynamoDB.
remote_state {
  backend = "s3"

  generate = {
    path      = "backend.tf"
    if_exists = "overwrite_terragrunt"
  }

  config = {
    bucket       = "platform-tfstate-${local.account_id}-${local.aws_region}"
    key          = "eks-platform/${local.environment}/terraform.tfstate"
    region       = local.aws_region
    encrypt      = true
    kms_key_id   = "arn:aws:kms:${local.aws_region}:${local.account_id}:alias/platform/tfstate"
    use_lockfile = true
  }
}

generate "provider" {
  path      = "provider.tf"
  if_exists = "overwrite_terragrunt"
  contents  = <<-EOF
    provider "aws" {
      region              = "${local.aws_region}"
      allowed_account_ids = ["${local.account_id}"]

      default_tags {
        tags = {
          Environment = "${local.environment}"
          ManagedBy   = "terragrunt"
          # Change example-org to your own GitHub owner.
          Repository  = "example-org/eks-platform"
        }
      }
    }
  EOF
}

inputs = {
  environment = local.environment
}
