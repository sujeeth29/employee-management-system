output "emp_infra_cluster_endpoint" {
  value = aws_eks_cluster.emp_infra_eks_cluster.endpoint
}

output "emp_infra_cluster_bastion_publicIp" {
  value = aws_instance.emp_infra_cluster_bastion[0].public_ip
}