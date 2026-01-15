variable "scaleway_zone" {
  type    = string
  default = "nl-ams-1"
}

variable "instance_type" {
  type    = string
  default = "STARDUST1-S"
}

variable "instance_image" {
  type    = string
  default = "ubuntu_jammy"
}

variable "access_key" {
  type      = string
  sensitive = true
}

variable "secret_key" {
  type      = string
  sensitive = true
}

variable "project_id" {
  type      = string
  sensitive = true
}

variable "organization_id" {
  type      = string
  sensitive = true
}

variable "vpn_port" {
  type    = number
  default = 1194
}

variable "ssh_port" {
  type    = number
  default = 22
}

variable "client_names" {
  type    = list(string)
  default = ["client1", "client2"]
}

variable "server_name" {
  type    = string
  default = "vpn-server"
}

variable "ssh_user" {
  type    = string
  default = "root"
}

variable "ssh_private_key_path" {
  type    = string
  default = "~/.ssh/id_rsa"
}

variable "ssh_public_key_path" {
  type    = string
  default = "~/.ssh/id_rsa.pub"
}

variable "ssh_public_key" {
  type      = string
  sensitive = true
  default   = ""
}

variable "fetch_client_configs" {
  type        = bool
  default     = false
}
