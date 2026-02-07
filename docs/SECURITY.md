# Security (NiFi-ZKS-Evolved)

## Secrets

- **NiFi secret** is stored only in **AWS SSM Parameter Store** (SecureString) and is never committed to the repo or stored in S3 playbook content. Playbooks retrieve it at runtime via the `aws_ssm` lookup.
- Any task that uses the secret uses **`no_log: true`** so it does not appear in logs or SSM output.
- The Terraform variable **`ssm_parameter_name_nifi_secret`** holds only the parameter **name**; the secret value is not in Terraform state if the parameter is created elsewhere (e.g. by zks-on-ec2).

## IAM and least privilege

- EC2 instances need an IAM instance profile that allows:
  - **S3**: GetObject (and optionally PutObject for SSM output) on the bucket/prefix used for playbooks and NiFi (nifi/*).
  - **SSM**: GetParameter on the NiFi secret parameter; and SSM agent permissions (e.g. AmazonSSMManagedInstanceCore).
  - **KMS**: Decrypt for the S3 and SSM keys used.
- Terraform in this module does **not** create or modify instance IAM; it only creates the SSM document, S3 objects, and associations. The instance profile is assumed to exist (e.g. from zks-on-ec2).

## Encryption

- S3 playbook objects are created with **server-side encryption** using the provided KMS key (`kms_key_arn_s3`). No playbook content is stored in plaintext.
- SSM Parameter Store holds the NiFi secret as **SecureString** with KMS (managed by the stack that creates the parameter).

## Playbook and config file modes

- `nifi_secret` file on disk: **0400** (owner read-only).
- Config files (e.g. nifi.properties, cli.properties): **0640** (owner read/write, group read).
- Scripts (admin-operate, scale-down): **0550** (owner/group read+execute).

## No assumptions

- No hardcoded credentials or IPs in playbooks or Terraform.
- No secrets in `ExtraVariables` (only identifiers and non-sensitive config).
- Certificate private keys and keystore passphrases are sourced from SSM or from the secret file written by the playbook (from SSM).
