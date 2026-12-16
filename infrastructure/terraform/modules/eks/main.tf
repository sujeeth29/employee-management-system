############# EKS Cluster Config ####################
resource "aws_iam_role" "emp_infra_eks_cluster_role" {
  name = "${var.emp_infra_env}-cluster-role"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
        {
            Action = [
                "sts:AssumeRole",
                "sts:TagSession"
            ]
            Effect = "Allow"
            Principal = {
                Service = "eks.amazonaws.com"
            }
        }
    ]
  })
}

resource "aws_eks_cluster" "emp_infra_eks_cluster" {
  name = "${var.emp_infra_env}-infra-cluster"
  access_config {
    authentication_mode = var.emp_infra_cluster_authentication_mode
  }
  version = var.emp_infra_cluster_version
  role_arn = aws_iam_role.emp_infra_eks_cluster_role.arn
  vpc_config {
    endpoint_private_access = true
    endpoint_public_access = false
    subnet_ids = var.emp_infra_pri_subnets
  }
  depends_on = [ aws_iam_role.emp_infra_eks_cluster_role ]
}

resource "aws_security_group_rule" "emp_infra_cluster_security_group_ingress" {
  count = var.emp_infra_enable_cluster_bastion_server ? 1 : 0
  type = "ingress"
  from_port = 443
  to_port = 443
  protocol = "tcp"
  security_group_id = aws_eks_cluster.emp_infra_eks_cluster.vpc_config[0].cluster_security_group_id
  source_security_group_id = aws_security_group.emp_infra_cluster_bastion_security_group[count.index].id
}


resource "aws_iam_role_policy_attachment" "emp_infra_cluster_role_policy_attachment" {
  policy_arn = "arn:aws:iam::aws:policy/AmazonEKSClusterPolicy"
  role = aws_iam_role.emp_infra_eks_cluster_role.name
}
############################################################

################# EKS Cluster Bastion ################

data "aws_ami" "emp_infra_ubuntu_linux_ami_id" {
  most_recent = true
  owners = [ "099720109477" ]
  filter {
    name = "name"
    values = [ "ubuntu/images/hvm-ssd-gp3/ubuntu-*-*-amd64-server-*" ]
  }
  filter {
    name = "virtualization-type"
    values = [ "hvm" ]
  }
}


resource "aws_security_group" "emp_infra_cluster_bastion_security_group" {
  count = var.emp_infra_enable_cluster_bastion_server ? 1 : 0
  vpc_id = var.emp_infra_vpc_id
  name = "${var.emp_infra_env}-bastion-sg"
  description = "${var.emp_infra_env}_cluster_bastions_sg"
  ingress {
    from_port = 22
    to_port = 22  
    protocol = "tcp"
    cidr_blocks = [ "0.0.0.0/0" ]
  }
  ingress {
    from_port = 8080
    to_port = 8080
    protocol = "tcp"
    cidr_blocks = [ "0.0.0.0/0" ]
  }
  ingress {
    from_port = 9000
    to_port = 9000
    protocol = "tcp"
    cidr_blocks = [ "0.0.0.0/0" ]
  }
  egress {
    from_port = 0
    to_port = 0
    protocol = "-1"
    cidr_blocks = [ "0.0.0.0/0" ]
  }
}

resource "aws_instance" "emp_infra_cluster_bastion" {
  count = var.emp_infra_enable_cluster_bastion_server ? 1 : 0
  ami = data.aws_ami.emp_infra_ubuntu_linux_ami_id.id
  subnet_id = var.emp_infra_cluster_bastion_subnet
  vpc_security_group_ids = [ aws_security_group.emp_infra_cluster_bastion_security_group[count.index].id ]
  iam_instance_profile = aws_iam_instance_profile.emp_infra_cluster_bastion_instance_policy[count.index].name
  instance_type = var.emp_infra_cluster_bastion_instance_type
  user_data = file("${path.module}/tools_installation.sh")
  root_block_device {
    delete_on_termination = var.emp_infra_bastion_block_device_termination
    volume_size = var.emp_infra_bastion_block_device_size
    volume_type = var.emp_infra_bastion_block_device_type
  }
  tags = {
    Name = "${var.emp_infra_env}-cluster-bastion"
  }
}

resource "aws_iam_role" "emp_infra_cluster_bastion_role" {
  count = var.emp_infra_enable_cluster_bastion_server ? 1 : 0
  name = "${var.emp_infra_env}-cluster-bastion-role"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "sts:AssumeRole"
        ]
        Principal = {
          Service = "ec2.amazonaws.com"
        }
      }
    ]
  })
}

