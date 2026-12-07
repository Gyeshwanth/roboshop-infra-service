data "aws_ami" "redhat" {
  most_recent = true
  owners      = ["973714476881"]

  filter {
    name   = "name"
    values = ["Redhat-9-DevOps-Practice"]
  }
  filter {
    name   = "platform-details"
    values = ["Red Hat Enterprise Linux"]
  }
  filter {
    name   = "root-device-type"
    values = ["ebs"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }
}

data "aws_ssm_parameter" "private_subnets_ids" {
  name = "/roboshop/dev/private_subnet_ids"
}
data "aws_ssm_parameter" "component_sg_id" {
  name = "/roboshop/dev/${var.component}_sg_id"
}
data "aws_ssm_parameter" "vpc_id" {
  name = "/roboshop/dev/vpc_id"
}

data "aws_ssm_parameter" "backend_alb_listener_arn" {
  name = "/roboshop/dev/backend_alb_listener_arn"
}
data "aws_ssm_parameter" "frontend_alb_listener_arn" {
  name = "/roboshop/dev/frontend_alb_listener_arn"
}
