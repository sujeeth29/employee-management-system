output "dev_infra_vpc_id" {
  value = module.dev_vpc.emp_infra_vpc_id
}

output "dev_infra_cluster_endpint" {
  value = module.dev_infra_eks_cluster.emp_infra_cluster_endpoint
}

output "dev_infra_cluster_bastion_publicIp" {
  value = module.dev_infra_eks_cluster.emp_infra_cluster_bastion_publicIp
}

output "dev_infra_ecr_urls" {
  value = values(module.dev_infra_ecr)[*].emp_infra_ecr_repositories
}

output "dev_infra_ecr_registries_arns" {
  value = values(module.dev_infra_ecr)[*].emp_infra_ecr_registries_arns
}