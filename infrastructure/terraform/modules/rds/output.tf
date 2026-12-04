output "emp_infra_db_server_endpoint" {
  value = aws_db_instance.emp_infra_db_server.address
}

# output "emp_infra_db_secret_manager_name" {
#   value = aws_db_instance.emp_infra_db_server.master_user_secret[0].secret_name
# }

output "emp_infra_db_secret_manager_arn" {
  value = aws_db_instance.emp_infra_db_server.master_user_secret[0].secret_arn
}

output "emp_infra_secret_access_role_arn" {
  value = aws_iam_role.emp_infra_db_secret_access_role.arn
}