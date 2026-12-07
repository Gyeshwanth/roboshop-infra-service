locals {
  ami_id                    = data.aws_ami.redhat.id
  component_sg_id           = data.aws_ssm_parameter.component_sg_id.value
  private_subnets_id        = split(",", data.aws_ssm_parameter.private_subnets_ids.value)[0]
  private_subnets_ids       = split(",", data.aws_ssm_parameter.private_subnets_ids.value)
  vpc_id                    = data.aws_ssm_parameter.vpc_id.value
  name                      = "${var.project}-${var.environment}-${var.component}"
  backend_alb_listener_arn  = data.aws_ssm_parameter.backend_alb_listener_arn.value
  frontend_alb_listener_arn = data.aws_ssm_parameter.frontend_alb_listener_arn.value
  alb_listener_arn          = var.component == "frontend" ? local.frontend_alb_listener_arn : local.backend_alb_listener_arn
  tg_port                   = var.component == "frontend" ? 80 : 8080
  health_path               = var.component == "frontend" ? "/" : "/health"

  rule_header_url= var.component== "frontend" ? "dev.${var.zone_name}" : "${var.component}.backend-${var.environment}.${var.zone_name}"
  common_tags = {
    Project     = var.project
    Environment = var.environment
    Terraform   = "true"
  }
}
