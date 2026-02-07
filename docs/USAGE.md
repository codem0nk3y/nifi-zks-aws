# Usage (NiFi-ZKS-Evolved)

## Prerequisites

1. Deploy the base stack (e.g. **zks-on-ec2**) so you have:
   - S3 bucket and KMS key for S3
   - Load balancer (NLB/ALB) and target groups
   - 3 EC2 instances (zk1, zk2, zk3) with IAM instance profile, SSM agent, and tag `Name` = `zk1.<name_prefix><name_suffix>.internal` (and zk2, zk3)
   - SSM Parameter Store parameter with the NiFi secret (SecureString)
   - Lambda for CA/admin certificates (writes to S3)
   - Route53 private zone and optional downloads (NiFi/ZK tarballs in S3)

2. Ensure the instance IAM role has **SSM GetParameter** on the NiFi secret parameter (and KMS Decrypt for that key). The zks-on-ec2 KMS policy for SSM typically allows the instance role to decrypt via `ssm.region.amazonaws.com`.

## Deploying this module

1. From **nifi-zks-evolved/terraform**:
   - Copy `terraform.tfvars.example` to `terraform.tfvars`.
   - Set variables to match your base stack (bucket id, KMS ARN, LB DNS, name_prefix, name_suffix, nifi_version, zk_version, `ssm_parameter_name_nifi_secret`).

2. Run:
   ```bash
   terraform init
   terraform plan
   terraform apply
   ```
   This uploads playbook bundles to S3 and creates the SSM document and all associations.

## When playbooks run

- **Master**: The master association targets all 3 nodes. State Manager runs the association when the targets register (e.g. on first boot). So when you launch the 3 EC2s, the master playbook runs on each and installs certs → ZK → NiFi.

- **Certificates**: Triggered manually or by a scheduler via:
  ```bash
  aws ssm start-associations-once --association-ids <certificates_association_id>
  ```

- **Node (EC2) maintenance**: Run **one node at a time**. Example for zk1:
  ```bash
  aws ssm start-associations-once --association-ids <node_maintenance_association_id_for_zk1>
  ```
  Wait for completion (and optional reboot) before running on the next node.

- **NiFi maintenance**: Run rolling (one node at a time recommended):
  ```bash
  aws ssm start-associations-once --association-ids <nifi_maintenance_association_id_for_zk1>
  ```
  Then zk2, then zk3.

- **ZooKeeper maintenance**: **Must** run one node at a time. After each run, verify ZK quorum (e.g. `echo stat | nc <lb_dns> 2173` or check that 2+ nodes are leader/follower) before starting the next:
  ```bash
  aws ssm start-associations-once --association-ids <zookeeper_maintenance_association_id_for_zk1>
  # wait for success and ZK healthy, then zk2, then zk3
  ```

## Outputs

After apply, use the Terraform outputs to get association IDs for `start-associations-once`:

- `master_association_id`
- `certificates_association_id`
- `node_maintenance_association_ids`
- `nifi_maintenance_association_ids`
- `zookeeper_maintenance_association_ids`

## ZK quorum reminder

With 3 ZK nodes, at most **one** may be down at a time. Never run ZooKeeper maintenance (or node maintenance that reboots) on two nodes in parallel.
