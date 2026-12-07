resource "aws_lb_target_group" "main" {
  name                 = local.name
  port                 = local.tg_port
  protocol             = "HTTP"
  vpc_id               = local.vpc_id
  deregistration_delay = 120 # assume instance severing   requests(eg:means user fetch products) if instance deleted suddenly request fails. here we allow some time to before  delete this from delete from target group
  health_check {
    path                = local.health_path
    port                = local.tg_port
    matcher             = "200-299"
    interval            = 5
    timeout             = 2
    healthy_threshold   = 2
    unhealthy_threshold = 3
  }
}

resource "aws_instance" "main" {
  ami                    = local.ami_id
  instance_type          = "t3.micro"
  vpc_security_group_ids = [local.component_sg_id]
  subnet_id              = local.private_subnets_id
  tags = merge(
    local.common_tags,
    {
      Name = local.name
    }
  )
}

resource "terraform_data" "main" {
  triggers_replace = [
    aws_instance.main.id
  ]
  connection {
    type     = "ssh"
    user     = "ec2-user"
    password = "DevOps321"
    host     = aws_instance.main.private_ip
  }
  provisioner "file" {
    source      = "bootstrap.sh"
    destination = "/tmp/${var.component}.sh"
  }

  provisioner "remote-exec" {
    inline = ["chmod +x /tmp/${var.component}.sh",
    "sudo sh /tmp/${var.component}.sh ${var.component} ${var.environment}"]
  }

}

# step create ec2
# stop instance
# ami id of instance
# delete instance
# create launch template
#create autoscaling provide launch template
# add target group rule to alb

resource "aws_ec2_instance_state" "main" {
  instance_id = aws_instance.main.id
  state       = "stopped"
  depends_on  = [terraform_data.main]
}


resource "aws_ami_from_instance" "main" {
  name               = local.name
  source_instance_id = aws_instance.main.id
  depends_on         = [aws_ec2_instance_state.main]

  tags = merge(local.common_tags,
    {
      Name = local.name
    }
  )
}

resource "terraform_data" "main_delete" {
  triggers_replace = [
    aws_instance.main.id
  ]
  provisioner "local-exec" {
    command = "aws ec2 terminate-instances --instance-ids ${aws_instance.main.id}"
  }
  depends_on = [aws_ami_from_instance.main]
}

resource "aws_launch_template" "main" {
  name     = local.name
  image_id = aws_ami_from_instance.main.id

  instance_initiated_shutdown_behavior = "terminate" # need terminate if delete still cost for instance
  update_default_version               = true        # each time you update, new version will become default
  instance_type                        = "t3.micro"
  vpc_security_group_ids               = [local.component_sg_id]

  tag_specifications {
    resource_type = "instance"
    # EC2 tags created by ASG
    tags = merge(
      local.common_tags,
      {
        Name = local.name
      }
    )
  }

  # volume tags created by ASG
  tag_specifications {
    resource_type = "volume"

    tags = merge(
      local.common_tags,
      {
        Name = local.name
      }
    )
  }
  tags = merge(
    local.common_tags,
    {
      Name = local.name
    }
  )
}



resource "aws_autoscaling_group" "main" {
  name                      = local.name
  max_size                  = 10
  min_size                  = 1
  desired_capacity          = 1
  health_check_grace_period = 90
  health_check_type         = "ELB"

  launch_template {
    id      = aws_launch_template.main.id
    version = aws_launch_template.main.latest_version
  }
  vpc_zone_identifier = local.private_subnets_ids
  target_group_arns = [aws_lb_target_group.main.arn]
  dynamic "tag" {
    for_each = merge(local.common_tags, { Name = local.name })
    content {
      key                 = tag.key
      propagate_at_launch = true
      value               = tag.value
    }
  }

  timeouts {
    delete = "15m"
  }

  instance_refresh {
    strategy = "Rolling"
    preferences {
      min_healthy_percentage = 50
    }
     triggers = ["launch_template"]
  }
}

resource "aws_autoscaling_policy" "main" {

  autoscaling_group_name = aws_autoscaling_group.main.name
  name                   = local.name
  policy_type            = "TargetTrackingScaling"
  target_tracking_configuration {
    predefined_metric_specification {
      predefined_metric_type = "ASGAverageCPUUtilization"
    }

    target_value = 75.0
  }
}

resource "aws_lb_listener_rule" "catalogue" {
  listener_arn = local.alb_listener_arn
  priority     = var.rule_priority

  action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.main.arn
  }
  condition {
    host_header {
      values = [local.rule_header_url]
    }
  }
}






