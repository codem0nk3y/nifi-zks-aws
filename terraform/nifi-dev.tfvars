# NiFi-ZKS-Evolved: 3-node cluster only. Copy to terraform.tfvars and set values.

aws_profile = "default"
aws_region  = "us-east-1"

kms_manager = "some_iam_user"
nifi_secret = "change_me"

aws_default_tags = { Environment = "Development" }

mgmt_cidrs = ["127.0.0.0/32"]
web_port   = 2170
client_cidrs = []
tcp_service_ports    = []
udp_service_ports    = []
tcpudp_service_ports = []

instance_key     = "ssh-rsa AAAA..."
instance_type    = "r5.large"
instance_vol_size = 15

enable_zk1 = 1
enable_zk2 = 1
enable_zk3 = 1

name_prefix = "nifi"

vendor_ami_account_number = "099720109477"
vendor_ami_name_string    = "ubuntu/images/hvm-ssd/ubuntu-focal-20.04-amd64-server-20210415"

log_retention_days   = 30
health_check_enable  = false
health_check_unit    = "minutes"
health_check_count   = "10"

# Latest as of 2025: NiFi 2.7.1 (.zip), ZooKeeper 3.9.4 (.tar.gz)
nifi_version = "2.7.1"
zk_version   = "3.9.4"

zk_url    = "https://archive.apache.org/dist/zookeeper/zookeeper-3.9.4/apache-zookeeper-3.9.4-bin.tar.gz"
nifi_url  = "https://downloads.apache.org/nifi/2.7.1/nifi-2.7.1-bin.zip"
toolkit_url = "https://downloads.apache.org/nifi/2.7.1/nifi-toolkit-2.7.1-bin.zip"

# S3 keys for Lambda uploads (must match NiFi/toolkit version; .zip for NiFi 1.28+ and 2.x)
nifi_download_key   = "nifi/downloads/nifi-2.7.1-bin.zip"
toolkit_download_key = "nifi/downloads/nifi-toolkit-2.7.1-bin.zip"

vpc_cidr     = "10.10.10.0/24"
pubnet1_cidr = "10.10.10.0/28"
pubnet2_cidr = "10.10.10.16/28"
pubnet3_cidr = "10.10.10.32/28"
prinet1_cidr = "10.10.10.64/26"
prinet2_cidr = "10.10.10.128/26"
prinet3_cidr = "10.10.10.192/26"