resource "aws_iam_policy" "emp_infra_cluster_bastion_policy" {
  count = var.emp_infra_enable_cluster_bastion_server ? 1 : 0
  name = "${var.emp_infra_env}-cluster-bastion-policy"
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "eks:DescribeCluster",
          "eks:ListClusters"
        ]
        Resource = [ aws_eks_cluster.emp_infra_eks_cluster.arn ]
      },
      {
        Effect = "Allow"
        Action = [
          "ecr:ListImages",
          "ecr:DescribeImages",
          "ecr:DescribeRegistry",
          "ecr:PutImage",
          "ecr:PutImageScanningConfiguration",
          "ecr:PutImageTagMutability",
          "ecr:StartImageScan",
          "ecr:PutImageTagMutability",
          "ecr:InitiateLayerUpload",
          "ecr:UploadLayerPart",
          "ecr:CompleteLayerUpload",
          "ecr:BatchCheckLayerAvailability",
          "ecr:BatchGetImage",
          "ecr:GetDownloadUrlForLayer"
        ]
        Resource = var.emp_infra_ecr_registries_arns 
      },
      {
        Effect = "Allow"
        Action = [
          "ecr:GetAuthorizationToken"
        ]
        Resource = "*"
      }
    ]
  })
}

resource "aws_iam_role_policy_attachment" "emp_infra_bastion_role_policy_attach" {
  count = var.emp_infra_enable_cluster_bastion_server ? 1 : 0
  role = aws_iam_role.emp_infra_cluster_bastion_role[count.index].name
  policy_arn = aws_iam_policy.emp_infra_cluster_bastion_policy[count.index].arn
}

resource "aws_iam_instance_profile" "emp_infra_cluster_bastion_instance_policy" {
  count = var.emp_infra_enable_cluster_bastion_server ? 1 : 0
  role = aws_iam_role.emp_infra_cluster_bastion_role[count.index].name
  name = "${var.emp_infra_env}-cluster-bastion-instance-policy"
}

resource "aws_eks_access_entry" "emp_infra_cluster_access_entry" {
  count = var.emp_infra_enable_cluster_bastion_server ? 1 : 0
  cluster_name = aws_eks_cluster.emp_infra_eks_cluster.name
  principal_arn = aws_iam_role.emp_infra_cluster_bastion_role[count.index].arn
  type = "STANDARD"
}

resource "aws_eks_access_policy_association" "emp_infra_cluster_access_policy" {
  count = var.emp_infra_enable_cluster_bastion_server ? 1 : 0
  cluster_name = aws_eks_cluster.emp_infra_eks_cluster.name
  principal_arn = aws_iam_role.emp_infra_cluster_bastion_role[count.index].arn
  policy_arn = "arn:aws:eks::aws:cluster-access-policy/AmazonEKSClusterAdminPolicy"
  access_scope {
    type = "cluster"
  }
  depends_on = [ aws_eks_access_entry.emp_infra_cluster_access_entry ]
}

############### EKS cluster node group #################


resource "aws_iam_role" "emp_infra_node_group_role" {
  name = "${var.emp_infra_env}-infra-cluster-nodegroup-role"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
        {
            Action = [
                "sts:AssumeRole"
            ]
            Effect = "Allow"
            Principal = {
                Service = "ec2.amazonaws.com"
            }
        }
    ]
  })
}

resource "aws_iam_role_policy_attachment" "emp_infra_node_group_policies_attachment" {
  for_each = toset(var.emp_infra_node_group_policies)
  policy_arn = each.value
  role = aws_iam_role.emp_infra_node_group_role.name
}

resource "aws_eks_node_group" "emp_infra_cluster_node_group" {
  cluster_name = aws_eks_cluster.emp_infra_eks_cluster.name
  node_group_name = "${var.emp_infra_env}-cluster-node-group"
  node_role_arn = aws_iam_role.emp_infra_node_group_role.arn
  subnet_ids = var.emp_infra_pri_subnets
  instance_types = [ var.emp_infra_node_group_instance_type ]
  scaling_config {
    desired_size = 1
    max_size = 2
    min_size = 1
  }
  update_config {
    max_unavailable = 1
  }

  depends_on = [ aws_iam_role.emp_infra_node_group_role ]
}

##################################################

############ EKS dedicated Subnets for Load balancing #############

