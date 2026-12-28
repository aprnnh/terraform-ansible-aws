variable "region" {
  type    = string
  default = "ap-south-1" # Mumbai
}

variable "project" {
  type    = string
  default = "aparna-devops"
}

variable "instance_type" {
  type    = string
  default = "t3.micro"
}

variable "my_ip" {
  description = "Your public IP with /32, e.g. 49.37.10.20/32"
  type        = string
}

variable "public_key_path" {
  type    = string
  default = "~/.ssh/devops_key.pub"
}
