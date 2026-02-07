# NiFi-ZKS-Evolved: full stack (3-node cluster only; no separate nodes ASG)
variable "aws_region" {
  type = string
}

variable "aws_profile" {
  type = string
}

variable "vpc_cidr" {
  type = string
}

variable "pubnet1_cidr" { type = string }
variable "prinet1_cidr" { type = string }
variable "pubnet2_cidr" { type = string }
variable "prinet2_cidr" { type = string }
variable "pubnet3_cidr" { type = string }
variable "prinet3_cidr" { type = string }

variable "mgmt_cidrs" {
  type        = list(any)
  description = "Management CIDRs allowed to reach web_port"
}

variable "client_cidrs" {
  type        = list(any)
  description = "Client CIDRs allowed to reach service_port(s)"
}

variable "instance_type" {
  type        = string
  description = "EC2 instance type"
}

variable "instance_key" {
  type        = string
  description = "Public key for SSH access"
}

variable "instance_vol_size" {
  type        = number
  description = "Root volume size (GiB)"
}

variable "kms_manager" {
  type        = string
  description = "IAM user for KMS key management"
}

variable "nifi_version" { type = string }
variable "zk_version"   { type = string }

variable "enable_zk1" { type = number }
variable "enable_zk2" { type = number }
variable "enable_zk3" { type = number }

variable "name_prefix" {
  type        = string
  description = "Name prefix for resources"
}

variable "vendor_ami_account_number" { type = string }
variable "vendor_ami_name_string"    { type = string }

variable "aws_default_tags" {
  type    = map(string)
  default = {}
}

variable "zk_url"    { type = string }
variable "nifi_url"  { type = string }
variable "toolkit_url" { type = string }
# S3 object keys for Lambda uploads (defaults for .tar.gz; use .zip keys for NiFi 1.28+ / 2.x)
variable "nifi_download_key"   { type = string; default = "nifi/downloads/nifi.tar.gz" }
variable "toolkit_download_key" { type = string; default = "nifi/downloads/nifi-toolkit.tar.gz" }

variable "tcp_service_ports"   { type = list(any); default = [] }
variable "udp_service_ports"   { type = list(any); default = [] }
variable "tcpudp_service_ports" { type = list(any); default = [] }

variable "web_port" {
  type    = number
  default = 8443
}

variable "log_retention_days" { type = number; default = 30 }
variable "health_check_enable" { type = bool; default = true }
variable "health_check_unit"  { type = string; default = "minutes" }
variable "health_check_count" { type = string; default = "5" }

variable "nifi_secret" {
  type      = string
  sensitive = true
}

provider "aws" {
  region  = var.aws_region
  profile = var.aws_profile
  default_tags {
    tags = var.aws_default_tags
  }
}

data "aws_availability_zones" "tf-nifi-azs" {
  state = "available"
}

data "aws_caller_identity" "tf-nifi-aws-account" {}
data "aws_partition" "tf-nifi-aws-partition" {}

data "aws_iam_user" "tf-nifi-kmsmanager" {
  user_name = var.kms_manager
}

resource "random_string" "tf-nifi-random" {
  length  = 5
  upper   = false
  special = false
}
