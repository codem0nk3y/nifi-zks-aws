# Secret (NiFi admin password etc.)
resource "aws_ssm_parameter" "tf-nifi-secret" {
  name   = "${var.name_prefix}-nifi-secret-${random_string.tf-nifi-random.result}"
  type   = "SecureString"
  key_id = aws_kms_key.tf-nifi-kmscmk-ssm.key_id
  value  = var.nifi_secret
}

# Evolved: single SSM document runs Ansible playbooks from S3 (installs Ansible + collections)
resource "aws_ssm_document" "tf-nifi-ssm-playbook-doc" {
  name          = "${var.name_prefix}-ssm-playbook-doc-${random_string.tf-nifi-random.result}"
  document_type = "Command"
  content       = <<DOC
  {
    "schemaVersion": "2.2",
    "description": "Evolved Ansible Playbooks via SSM - installs Ansible and runs playbooks from S3",
    "parameters": {
    "SourceType": {
      "description": "(Optional) Specify the source type.",
      "type": "String",
      "allowedValues": ["GitHub", "S3"]
    },
    "SourceInfo": {
      "description": "S3 path (prefix URL). Instance profile must have read access to the bucket.",
      "type": "StringMap",
      "displayType": "textarea",
      "default": {}
    },
    "PlaybookFile": {
      "type": "String",
      "description": "Playbook file to run (e.g. master.yml, certificates.yml).",
      "default": "master.yml",
      "allowedPattern": "[(a-z_A-Z0-9\\-)/]+(.yml|.yaml)$"
    },
    "ExtraVariables": {
      "type": "String",
      "description": "Extra variables for Ansible (key=value space-separated).",
      "default": "SSM=True",
      "displayType": "textarea",
      "allowedPattern": "^$|^\\w+\\=[^\\s|:();&]+(\\s\\w+\\=[^\\s|:();&]+)*$"
    },
    "Verbose": {
      "type": "String",
      "description": "Ansible verbosity: -v to -vvvv",
      "allowedValues": ["-v", "-vv", "-vvv", "-vvvv"],
      "default": "-v"
    }
    },
    "mainSteps": [
    {
      "action": "aws:downloadContent",
      "name": "downloadContent",
      "inputs": {
      "SourceType": "{{ SourceType }}",
      "SourceInfo": "{{ SourceInfo }}"
      }
    },
    {
      "action": "aws:runShellScript",
      "name": "runShellScript",
      "inputs": {
      "runCommand": [
        "#!/bin/bash",
        "set -e",
        "command -v ansible-playbook >/dev/null 2>&1 || { sudo apt-get update -qq && sudo DEBIAN_FRONTEND=noninteractive apt-get -y install python3-pip unzip && sudo pip3 install ansible && sudo ansible-galaxy collection install community.crypto community.general community.aws amazon.aws --force; }",
        "command -v ansible-playbook >/dev/null 2>&1 || { sudo yum install -y python3-pip unzip 2>/dev/null && sudo pip3 install ansible && sudo ansible-galaxy collection install community.crypto community.general community.aws amazon.aws --force; }",
        "for zip in $(find . -maxdepth 2 -iname '*.zip' 2>/dev/null); do unzip -o -q \"$zip\"; done",
        "PlaybookFile=\"{{PlaybookFile}}\"",
        "if [ ! -f \"$${PlaybookFile}\" ]; then echo \"Playbook file not found: $${PlaybookFile}\" >&2; exit 2; fi",
        "export AWS_DEFAULT_REGION=${var.aws_region} AWS_REGION=${var.aws_region}",
        "ansible-playbook -i \"localhost,\" -c local -e \"{{ExtraVariables}}\" \"{{Verbose}}\" \"$${PlaybookFile}\""
      ]
      }
    }
    ]
  }
DOC
}

