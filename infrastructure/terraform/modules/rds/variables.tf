variable "emp_infra_env" {
  type = string
}

variable "emp_infra_db_subnet_ids" {
  type = list(string)
}

variable "emp_infra_vpc_id" {
  type = string
}

variable "emp_infra_node_group_sg_id" {
  type = string
}

variable "emp_infra_cluster_oidc_trust_arn" {
  type = string
}

variable "emp_infra_cluster_oidc_url" {
  type = string
}

variable "emp_infra_db_instance_type" {
  type = string
}

variable "emp_infra_db_allocated_storage" {
  type = number
}

variable "emp_infra_db_multi_az" {
  type = bool
}

variable "emp_infra_db_name" {
  type = string
}

variable "emp_infra_db_username" {
  type = string
}

variable "emp_infra_db_engine_version" {
  type = string
}