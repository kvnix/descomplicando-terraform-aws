terraform {
  backend "s3" {
    bucket = "descomplicando-terraform-aws"
    key    = "destrinchando-terraform-dev.tfstate"
    region = "us-east-1"
  }
}
