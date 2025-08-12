provider "aws" {
    region = "us-east-1"
}

# create VPC
resource "aws_vpc" "prod_vpc" {
    cidr_block = "10.81.0.0/16"
    instance_tenancy = "default"
    tags = {
        Name = "prod_vpc"
    }
  }

# create internet gw
resource "aws_internet_gateway" "prod_igw" {
    vpc_id = aws_vpc.prod_vpc.id
    tags = {
      Name = "prod_igw"
    }
  }

# create route table
resource "aws_route_table" "prod_rt" {
    vpc_id = aws_vpc.prod_vpc.id
    route {
        cidr_block = "0.0.0.0/0"
        gateway_id = aws_internet_gateway.prod_igw.id
    }
    tags = {
      Name = "prod_rt"
    }
  }

# create subnet
resource "aws_subnet" "prod_sn" {
    vpc_id = aws_vpc.prod_vpc.id
    cidr_block = "10.81.3.0/24"
     tags = {
      Name = "prod_sn"
    }
  }

# Associate Subnet with RT to make it public
resource "aws_route_table_association" "pub_sn" {
    subnet_id = aws_subnet.prod_sn.id
    route_table_id = aws_route_table.prod_rt.id
  }

# create SG
resource "aws_security_group" "prod_sg" {
  description = "Allow 80,443,22 ports traffic"
vpc_id = aws_vpc.prod_vpc.id

  ingress {
    description = "Allow HTTP"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description = "Allow SSH"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description = "Allow https"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }


  egress {
    description = "Allow all outbound traffic"
    from_port   = 0
    to_port     = 0
    protocol    = "-1" # All protocols
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "prod_sg"
  }
  }

# create Network interface
resource "aws_network_interface" "prod_nic" {
    subnet_id = aws_subnet.prod_sn.id
    private_ips = ["10.81.3.77"]
    security_groups = [aws_security_group.prod_sg.id]
    tags = {
    Name = "prod_nic"
  }
  }

# assign elastic IP to NIC
resource "aws_eip" "prod_eip" {
    network_interface = aws_network_interface.prod_nic.id
    associate_with_private_ip = "10.81.3.77"
    tags = {
    Name = "prod_eip"
  }
  }

# create EC2 server
resource "aws_instance" "prod_server" {
    ami = "ami-0de716d6197524dd9"
    instance_type = "t2.micro"
    key_name = "testkey"
    network_interface {
      network_interface_id = aws_network_interface.prod_nic.id
      device_index = 0
    }
    user_data = file("test.sh")
       tags = {
    Name = "prod_server"
  }

  
}

output "prod_server_public_ip" {
    value = "aws_instance.prod_server.public_ip"
  }