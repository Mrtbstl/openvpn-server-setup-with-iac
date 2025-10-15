# outputs.tf

output "server_public_ip" {
  value       = scaleway_instance_ip.public.address
  description = "OpenVPN server public IP address"
}

output "ssh_connection" {
  value       = "ssh -p ${var.ssh_port} ${var.ssh_user}@${scaleway_instance_ip.public.address}"
  description = "SSH connection command"
}

output "client_config_path" {
  value       = "${path.module}/clients/"
  description = "Path to client configuration files"
}

output "vpn_port" {
  value       = var.vpn_port
  description = "OpenVPN port"
}

output "client_names" {
  value       = var.client_names
  description = "List of generated client configurations"
}