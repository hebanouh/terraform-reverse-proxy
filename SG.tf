locals {
  sg_names = toset(["public-alb", "nginx", "internal-alb", "app"]) #convert from list to set ,set as the order not matter and to be every name unique   

}
resource "aws_security_group" "this" {
  for_each = local.sg_names
  name        = "${local.name}-${each.key}"
  description = "SG for ${each.key}"
  vpc_id      = aws_vpc.main.id
  tags = { Name = "${local.name}-${each.key}" }
}
#ingress mean incoming traffic and egress mean outgoing traffic
resource "aws_vpc_security_group_ingress_rule" "public_alb" {
  for_each = toset(["80", "443"])
  security_group_id = aws_security_group.this["public-alb"].id
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "tcp"
  from_port         = tonumber(each.key) #convert string to number
  to_port           = tonumber(each.key)
}
locals {
  chain = {
    nginx        = "public-alb"
    internal-alb = "nginx"
    app          = "internal-alb"
  }
}
resource "aws_vpc_security_group_ingress_rule" "chain" {
  for_each = local.chain

  security_group_id            = aws_security_group.this[each.key].id
  referenced_security_group_id = aws_security_group.this[each.value].id
  ip_protocol                  = "tcp"
  from_port                    = 80
  to_port                      = 80
}
# allow all outgoing traffic from the security groups to any destination any ip address and any port
resource "aws_vpc_security_group_egress_rule" "all" {
  for_each = local.sg_names

  security_group_id = aws_security_group.this[each.key].id
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "-1"
}