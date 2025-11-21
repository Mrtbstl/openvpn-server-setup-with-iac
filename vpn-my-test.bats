#!/usr/bin/env bats

load 'test/test_helper/bats-support/load'
load 'test/test_helper/bats-assert/load'
load 'test/test_helper/bats-file/load'

# Setup: Get IP address
setup() {
  export VPN_IP=$(tofu output -raw server_public_ip 2>/dev/null || terraform output -raw server_public_ip 2>/dev/null)
  export SSH_KEY="$HOME/.ssh/id_rsa"
  [ -f "$HOME/.ssh/id_ed25519" ] && export SSH_KEY="$HOME/.ssh/id_ed25519"
}

# Test 1: Does server exists?
@test "Server IP exists" {
  assert_not_equal "$VPN_IP" ""
}

# Test 2: Is SSH port open?
@test "SSH port is open" {
  run timeout 3 bash -c "echo > /dev/tcp/$VPN_IP/22"
  assert_success
}

# Test 3: Is OpenVPN port open?
@test "OpenVPN port is open" {
  run timeout 3 nc -u -z "$VPN_IP" 1194
  [ "$status" -ne 124 ]
}

# Test 4: Does client configs exist in local?
@test "Client configs exist locally" {
  assert_dir_exists "clients"
  
  assert_file_exists clients/client1.ovpn
  assert_file_exists clients/client2.ovpn
}

# Test 5: Does Docker daemon is running?
@test "Docker daemon is running" {
  run ssh -o ConnectTimeout=5 \
      -o StrictHostKeyChecking=no \
      -o UserKnownHostsFile=/dev/null \
      -o LogLevel=ERROR \
      -i "$SSH_KEY" \
      root@"$VPN_IP" \
      "systemctl is-active docker"

  assert_success
  assert_output "active"
}

# Test 6: Does OpenVPN container exists and is it running?
@test "OpenVPN container is running" {
  run ssh -o ConnectTimeout=5 \
      -o StrictHostKeyChecking=no \
      -o UserKnownHostsFile=/dev/null \
      -o LogLevel=ERROR \
      -i "$SSH_KEY" \
      root@"$VPN_IP" \
      "docker ps --filter name=openvpn --format '{{.Status}}'"

  assert_success
  assert_output --partial "Up"
}

# Test 7: Check if OpenVPN daemon is running in container
@test "OpenVPN is running on server" {
  run ssh -o ConnectTimeout=5 \
      -o StrictHostKeyChecking=no \
      -o UserKnownHostsFile=/dev/null \
      -o LogLevel=ERROR \
      -i "$SSH_KEY" \
      root@"$VPN_IP" \
      "docker exec openvpn pgrep openvpn"

  assert_success
}