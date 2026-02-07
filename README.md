# NiFi ZooKeeper Evolved (3-Node Cluster)

Self-contained playbooks and Terraform for a fixed **3-node** NiFi + ZooKeeper cluster, following the [Playbook Strategy](../zks-on-ec2/docs/PLAYBOOK_STRATEGY.md). Each node runs both ZooKeeper and NiFi; updates are applied in a **rolling** manner so that **at most one ZooKeeper node is down** at any time (quorum requirement).

## Contents

- **`playbooks/`** – Ansible playbooks and roles for:
  - **Master (installation):** Certs → ZooKeeper → NiFi (runs on instance creation).
  - **Certificates:** Generate/renew CA, admin, and node certs (used by master and on schedule).
  - **Node (EC2) maintenance:** OS patching, one node at a time.
  - **NiFi maintenance:** NiFi upgrade or patching, rolling.
  - **ZooKeeper maintenance:** ZK upgrade or patching, **one node at a time only** (quorum-safe).
- **`terraform/`** – Terraform to wire SSM document, S3 playbook bundles, and SSM associations. Designed to be used with an existing deployment (bucket, KMS, LB, instance IAM from e.g. `zks-on-ec2`).

## Requirements

- Existing infrastructure from `zks-on-ec2` (or equivalent): S3 bucket, KMS keys, load balancer, 3 EC2 instances (zk1, zk2, zk3) with IAM instance profile, SSM Parameter Store secret for NiFi, Route53 private zone, Lambda for CA/admin certs.
- Instance IAM role must have: S3 Get/Put (playbook prefix and nifi/*), SSM GetParameter (for NiFi secret), KMS Decrypt (S3 and SSM).
- Ansible collections on instances: `community.crypto`, `community.general` (installed by the SSM run-command document).

## Security

- **Secrets:** NiFi secret is read from SSM Parameter Store (SecureString) via `aws_ssm` lookup; never stored in playbooks or in S3. All tasks that use the secret use `no_log: true`.
- **Least privilege:** Playbooks only request the minimum required; Terraform grants access only to the playbook S3 prefix and existing resources.
- **Encryption:** S3 playbook objects use KMS (key provided by caller). No secrets in Terraform state for the NiFi secret (parameter name only).
- **File modes:** Secret file and key material use restrictive modes (e.g. 0400 for nifi_secret, 0640 for configs).

## Usage

1. **Deploy base infrastructure** (e.g. `zks-on-ec2`) so you have: bucket, KMS keys, LB, 3 nodes, SSM parameter for the secret, Lambda certs.
2. **Configure Terraform** in `terraform/`: copy `terraform.tfvars.example` to `terraform.tfvars` and set variables (bucket id, LB DNS, name_prefix, name_suffix, versions, etc.). Ensure `ssm_parameter_name_nifi_secret` matches the SSM parameter created by the base stack.
3. **Apply Terraform:** `terraform init && terraform plan && terraform apply`. This uploads playbook bundles to S3 and creates the SSM document and associations.
4. **Master install** runs automatically when new instances register as targets of the master association (e.g. on first boot).
5. **Maintenance** (node, NiFi, ZooKeeper) is triggered **on-demand** via scheduler/EventBridge calling `aws ssm start-associations-once --association-ids <id>`. For ZooKeeper maintenance, run **one association at a time** (zk1, then zk2, then zk3) and verify ZK quorum between runs.

See `docs/SECURITY.md` and `docs/USAGE.md` for details.
