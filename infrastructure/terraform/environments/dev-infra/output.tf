output "dev_infra_vpc_id" {
  value = module.dev_infra_vpc.emp_infra_vpc_id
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

output "dev_infra_db_server_endpoint" {
  value = module.dev_infra_db.emp_infra_db_server_endpoint
}

# output "dev_infra_db_secret_manager_name" {
#   value = module.dev_infra_db.emp_infra_db_secret_manager_name
# }

output "dev_infra_db_secret_manager_arn" {
  value = module.dev_infra_db.emp_infra_db_secret_manager_arn
}

output "dev_infra_db_secret_access_role_arn" {
  value = module.dev_infra_db.emp_infra_secret_access_role_arn
}

output "dev_infra_cluster_lb_role_arn" {
  value = module.dev_infra_eks_cluster.emp_infra_lb_role_arn
}