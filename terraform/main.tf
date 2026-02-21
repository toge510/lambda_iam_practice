terraform {
  backend "s3" {
    bucket  = "tfstate-toge510-20260221210453"
    key     = "terraform.tfstate"
    region  = "ap-northeast-1"
    encrypt = true
  }
}

terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "6.3.0"
    }
    random = {
      source = "hashicorp/random"
      version = "3.6.2"
    }
  }
  required_version = "1.13.4"
}

provider "aws" {
  region = "ap-northeast-1"

  default_tags {
    tags = {
      Name = "handson"
    }
  }
}

data "aws_caller_identity" "current" {}

data "archive_file" "source_lambda_zip" {
  type        = "zip"
  source_file = "${path.module}/lambda_function.py"
  output_path = "${path.module}/source_lambda.zip"
}

resource "aws_iam_role" "source_lambda_role" {
  name = "source_lambda-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "lambda.amazonaws.com"
        }
      }
    ]
  })
}

resource "aws_iam_policy" "lambda_logging_policy" {
  name        = "AWSLambdaBasicExecutionRole-source_lambda"
  description = "IAM policy for logging from a lambda"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = [
          "logs:CreateLogGroup",
          "logs:CreateLogStream",
          "logs:PutLogEvents"
        ]
        Effect   = "Allow"
        Resource = "arn:aws:logs:ap-northeast-1:${data.aws_caller_identity.current.account_id}:log-group:/aws/lambda/source_lambda:*"
      }
    ]
  })
}

resource "aws_iam_policy" "lambda_s3_policy" {
  name        = "AWSLambdaS3PutObjectPolicy-source_lambda"
  description = "IAM policy for S3 PutObject from a lambda"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action   = "s3:PutObject"
        Effect   = "Allow"
        Resource = "${aws_s3_bucket.lambda_bucket.arn}/*"
      }
    ]
  })
}

resource "aws_iam_role_policy_attachment" "source_lambda_logging_policy_attachment" {
  role       = aws_iam_role.source_lambda_role.name
  policy_arn = aws_iam_policy.lambda_logging_policy.arn
}

resource "aws_iam_role_policy_attachment" "source_lambda_s3_policy_attachment" {
  role       = aws_iam_role.source_lambda_role.name
  policy_arn = aws_iam_policy.lambda_s3_policy.arn
}

resource "aws_lambda_function" "source_lambda" {
  function_name = "source_lambda"
  role          = aws_iam_role.source_lambda_role.arn
  handler       = "lambda_function.lambda_handler"
  runtime       = "python3.12"
  filename      = data.archive_file.source_lambda_zip.output_path
  source_code_hash = data.archive_file.source_lambda_zip.output_base64sha256
  timeout          = 30

  environment {
    variables = {
      S3_BUCKET_NAME = aws_s3_bucket.lambda_bucket.bucket
    }
  }

  depends_on = [
    aws_iam_role_policy_attachment.source_lambda_logging_policy_attachment,
    aws_iam_role_policy_attachment.source_lambda_s3_policy_attachment
  ]
}

resource "random_string" "bucket_suffix" {
  length  = 8
  special = false
  upper   = false
}

resource "aws_s3_bucket" "lambda_bucket" {
  bucket = "lambda-bucket-${random_string.bucket_suffix.result}"
}

resource "aws_s3_bucket_public_access_block" "lambda_bucket_access" {
  bucket = aws_s3_bucket.lambda_bucket.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

output "s3_bucket_name" {
  description = "The name of the S3 bucket."
  value       = aws_s3_bucket.lambda_bucket.bucket
}