#!/usr/bin/env bats

load "${BATS_LIB_PATH}/bats-support/load"
load "${BATS_LIB_PATH}/bats-assert/load"

# Setup: Get IP address
setup() {
  export VPN_IP=$(jq -r '.server_public_ip.value' outputs.json)
  export SSH_KEY=${SSH_KEY:-/tmp/ssh_key}
  echo "# Testing VPN Server: $VPN_IP" >&3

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

# Test 4: Client configs exist as artifacts
@test "Client configs downloaded" {
  [ -d "clients" ]
  [ "$(ls -A clients/*.ovpn 2>/dev/null | wc -l)" -gt 0 ]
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