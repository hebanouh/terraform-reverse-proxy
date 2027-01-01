# ===== Part 3: Internal tier =====

# Latest Amazon Linux 2023 image
data "aws_ssm_parameter" "ami" {
  name = "/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-default-x86_64"
}

locals {
  # Instance count per workspace
  sizes    = { dev = 1, prod = 2 }
  asg_size = local.sizes[terraform.workspace]
}

# Internal load balancer
resource "aws_lb" "internal" {
  name = "${local.name}-internal"
  # No public address
  internal           = true
  load_balancer_type = "application"
  security_groups    = [aws_security_group.this["internal-alb"].id]
  # Spans both private subnets
  subnets = aws_subnet.private-subnet[*].id
}

# Group of instances that receive traffic from the load balancer
resource "aws_lb_target_group" "app" {
  name     = "${local.name}-app-tg"
  port     = 80
  protocol = "HTTP"
  vpc_id   = aws_vpc.main.id
  # Health check of each instance
  health_check {
    path = "/"
  }
}

# Listener on port 80 that forwards to the target group
resource "aws_lb_listener" "internal" {
  load_balancer_arn = aws_lb.internal.arn
  port              = 80
  protocol          = "HTTP"
  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.app.arn
  }
}

# Template of every application instance
resource "aws_launch_template" "app" {
  name_prefix            = "${local.name}-app-"
  image_id               = data.aws_ssm_parameter.ami.value
  instance_type          = "t3.micro"
  vpc_security_group_ids = [aws_security_group.this["app"].id]

  # Startup script, base64 encoded
  user_data = base64encode(<<-EOT
    #!/bin/bash
    dnf install -y nginx
    echo "<h1>Your Web Page is Ready! (${terraform.workspace}) from $(hostname)</h1>" > /usr/share/nginx/html/index.html
    systemctl enable --now nginx
  EOT
  )
}

# Group that maintains the number of instances
resource "aws_autoscaling_group" "app" {
  name             = "${local.name}-app-asg"
  min_size         = local.asg_size
  desired_capacity = local.asg_size
  max_size         = local.asg_size + 2
  # Instances reside in private subnets
  vpc_zone_identifier = aws_subnet.private-subnet[*].id
  # New instances are registered in the target group
  target_group_arns = [aws_lb_target_group.app.arn]
  # Instances failing the load balancer health check are replaced
  health_check_type         = "ELB"
  health_check_grace_period = 180

  launch_template {
    id      = aws_launch_template.app.id
    version = aws_launch_template.app.latest_version
  }

  # The private route to the Internet exists before installation starts
  depends_on = [aws_route_table_association.private-association]
}