resource "aws_subnet" "emp_infra_cluster_lb_public_subnets" {
  for_each = var.emp_infra_cluster_lb_public_subnets
  vpc_id = var.emp_infra_vpc_id
  availability_zone = each.value.availability_zone
  cidr_block = each.value.cidr
  map_public_ip_on_launch = false
  tags = {
    Name = "${var.emp_infra_env}-cluster-lb-pub-subnets"
    "kubernetes.io/role/elb" = "1"
    "kubernetes.io/cluster/${var.emp_infra_env}-infra-cluster" = "1"
  }
}

resource "aws_subnet" "emp_infra_cluster_lb_private_subnets" {
  for_each = var.emp_infra_cluster_lb_private_subnets
  vpc_id = var.emp_infra_vpc_id
  cidr_block = each.value.cidr
  availability_zone = each.value.availability_zone
  map_public_ip_on_launch = false
  tags = {
    Name = "${var.emp_infra_env}-cluster-lb-pri-subnets"
    "kubernetes.io/role/internal-elb" = "1"
    "kubernetes.io/cluster/${var.emp_infra_env}-infra-cluster" = "1"
  }
}

resource "aws_route_table" "emp_infra_cluster_lb_public_rt" {
  vpc_id = var.emp_infra_vpc_id
  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = var.emp_infra_igw_id
  }
}

resource "aws_route_table_association" "emp_infra_cluster_lb_pub_sub_asso" {
  count = length(values(aws_subnet.emp_infra_cluster_lb_public_subnets)[*].id)
  route_table_id = aws_route_table.emp_infra_cluster_lb_public_rt.id
  subnet_id = values(aws_subnet.emp_infra_cluster_lb_public_subnets)[count.index].id
}

resource "aws_route_table" "emp_infra_cluster_lb_private_rt" {
  vpc_id = var.emp_infra_vpc_id
  route {
    cidr_block = "0.0.0.0/0"
    nat_gateway_id = var.emp_infra_nat_gw_id
  }
}

resource "aws_route_table_association" "emp_infra_cluster_lb_pri_sub_asso" {
  count = length(values(aws_subnet.emp_infra_cluster_lb_private_subnets)[*].id)
  route_table_id = aws_route_table.emp_infra_cluster_lb_private_rt.id
  subnet_id = values(aws_subnet.emp_infra_cluster_lb_private_subnets)[count.index].id
}

################## AWS Elastic loadbalancer access to EKS Cluster #############################
## 1. Require TLS certificate issued by OIDC issuer of EKS cluster
data "tls_certificate" "emp_infra_eks_cert" {
  url = aws_eks_cluster.emp_infra_eks_cluster.identity[0].oidc[0].issuer
}
## 2. Creating a trust relationship between OIDC issuer of EKS cluster and AWS IAM
resource "aws_iam_openid_connect_provider" "emp_infra_oidc_trust" {
  url = aws_eks_cluster.emp_infra_eks_cluster.identity[0].oidc[0].issuer
  client_id_list = [ "sts.amazonaws.com" ]
  thumbprint_list = [ data.tls_certificate.emp_infra_eks_cert.certificates[0].sha1_fingerprint ]
}
## 3. create an IAM Role with Fedeation trush relationship between EKS OIDC and AWS IAM along with required poliies
locals {
  oidc_host = replace(aws_iam_openid_connect_provider.emp_infra_oidc_trust.url,"https://","")
}

resource "aws_iam_role" "emp_infra_eks_oidc_lb_role" {
  name = "AmazonEKSLoadBalancerControllerRole"
  assume_role_policy = jsonencode(
    {
      Version = "2012-10-17"
      Statement = [{
        Effect = "Allow"
        Action = ["sts:AssumeRoleWithWebIdentity"]
        Principal = {
          Federated = aws_iam_openid_connect_provider.emp_infra_oidc_trust.arn 
        }
        Condition = {
          StringEquals = {
            "${local.oidc_host}:sub" = [ "system:serviceaccount:kube-system:aws-load-balancer-controller" ]
            "${local.oidc_host}:aud" = [ "sts.amazonaws.com" ]
          }
        }
      }] 
    }
  )
}

resource "aws_iam_policy" "emp_infra_cluster_lb_policy" {
  name = "AmazonEksLoadbalancerControllerPolicy"
  policy = file("${path.module}/lb_iam_policy.json")
}

resource "aws_iam_role_policy_attachment" "emp_infra_cluster_lb_policy_attachment" {
  policy_arn = aws_iam_policy.emp_infra_cluster_lb_policy.arn
  role = aws_iam_role.emp_infra_eks_oidc_lb_role.name
}

