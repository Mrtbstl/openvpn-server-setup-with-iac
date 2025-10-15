# main.tftest.hcl

variables {
  scaleway_zone  = "nl-ams-1"
  instance_type  = "STARDUST1-S"
  instance_image = "ubuntu_jammy"
  vpn_port       = 1194
  ssh_port       = 22
}

run "apply_check_structure" {
  command = apply

  assert {
    condition     = scaleway_instance_security_group.vpn.name == "openvpn-sg"
    error_message = "Security Group name is not 'openvpn-sg'."
  }

  assert {
    condition     = scaleway_instance_server.vpn.type == var.instance_type
    error_message = "Instance type is different from requested."
  }

  assert {
    condition     = scaleway_instance_server.vpn.zone == var.scaleway_zone
    error_message = "Server zone does not match."
  }

  assert {
    condition = length([
      for r in scaleway_instance_security_group.vpn.inbound_rule :
      r if (r.port == var.vpn_port && upper(r.protocol) == "UDP")
    ]) == 1
    error_message = "UDP VPN port rule is missing on Security Group."
  }

  assert {
    condition = length([
      for r in scaleway_instance_security_group.vpn.inbound_rule :
      r if (r.port == var.ssh_port && upper(r.protocol) == "TCP")
    ]) == 1
    error_message = "TCP SSH port rule is missing on Security Group."
  }
  
  assert {
    condition     = scaleway_instance_ip.public.address != ""
    error_message = "Public IP address was not allocated."
  }

  assert {
    condition     = scaleway_instance_server.vpn.zone == var.scaleway_zone
    error_message = "Server zone mismatch after apply."
  }

  assert {
    condition     = scaleway_instance_server.vpn.ip_id == scaleway_instance_ip.public.id
    error_message = "Server is not attached to the expected public IP resource."
  }
}