dev_infra_env = "dev"
dev_infra_instance_name = "bastion"
dev_infra_pub_instance_type = "t3.large"
dev_infra_repo_name = [ "frontend", "backend" ]
dev_infra_public_subnets = {
  "subnet_1" = {
    cidr = "10.0.1.0/24"
    availability_zone = "ap-south-1a"
    map_public_ip_on_launch = true
    subnet_name = "subnet_1a"
  }
}

dev_infra_private_subnets = {
  "subnet_1" = {
    cidr = "10.0.3.0/24"
    availability_zone = "ap-south-1a"
    subnet_name = "subnet_1a"
  },
  "subnet_2" = {
    cidr = "10.0.4.0/24"
    availability_zone = "ap-south-1b"
    subnet_name = "subnet_1b"
  }

}

dev_infra_cluster_authentication_mode = "API"
dev_infra_cluster_version = "1.36"
dev_infra_cluster_node_group_policies = [  "arn:aws:iam::aws:policy/AmazonEC2ContainerRegistryReadOnly", "arn:aws:iam::aws:policy/AmazonEKS_CNI_Policy", "arn:aws:iam::aws:policy/AmazonEKSWorkerNodePolicy" ]
dev_infra_node_group_instance_type = "t3.medium"
dev_infra_cluster_bastion_instance_type = "t3.large"
dev_infra_enable_cluster_bastion_server = true
dev_infra_cluster_bastion_block_device_termination = true
dev_infra_cluster_bastion_block_device_size = 15
dev_infra_cluster_bastion_block_device_type = "gp3"
dev_infra_cluster_lb_public_subnets = {
  "lb_subnet_1" = {
    cidr = "10.0.5.0/27"
    availability_zone = "ap-south-1a"
  }
  "lb_subnet_2" = {
    cidr = "10.0.5.32/27"
    availability_zone = "ap-south-1b"
  }
}

dev_infra_cluster_lb_private_subnets = {
  "pri_lb_subent_1" = {
    cidr = "10.0.5.64/27"
    availability_zone = "ap-south-1a"
  }
  "pri_lb_subnet_2" = {
    cidr = "10.0.5.96/27"
    availability_zone = "ap-south-1b"
  }
}

dev_infra_db_private_subnets = {
  "pri_db_subnet_1" = {
    cidr = "10.0.6.0/28"
    availability_zone = "ap-south-1a"
    subnet_name = "subnet_1a"
  }
  "pri_db_subnet_2" = {
    cidr = "10.0.6.128/28"
    availability_zone = "ap-south-1b"
    subnet_name = "subnet_1b"
  }
}

dev_infra_db_allocated_storage = 20
dev_infra_db_engine_version = "8.4.11"
dev_infra_db_instance_type = "db.t3.micro"
dev_infra_db_multi_az = false
dev_infra_db_name = "empapp"
dev_infra_db_username = "devadmin"
