
variable "aws_region" {
  description = "AWS region"
  type        = string
  default     = "eu-north-1"
}

variable "project" {
  type = string
}

variable "cidr_block_route_tables" {
  type    = string
  default = "0.0.0.0/0"
}