locals {
  s3_evolved_prefix = "https://s3.${var.aws_region}.amazonaws.com/${aws_s3_bucket.tf-nifi-bucket.id}/nifi/evolved"
  zk_target_names   = ["zk1.${var.name_prefix}${random_string.tf-nifi-random.result}.internal", "zk2.${var.name_prefix}${random_string.tf-nifi-random.result}.internal", "zk3.${var.name_prefix}${random_string.tf-nifi-random.result}.internal"]
  master_extra_vars = "SSM=True name_prefix=${var.name_prefix} name_suffix=${random_string.tf-nifi-random.result} aws_region=${var.aws_region} s3_bucket=${aws_s3_bucket.tf-nifi-bucket.id} kms_key_id=${aws_kms_key.tf-nifi-kmscmk-s3.key_id} lb_dns=${aws_lb.tf-nifi-node-nlb.dns_name} web_port=${var.web_port} zk_version=${var.zk_version} nifi_version=${var.nifi_version} nifi_download_key=${var.nifi_download_key} toolkit_download_key=${var.toolkit_download_key} enable_zk1=${var.enable_zk1} enable_zk2=${var.enable_zk2} enable_zk3=${var.enable_zk3}"
  cert_extra_vars   = "SSM=True name_prefix=${var.name_prefix} name_suffix=${random_string.tf-nifi-random.result} aws_region=${var.aws_region} s3_bucket=${aws_s3_bucket.tf-nifi-bucket.id} kms_key_id=${aws_kms_key.tf-nifi-kmscmk-s3.key_id} lb_dns=${aws_lb.tf-nifi-node-nlb.dns_name} web_port=${var.web_port}"
}

# Master (all 3 nodes): common -> certificates -> zookeeper -> nifi
resource "aws_ssm_association" "tf-nifi-evolved-master" {
  association_name = "${var.name_prefix}-evolved-master-${random_string.tf-nifi-random.result}"
  name             = aws_ssm_document.tf-nifi-ssm-playbook-doc.name
  targets {
    key    = "tag:Name"
    values = local.zk_target_names
  }
  output_location {
    s3_bucket_name = aws_s3_bucket.tf-nifi-bucket.id
    s3_key_prefix  = "ssm"
  }
  parameters = {
    ExtraVariables = local.master_extra_vars
    PlaybookFile   = "master.yml"
    SourceInfo     = "{\"path\":\"${local.s3_evolved_prefix}/master/\"}"
    SourceType     = "S3"
    Verbose        = "-v"
  }
  depends_on = [
    aws_iam_role_policy_attachment.tf-nifi-iam-attach-ssm,
    aws_iam_role_policy_attachment.tf-nifi-iam-attach-s3,
    aws_s3_object.tf-nifi-evolved-master-files,
    aws_s3_object.tf-nifi-evolved-master-roles
  ]
}

# Certificates (all 3 nodes)
resource "aws_ssm_association" "tf-nifi-evolved-certificates" {
  association_name = "${var.name_prefix}-evolved-certificates-${random_string.tf-nifi-random.result}"
  name             = aws_ssm_document.tf-nifi-ssm-playbook-doc.name
  targets {
    key    = "tag:Name"
    values = local.zk_target_names
  }
  output_location {
    s3_bucket_name = aws_s3_bucket.tf-nifi-bucket.id
    s3_key_prefix  = "ssm"
  }
  parameters = {
    ExtraVariables = local.cert_extra_vars
    PlaybookFile   = "certificates.yml"
    SourceInfo     = "{\"path\":\"${local.s3_evolved_prefix}/certificates/\"}"
    SourceType     = "S3"
    Verbose        = "-v"
  }
  depends_on = [
    aws_iam_role_policy_attachment.tf-nifi-iam-attach-ssm,
    aws_iam_role_policy_attachment.tf-nifi-iam-attach-s3,
    aws_s3_object.tf-nifi-evolved-certificates-files,
    aws_s3_object.tf-nifi-evolved-certificates-common,
    aws_s3_object.tf-nifi-evolved-certificates-certs-role
  ]
}

