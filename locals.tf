
locals {
  environments = {
    dev = {
      vpc_cidr = "10.0.0.0/16"
      instance_type = "t3.micro"
      min = 1
      desired = 1
      max = 2

      public_subnet_cidrs = [
        "10.0.1.0/24",
        "10.0.3.0/24"
      ]

      private_subnet_cidrs = [
        "10.0.2.0/24",
        "10.0.4.0/24"
      ]
    }

    prod = {
      vpc_cidr = "10.1.0.0/16"
      instance_type = "t3.small"
      min = 2
      desired = 2
      max = 4

      public_subnet_cidrs = [
        "10.1.1.0/24",
        "10.1.3.0/24"
      ]

      private_subnet_cidrs = [
        "10.1.2.0/24",
        "10.1.4.0/24"
      ]
    }
  }

  env  = lookup(local.environments, terraform.workspace, local.environments["dev"])

  name = "${var.project}-${terraform.workspace}"

  azs = slice(data.aws_availability_zones.available.names, 0, 2)
}
