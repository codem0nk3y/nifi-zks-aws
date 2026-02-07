# Lambda certs zip

`nifi-lambda-certs.tf` expects a pre-built `nifi-lambda-certs.zip` in this directory.

To rebuild from source:

```bash
cd terraform
zip nifi-lambda-certs.zip nifi-lambda-certs.py
```

Then run `terraform plan` / `terraform apply` as usual.
