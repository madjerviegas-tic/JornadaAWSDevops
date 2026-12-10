# 1. Configura o provedor AWS na regiao da Virginia
provider "aws" {
  region = "us-east-1"
}

# 2. Cria uma VPC nova via codigo
resource "aws_vpc" "vpc_tf" {
  cidr_block           = "10.10.0.0/16"
  enable_dns_hostnames = true
  tags = {
    Name = "vpc-terraform-madjer"
  }
}

# 3. Cria a Subnet Publica
resource "aws_subnet" "subnet_pub_tf" {
  vpc_id                  = aws_vpc.vpc_tf.id
  cidr_block              = "10.10.1.0/24"
  availability_zone       = "us-east-1a"
  map_public_ip_on_launch = true
  tags = {
    Name = "subnet-pub-terraform"
  }
}

# 4. Cria e anexa o Internet Gateway
resource "aws_internet_gateway" "igw_tf" {
  vpc_id = aws_vpc.vpc_tf.id
  tags = {
    Name = "igw-terraform"
  }
}

# 5. Cria a Route Table e aponta para a internet
resource "aws_route_table" "rtb_tf" {
  vpc_id = aws_vpc.vpc_tf.id
  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.igw_tf.id
  }
}

resource "aws_route_table_association" "assoc_tf" {
  subnet_id      = aws_subnet.subnet_pub_tf.id
  route_table_id = aws_route_table.rtb_tf.id
}

# 6. Cria o Security Group liberando HTTP (80)
resource "aws_security_group" "sg_tf" {
  name        = "gs-web-terraform"
  description = "Libera HTTP para o servidor Terraform"
  vpc_id      = aws_vpc.vpc_tf.id

  ingress {
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

# 7. Busca automaticamente a AMI mais recente do Amazon Linux 2023
data "aws_ami" "amazon_linux" {
  most_recent = true
  owners      = ["amazon"]
  filter {
    name   = "name"
    values = ["al2023-ami-2023*-x86_64"]
  }
}

# 8. Sobe a instancia EC2 com Nginx
resource "aws_instance" "web_tf" {
  ami                    = data.aws_ami.amazon_linux.id
  instance_type          = "t3.micro"
  subnet_id              = aws_subnet.subnet_pub_tf.id
  vpc_security_group_ids = [aws_security_group.sg_tf.id]

  user_data = <<-EOF
              #!/bin/bash
              dnf update -y
              dnf install -y nginx
              systemctl enable --now nginx
              echo "<h1>Infraestrutura criada 100% via TERRAFORM pelo Madjer!</h1>" > /usr/share/nginx/html/index.html
              EOF

  tags = {
    Name = "servidor-web-terraform"
  }
}

# 9. Exibe o IP Publico na tela do terminal ao finalizar
output "ip_publico_servidor" {
  value = "http://${aws_instance.web_tf.public_ip}"
}
