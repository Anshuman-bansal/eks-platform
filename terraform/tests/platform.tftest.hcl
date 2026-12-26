# Plan-only tests with a mocked AWS provider. No credentials, nothing created.

mock_provider "aws" {
  mock_data "aws_caller_identity" {
    defaults = {
      account_id = "111122223333"
      arn        = "arn:aws:iam::111122223333:role/platform-admin"
    }
  }

  mock_data "aws_partition" {
    defaults = {
      partition  = "aws"
      dns_suffix = "amazonaws.com"
    }
  }

  # The real data source returns JSON. The mock would return a random string.
  mock_data "aws_iam_policy_document" {
    defaults = {
      json = "{}"
    }
  }
}

variables {
  environment        = "dev"
  vpc_cidr           = "10.20.0.0/16"
  kubernetes_version = "1.36"
  node_instance_type = "t3.medium"
  node_min_size      = 2
  node_max_size      = 3
  admin_role_arn     = "arn:aws:iam::111122223333:role/platform-admin"
  api_allowed_cidrs  = ["203.0.113.0/24"]
}

run "pod_identity_matches_k8s_manifests" {
  command = plan

  assert {
    condition     = aws_eks_pod_identity_association.web.namespace == "demo" && aws_eks_pod_identity_association.web.service_account == "web"
    error_message = "The Pod Identity association must match the namespace and service account in k8s/base."
  }

  assert {
    condition     = aws_s3_bucket.site.bucket == "platform-dev-site-111122223333"
    error_message = "Bucket name must match SITE_BUCKET in k8s/overlays/dev."
  }

  assert {
    condition     = aws_s3_bucket_public_access_block.site.block_public_policy && aws_s3_bucket_public_access_block.site.restrict_public_buckets
    error_message = "The site bucket must not be public."
  }
}

run "rejects_unknown_environment" {
  command = plan

  variables {
    environment = "staging"
  }

  expect_failures = [var.environment]
}
