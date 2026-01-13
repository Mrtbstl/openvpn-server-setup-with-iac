#main.tf

terraform {
  required_version = ">= 1.6.0"

  required_providers {
    scaleway = {
      source  = "scaleway/scaleway"
      version = "~> 2.30"
    }
  }
}

provider "scaleway" {
  access_key      = var.access_key
  secret_key      = var.secret_key
  organization_id = var.organization_id
  project_id      = var.project_id
  zone            = var.scaleway_zone
  region          = regex("^[a-z]{2}-[a-z]{3}", var.scaleway_zone)
}

resource "scaleway_instance_ip" "public" {
  zone = var.scaleway_zone
}

resource "scaleway_instance_security_group" "vpn" {
  name                    = "openvpn-sg"
  zone                    = var.scaleway_zone
  inbound_default_policy  = "drop"
  outbound_default_policy = "accept"

  inbound_rule {
    action   = "accept"
    protocol = "TCP"
    port     = var.ssh_port
  }

  inbound_rule {
    action   = "accept"
    protocol = "UDP"
    port     = var.vpn_port
  }
}

resource "scaleway_instance_server" "vpn" {
  name              = "openvpn-server"
  zone              = var.scaleway_zone
  type              = var.instance_type
  image             = var.instance_image
  ip_id             = scaleway_instance_ip.public.id
  security_group_id = scaleway_instance_security_group.vpn.id
  tags              = ["vpn", "terraform"]

  user_data = {
    cloud-init = templatefile("${path.module}/cloud-init.yaml", {
      vpn_port     = var.vpn_port
      client_names = join(" ", var.client_names)
      server_name  = var.server_name
      ssh_key      = var.ssh_public_key
    })
  }
}

resource "null_resource" "wait_and_fetch_clients" {
  triggers = {
    server_id = scaleway_instance_server.vpn.id
    clients   = join(",", var.client_names)
  }

  provisioner "local-exec" {
    command = <<-EOT
      echo "Waiting for server to be ready..."
      
      # Wait until the SSH is ready (max 1 min)
      max_attempts=12
      attempt=0
      while [ $attempt -lt $max_attempts ]; do
        if ssh -o ConnectTimeout=2 -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null \
            -i ${pathexpand(var.ssh_private_key_path)} -p ${var.ssh_port} \
            ${var.ssh_user}@${scaleway_instance_ip.public.address} "echo 'SSH ready'" 2>/dev/null; then
          echo "SSH connection established"
          break
        fi
        sleep 5
        attempt=$((attempt + 1))
      done
      
      if [ $attempt -eq $max_attempts ]; then
        echo "Failed to establish SSH connection after 60 seconds"
        exit 1
      fi
      
      # Wait for Cloud-init to finish and docker to pull image(max 3 min)
      wait_limit=180
      elapsed=0
      while [ $elapsed -lt $wait_limit ]; do
        #CHECK WITH FILE
        if ssh -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null \
            -i ${pathexpand(var.ssh_private_key_path)} -p ${var.ssh_port} \
            ${var.ssh_user}@${scaleway_instance_ip.public.address} \
            "test -f /var/lib/cloud/instance/boot-finished" 2>/dev/null; then
            echo "Cloud-init completed successfully"
            break
        fi

        echo "File non-existent"
      
        #CHECK WITH STATUS
        status=$(ssh -o ConnectTimeout=2 -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null \
          -i ${pathexpand(var.ssh_private_key_path)} -p ${var.ssh_port} \
          ${var.ssh_user}@${scaleway_instance_ip.public.address} \
          "cloud-init status 2>/dev/null || echo 'running' " 2>/dev/null)
        
        if [ "$status" = "done" ]; then
          echo "Cloud-init status: done"
          sleep 2 #AI reccomendation:Small buffer for files to be written
          break
        elif [ "$status" = "error" ]; then
          echo "Cloud-init failed"
          exit 1
        fi

        echo "Cloud-init $status ($elapsed seconds elapsed)"
        sleep 3
        elapsed=$((elapsed + 3))
      done

      if [ $elapsed -ge $wait_limit ]; then
        echo "Timeout waiting for cloud-init after \$wait_limit seconds"
        exit 1
      fi

      echo "Waiting for Docker container to be ready..."
      container_wait=30
      elapsed=0

      while [ $elapsed -lt $container_wait ]; do
        if ssh -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null \
            -i ${pathexpand(var.ssh_private_key_path)} -p ${var.ssh_port} \
            ${var.ssh_user}@${scaleway_instance_ip.public.address} \
            "docker ps --filter name=openvpn --filter status=running --format '{{.Names}}' 2>/dev/null | grep -q openvpn"; then
            echo "Container is running"
            break
        fi
        echo "Waiting for container... ($elapsed seconds)"
        sleep 5
        elapsed=$((elapsed + 5))
      done

      if [ $elapsed -ge $container_wait ]; then
        echo "Warning: Container didn't start after 30s but continuing"
      fi

      # AI recommended buffer for container warmup
      echo "Giving container time to initialize"
      sleep 10

      # Download client files
      echo "Fetching client configurations..."
      mkdir -p ${path.module}/clients
      
      for client in ${join(" ", var.client_names)}; do
        scp -P ${var.ssh_port} -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null \
            -i ${pathexpand(var.ssh_private_key_path)} \
            ${var.ssh_user}@${scaleway_instance_ip.public.address}:/root/clients/$client.ovpn \
            ${path.module}/clients/$client.ovpn 2>/dev/null && echo "Downloaded: $client.ovpn" || echo "Failed: $client.ovpn"
      done
      
      echo "Client configurations saved to: ${path.module}/clients/"
    EOT

    interpreter = ["bash", "-c"]
  }

  depends_on = [scaleway_instance_server.vpn]
}