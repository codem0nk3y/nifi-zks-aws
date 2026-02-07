output "tf-nifi-output" {
  value = <<OUTPUT

# NiFi-ZKS-Evolved: 3-node cluster (ZK + NiFi on each node). Allow 15+ minutes for cluster init.
# State Manager associations: Master runs on all 3; maintenance playbooks are per-node (run rolling).

# State Manager – Master (full install on all 3)
https://console.aws.amazon.com/systems-manager/state-manager/${aws_ssm_association.tf-nifi-evolved-master.association_id}/executionhistory

# State Manager – Certificates
https://console.aws.amazon.com/systems-manager/state-manager/${aws_ssm_association.tf-nifi-evolved-certificates.association_id}/executionhistory

# NLB Target Group (Zookeepers)
https://console.aws.amazon.com/ec2/v2/home?region=${var.aws_region}#TargetGroup:targetGroupArn=${aws_lb_target_group.tf-nifi-mgmt-target-tcp.arn}

# CloudWatch Logs
https://console.aws.amazon.com/cloudwatch/home?region=${var.aws_region}#logsV2:log-groups/log-group/$252Faws$252Fec2$252F${var.name_prefix}_${random_string.tf-nifi-random.result}

# Admin Certificate
https://s3.console.aws.amazon.com/s3/object/${aws_s3_bucket.tf-nifi-bucket.id}?region=${var.aws_region}&prefix=nifi/certificates/admin/keystore.p12

# NLB WebUI
https://${aws_lb.tf-nifi-node-nlb.dns_name}:${var.web_port}/nifi

# NLB Service
${aws_lb.tf-nifi-node-nlb.dns_name}

# Instance IDs
AWS_PROFILE=${var.aws_profile} aws ec2 describe-instances --region ${var.aws_region} --query 'Reservations[].Instances[*].[InstanceId, LaunchTime, [Tags[?Key==`Name`].Value][0][0]]' --filters Name=tag:Cluster,Values=${var.name_prefix}_${random_string.tf-nifi-random.result} Name=instance-state-name,Values=pending,running --output text

# SSM Session
AWS_PROFILE=${var.aws_profile} aws ssm start-session --region ${var.aws_region} --target <instance-id>

# Re-run associations (evolved)
# Master (all 3)
AWS_PROFILE=${var.aws_profile} aws ssm start-associations-once --region ${var.aws_region} --association-ids ${aws_ssm_association.tf-nifi-evolved-master.association_id}
# Certificates (all 3)
AWS_PROFILE=${var.aws_profile} aws ssm start-associations-once --region ${var.aws_region} --association-ids ${aws_ssm_association.tf-nifi-evolved-certificates.association_id}
# Node maintenance (run one at a time, rolling)
AWS_PROFILE=${var.aws_profile} aws ssm start-associations-once --region ${var.aws_region} --association-ids ${aws_ssm_association.tf-nifi-evolved-node-maintenance["zk1"].association_id}
AWS_PROFILE=${var.aws_profile} aws ssm start-associations-once --region ${var.aws_region} --association-ids ${aws_ssm_association.tf-nifi-evolved-node-maintenance["zk2"].association_id}
AWS_PROFILE=${var.aws_profile} aws ssm start-associations-once --region ${var.aws_region} --association-ids ${aws_ssm_association.tf-nifi-evolved-node-maintenance["zk3"].association_id}
# NiFi maintenance (rolling)
AWS_PROFILE=${var.aws_profile} aws ssm start-associations-once --region ${var.aws_region} --association-ids ${aws_ssm_association.tf-nifi-evolved-nifi-maintenance["zk1"].association_id}
AWS_PROFILE=${var.aws_profile} aws ssm start-associations-once --region ${var.aws_region} --association-ids ${aws_ssm_association.tf-nifi-evolved-nifi-maintenance["zk2"].association_id}
AWS_PROFILE=${var.aws_profile} aws ssm start-associations-once --region ${var.aws_region} --association-ids ${aws_ssm_association.tf-nifi-evolved-nifi-maintenance["zk3"].association_id}
# ZooKeeper maintenance (rolling; at most one node at a time)
AWS_PROFILE=${var.aws_profile} aws ssm start-associations-once --region ${var.aws_region} --association-ids ${aws_ssm_association.tf-nifi-evolved-zookeeper-maintenance["zk1"].association_id}
AWS_PROFILE=${var.aws_profile} aws ssm start-associations-once --region ${var.aws_region} --association-ids ${aws_ssm_association.tf-nifi-evolved-zookeeper-maintenance["zk2"].association_id}
AWS_PROFILE=${var.aws_profile} aws ssm start-associations-once --region ${var.aws_region} --association-ids ${aws_ssm_association.tf-nifi-evolved-zookeeper-maintenance["zk3"].association_id}

OUTPUT
}
