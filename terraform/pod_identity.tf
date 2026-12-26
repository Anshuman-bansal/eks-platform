# EKS Pod Identity example. Pods that run as the "web" service account in the
# "demo" namespace get credentials for one IAM role, and that role can only
# read one S3 bucket. The names must match k8s/base.

data "aws_caller_identity" "current" {}

resource "aws_s3_bucket" "site" {
  bucket = "${local.name}-site-${data.aws_caller_identity.current.account_id}"
}

resource "aws_s3_bucket_public_access_block" "site" {
  bucket = aws_s3_bucket.site.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

# A first page so the demo app has something to serve.
resource "aws_s3_object" "index" {
  bucket       = aws_s3_bucket.site.id
  key          = "index.html"
  content      = "<h1>Hello from ${var.environment}</h1>\n"
  content_type = "text/html"
}

# Pod Identity uses its own service principal. Unlike IRSA there is no OIDC
# provider and no cluster-specific condition in the trust policy.
data "aws_iam_policy_document" "web_trust" {
  statement {
    actions = ["sts:AssumeRole", "sts:TagSession"]

    principals {
      type        = "Service"
      identifiers = ["pods.eks.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "web" {
  name               = "${local.name}-web"
  assume_role_policy = data.aws_iam_policy_document.web_trust.json
}

data "aws_iam_policy_document" "web_s3_read" {
  statement {
    actions   = ["s3:ListBucket"]
    resources = [aws_s3_bucket.site.arn]
  }

  statement {
    actions   = ["s3:GetObject"]
    resources = ["${aws_s3_bucket.site.arn}/*"]
  }
}

resource "aws_iam_role_policy" "web_s3_read" {
  name   = "s3-read-site"
  role   = aws_iam_role.web.id
  policy = data.aws_iam_policy_document.web_s3_read.json
}

resource "aws_eks_pod_identity_association" "web" {
  cluster_name    = module.eks.cluster_name
  namespace       = "demo"
  service_account = "web"
  role_arn        = aws_iam_role.web.arn
}
