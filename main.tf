# main.tf
terraform {
  required_version = "~> 1.6.0"

  required_providers {
    scaleway = {
      source  = "scaleway/scaleway"
      version = "~> 2.30"
    }
  }
}

provider "scaleway" {
  access_key = var.access_key
  secret_key = var.secret_key
  organization_id = var.organization_id
  project_id = var.project_id
  zone = var.scaleway_zone
  region = regex("^[a-z]{2}-[a-z]{3}", var.scaleway_zone)
}

resource "scaleway_instance_security_group" "vpn_security_wall" {
  name = "openvpn-security"
  zone = var.scaleway_zone

  inbound_default_policy = "drop"
  outbound_default_policy = "accept"

  inbound_rule {
    action = "accept"
    port = var.ssh_port
    protocol = "TCP"
    ip_range = "0.0.0.0/0"
  }

  inbound_rule {
    action = "accept"
    port = var.vpn_port
    protocol = "UDP"
    ip_range = "0.0.0.0/0"
  }
}

resource "scaleway_instance_server" "vpn_server" {
  name = "openvpn"
  zone = var.scaleway_zone
  type = var.instance_type
  image = var.instance_image
  ip_id = scaleway_instance_ip.public.id

  security_group_id = scaleway_instance_security_group.vpn_security_wall.id

  user_data = {
    "cloud-init" = file("${path.module}/cloud-init.yaml")
  }

  tags = ["vpn", "opentofu-project", "PE-1156"]
}

resource "scaleway_instance_ip" "public" {
  zone = var.scaleway_zone
}


