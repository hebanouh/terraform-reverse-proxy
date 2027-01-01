terraform {
  backend "s3" {
    bucket = "benosaen-terraform-state"
    key    = "nti/terraform.tfstate"
    region = "eu-north-1"
  }

}