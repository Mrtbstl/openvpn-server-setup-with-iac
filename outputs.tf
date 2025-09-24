# outputs.tf

output "server_ip_address" {
  value = scaleway_instance_ip.public.address
}