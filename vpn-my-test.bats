#!/usr/bin/env bats

# Setup: Get IP address
setup() {
  export VPN_IP=$(tofu output -raw server_public_ip 2>/dev/null || terraform output -raw server_public_ip 2>/dev/null)
  export SSH_KEY="$HOME/.ssh/id_rsa"
  [ -f "$HOME/.ssh/id_ed25519" ] && export SSH_KEY="$HOME/.ssh/id_ed25519"
}

# Test 1: Does server exists?
@test "Server IP exists" {
  [ -n "$VPN_IP" ]
}

# Test 2: Is SSH port open?
@test "SSH port is open" {
  run timeout 3 bash -c "echo > /dev/tcp/$VPN_IP/22"
  [ "$status" -eq 0 ]
}

# Test 3: Is OpenVPN port open?
@test "OpenVPN port is open" {
  run timeout 3 nc -u -z "$VPN_IP" 1194
  [ "$status" -ne 124 ]
}

# Test 4: Does client configs exist in local?
@test "Client configs exist locally" {
  [ -d "clients" ]
  
  run bash -c "ls clients/*.ovpn 2>/dev/null | wc -l"
  [ "$output" -gt 0 ]
}

# Test 5: OpenVPN control with SSH
@test "OpenVPN is running on server" {
  result=$(ssh -o ConnectTimeout=5 \
      -o StrictHostKeyChecking=no \
      -o UserKnownHostsFile=/dev/null \
      -o LogLevel=ERROR \
      -i "$SSH_KEY" \
      root@"$VPN_IP" \
      "systemctl is-active openvpn-server@server" 2>/dev/null | tail -n1)
  
  [ "$result" = "active" ]
}