output "emp_infra_ecr_repositories" {
  value = aws_ecr_repository.emp_infra_image_registry.repository_url
}

output "emp_infra_ecr_registries_arns" {
  value = aws_ecr_repository.emp_infra_image_registry.arn
}