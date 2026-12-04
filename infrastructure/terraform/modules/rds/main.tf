resource "aws_db_subnet_group" "emp_infra_db_subnet_group" {
  name = "${var.emp_infra_env}-db-subnet-group"
  subnet_ids = var.emp_infra_db_subnet_ids
  tags = {
    Name = "${var.emp_infra_env}-db-subnet-group"
  }
}

resource "aws_security_group" "emp_infra_db_security_group" {
  name = "${var.emp_infra_env}-db-security-group"
  vpc_id = var.emp_infra_vpc_id
  description = "DBSecurityGroupfor"
  ingress {
    protocol = "tcp"
    from_port = 3306
    to_port = 3306
    security_groups = [ var.emp_infra_node_group_sg_id ]
  }
  egress {
    from_port = 0
    to_port = 0
    protocol = "-1"
    cidr_blocks = [ "0.0.0.0/0" ]
  }
}


resource "aws_db_instance" "emp_infra_db_server" {
  identifier = "${var.emp_infra_env}-db-server"
  db_subnet_group_name = aws_db_subnet_group.emp_infra_db_subnet_group.name 
  instance_class = var.emp_infra_db_instance_type
  allocated_storage = var.emp_infra_db_allocated_storage
  engine = "mysql"
  engine_version = var.emp_infra_db_engine_version
  db_name = var.emp_infra_db_name
  username = var.emp_infra_db_username
  multi_az = var.emp_infra_db_multi_az
  manage_master_user_password = true
  publicly_accessible = false 
  skip_final_snapshot = true
  vpc_security_group_ids = [ aws_security_group.emp_infra_db_security_group.id ]
}

resource "aws_iam_policy" "emp_infra_db_secret_access_policy" {
  name = "${var.emp_infra_env}-db-access-policy"
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
        Effect = "Allow"
        Action = [
            "secretsmanager:GetSecretValue"
        ]
        Resource = aws_db_instance.emp_infra_db_server.master_user_secret[0].secret_arn
    }]
  })
}

resource "aws_iam_role" "emp_infra_db_secret_access_role" {
  name = "${var.emp_infra_env}-db-access-role"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
        {
            Effect = "Allow"
            Action = [
                "sts:AssumeRoleWithWebIdentity"
            ]
            Principal = {
              Federated = var.emp_infra_cluster_oidc_trust_arn 
            }
            Condition = {
              StringEquals = {
                "${replace(var.emp_infra_cluster_oidc_url,"https://", "")}:sub" = [ "system:serviceaccount:dev-emp:dev-emp-app-be-sa" ]
              }
            }
            Condition = {
              StringEquals = {
                "${replace(var.emp_infra_cluster_oidc_url,"https://","")}:aud" = [ "sts.amazonaws.com" ]
              }
            }
        }
    ]
  })
}

resource "aws_iam_role_policy_attachment" "emp_infra_db_secret_role_policy_attach" {
  role = aws_iam_role.emp_infra_db_secret_access_role.name
  policy_arn = aws_iam_policy.emp_infra_db_secret_access_policy.arn
}