# Node maintenance: one association per node (rolling)
resource "aws_ssm_association" "tf-nifi-evolved-node-maintenance" {
  for_each         = toset(["zk1", "zk2", "zk3"])
  association_name = "${var.name_prefix}-evolved-node-maint-${each.key}-${random_string.tf-nifi-random.result}"
  name             = aws_ssm_document.tf-nifi-ssm-playbook-doc.name
  targets {
    key    = "tag:Name"
    values = ["${each.key}.${var.name_prefix}${random_string.tf-nifi-random.result}.internal"]
  }
  output_location {
    s3_bucket_name = aws_s3_bucket.tf-nifi-bucket.id
    s3_key_prefix  = "ssm"
  }
  parameters = {
    ExtraVariables = local.cert_extra_vars
    PlaybookFile   = "node_maintenance.yml"
    SourceInfo     = "{\"path\":\"${local.s3_evolved_prefix}/node_maintenance/\"}"
    SourceType     = "S3"
    Verbose        = "-v"
  }
  depends_on = [
    aws_iam_role_policy_attachment.tf-nifi-iam-attach-ssm,
    aws_iam_role_policy_attachment.tf-nifi-iam-attach-s3,
    aws_s3_object.tf-nifi-evolved-node-maintenance-files
  ]
}

# NiFi maintenance: one per node (rolling)
resource "aws_ssm_association" "tf-nifi-evolved-nifi-maintenance" {
  for_each         = toset(["zk1", "zk2", "zk3"])
  association_name = "${var.name_prefix}-evolved-nifi-maint-${each.key}-${random_string.tf-nifi-random.result}"
  name             = aws_ssm_document.tf-nifi-ssm-playbook-doc.name
  targets {
    key    = "tag:Name"
    values = ["${each.key}.${var.name_prefix}${random_string.tf-nifi-random.result}.internal"]
  }
  output_location {
    s3_bucket_name = aws_s3_bucket.tf-nifi-bucket.id
    s3_key_prefix  = "ssm"
  }
  parameters = {
    ExtraVariables = local.cert_extra_vars
    PlaybookFile   = "nifi_maintenance.yml"
    SourceInfo     = "{\"path\":\"${local.s3_evolved_prefix}/nifi_maintenance/\"}"
    SourceType     = "S3"
    Verbose        = "-v"
  }
  depends_on = [
    aws_iam_role_policy_attachment.tf-nifi-iam-attach-ssm,
    aws_iam_role_policy_attachment.tf-nifi-iam-attach-s3,
    aws_s3_object.tf-nifi-evolved-nifi-maintenance-files
  ]
}

# ZooKeeper maintenance: one per node (rolling; at most one ZK down)
resource "aws_ssm_association" "tf-nifi-evolved-zookeeper-maintenance" {
  for_each         = toset(["zk1", "zk2", "zk3"])
  association_name = "${var.name_prefix}-evolved-zk-maint-${each.key}-${random_string.tf-nifi-random.result}"
  name             = aws_ssm_document.tf-nifi-ssm-playbook-doc.name
  targets {
    key    = "tag:Name"
    values = ["${each.key}.${var.name_prefix}${random_string.tf-nifi-random.result}.internal"]
  }
  output_location {
    s3_bucket_name = aws_s3_bucket.tf-nifi-bucket.id
    s3_key_prefix  = "ssm"
  }
  parameters = {
    ExtraVariables = local.cert_extra_vars
    PlaybookFile   = "zookeeper_maintenance.yml"
    SourceInfo     = "{\"path\":\"${local.s3_evolved_prefix}/zookeeper_maintenance/\"}"
    SourceType     = "S3"
    Verbose        = "-v"
  }
  depends_on = [
    aws_iam_role_policy_attachment.tf-nifi-iam-attach-ssm,
    aws_iam_role_policy_attachment.tf-nifi-iam-attach-s3,
    aws_s3_object.tf-nifi-evolved-zookeeper-maintenance-files
  ]
}
