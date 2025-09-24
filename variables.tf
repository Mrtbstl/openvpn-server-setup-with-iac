# variables.tf

variable "scaleway_zone" {
  type = string
  default = "nl-ams-1"
}

variable "instance_type" {
  type = string
  default = "STARDUST1-S"
}

variable "instance_image" {
  type = string
  default = "ubuntu_jammy"
}

variable "access_key" {
  type = string
  sensitive = true
}

variable "secret_key" {
  type = string
  sensitive = true
}

variable "project_id" {
  type = string
  sensitive = true
}

variable "organization_id" {
  type = string
  sensitive = true
}

variable "vpn_port" {
  type = number
  default = 1194
}

variable "ssh_port" {
  type = number
  default = 22
}


