# ===== Part 4: Public tier =====

# Load balancer that receives visitor traffic
resource "aws_lb" "public" {
  name               = "${local.name}-public"
  internal           = false
  load_balancer_type = "application"
  security_groups    = [aws_security_group.this["public-alb"].id]
  subnets            = aws_subnet.public-subnet[*].id
}

resource "aws_lb_target_group" "nginx" {
  name     = "${local.name}-nginx-tg"
  port     = 80
  protocol = "HTTP"
  vpc_id   = aws_vpc.main.id
  health_check {
    path = "/health"
  }
}

resource "aws_lb_listener" "public" {
  load_balancer_arn = aws_lb.public.arn
  port              = 80
  protocol          = "HTTP"
  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.nginx.arn
  }
}

resource "aws_launch_template" "nginx" {
  name_prefix            = "${local.name}-nginx-"
  image_id               = data.aws_ssm_parameter.ami.value
  instance_type          = "t3.micro"
  vpc_security_group_ids = [aws_security_group.this["nginx"].id]

  # The resolver is the VPC DNS server
  # The backend variable keeps the internal ALB addresses up to date
  # The proxy_pass line performs the reverse proxying
  user_data = base64encode(<<-EOT
    #!/bin/bash
    dnf install -y nginx
    cat > /etc/nginx/conf.d/proxy.conf <<'CONF'
    server {
        listen 80 default_server;
        resolver 10.0.0.2 valid=10s;

        location /health {
            return 200 "ok";
        }

        location / {
            set $backend "http://${aws_lb.internal.dns_name}";
            proxy_pass $backend;
            proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        }
    }
    CONF
    systemctl enable --now nginx
  EOT
  )
}

resource "aws_autoscaling_group" "nginx" {
  name                      = "${local.name}-nginx-asg"
  min_size                  = local.asg_size
  desired_capacity          = local.asg_size
  max_size                  = local.asg_size + 2
  vpc_zone_identifier       = aws_subnet.public-subnet[*].id
  target_group_arns         = [aws_lb_target_group.nginx.arn]
  health_check_type         = "ELB"
  health_check_grace_period = 180

  launch_template {
    id      = aws_launch_template.nginx.id
    version = aws_launch_template.nginx.latest_version
  }

  depends_on = [aws_route_table_association.public-association]
}

# Target tracking that keeps average CPU around 50%
resource "aws_autoscaling_policy" "cpu" {
  for_each = {
    app   = aws_autoscaling_group.app.name
    nginx = aws_autoscaling_group.nginx.name
  }

  name                   = "${local.name}-${each.key}-cpu"
  autoscaling_group_name = each.value
  policy_type            = "TargetTrackingScaling"

  target_tracking_configuration {
    predefined_metric_specification {
      predefined_metric_type = "ASGAverageCPUUtilization"
    }
    target_value = 50
  }
}

# Website URL printed after apply
output "website_url" {
  value = "http://${aws_lb.public.dns_name}"
}