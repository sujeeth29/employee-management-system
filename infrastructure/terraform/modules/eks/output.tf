output "emp_infra_cluster_endpoint" {
  value = aws_eks_cluster.emp_infra_eks_cluster.endpoint
}

output "emp_infra_cluster_bastion_publicIp" {
  value = aws_instance.emp_infra_cluster_bastion[0].public_ip
}

output "emp_infra_cluster_oidc_trust_arn" {
  value = aws_iam_openid_connect_provider.emp_infra_oidc_trust.arn
}

output "emp_infra_cluster_oidc_url" {
  value = aws_iam_openid_connect_provider.emp_infra_oidc_trust.url
}

output "emp_infra_node_group_sg_id" {
  value = aws_eks_cluster.emp_infra_eks_cluster.vpc_config[0].cluster_security_group_id
}

output "emp_infra_lb_role_arn" {
  value = aws_iam_role.emp_infra_eks_oidc_lb_role.arn
}