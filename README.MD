<!-- Space: PE -->
<!-- Parent: How-to articles -->
<!-- Parent: Scratch Pads -->
<!-- Parent: Mert's Scratch Pad -->
<!-- Content-Appearance: fixed -->
<!-- Emoji: 🛹 -->
# OpenVPN Server on Scaleway with OpenTofu (IaC)

This project provisions an OpenVPN server on the Scaleway cloud platform using OpenTofu. It’s a beginner Infrastructure as Code (IaC) project that automates server creation, configuration, and testing.

## 📋 Features
**OpenTofu**: Manages all cloud resources (server, IP, security group).

**Cloud-Init**: Bootstraps the server on its first boot to install OpenVPN, Easy-RSA, and UFW (firewall).

**local-exec**: Automatically fetches the generated .ovpn client configuration files to your local machine.

**Bats-Core**: Runs automated tests to verify the deployment was successful.

---

## 🏗️ How it Works (The Flow)

When you run tofu apply, OpenTofu reads main.tf.

It communicates with the Scaleway API to create three main resources:
* scaleway_instance_ip: A public IP address.
* scaleway_instance_security_group: A firewall that allows SSH (port 22) and OpenVPN (port 1194/UDP).
* scaleway_instance_server: The virtual machine.

The server is provisioned with the cloud-init.yaml configuration via the user_data property.

As the server boots, cloud-init executes:
* It installs openvpn, easy-rsa, ufw, and other packages.
* It runs the /root/setup-vpn.sh script, which:
* Generates a new Certificate Authority (PKI).
* Builds the server and client certificates.
* Configures the UFW firewall and enables NAT (IP forwarding).
* Starts the OpenVPN service.
* Saves the client .ovpn configuration files to /root/clients/ on the server.

Simultaneously, on your local machine, the null_resource.wait_and_fetch_clients is triggered.

Its local-exec provisioner:
* Waits for the server’s SSH port to become available.
* Waits for cloud-init to signal it has finished (by checking for the /var/lib/cloud/instance/boot-finished file).
* Uses scp to download the .ovpn files from the server’s /root/clients/ directory to your local ./clients/ directory.

Once complete, OpenTofu displays the server’s public IP and other outputs.

---

## 🔧 Setup and Usage

### Prerequisites
* OpenTofu (or Terraform v1.6.0+).
* A Scaleway Account.
* access_key
* secret_key
* project_id
* organization_id
* bats-core (for running tests).
* An SSH key pair (e.g., ~/.ssh/id_rsa & ~/.ssh/id_rsa.pub). You must add your public key to your Scaleway project.

---

### Configuration

Create a file named terraform.tfvars in the root of the project and add your Scaleway credentials:
```hcl
# terraform.tfvars
access_key      = "SCWXXXXXXXXXXXXXXXXX"
secret_key      = "xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx"
project_id      = "xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx"
organization_id = "xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx"

# Optional: If your SSH key is not at the default path
# ssh_private_key_path = "~/.ssh/my_scaleway_key"

# Optional: Change the client names
# client_names = ["laptop", "phone"]
```

---

### Deployment

Initialize OpenTofu: (This downloads the Scaleway provider)
```bash
tofu init
```
Deploy the Infrastructure:
```bash
tofu apply
```
OpenTofu will show you a plan. Type yes to approve it.

Connect to the VPN: After the apply command finishes, you will find your client configuration files in the clients/ directory (e.g., clients/client1.ovpn).

Destroy the Infrastructure:
```bash
tofu destroy
```
Type yes to confirm.

---

## 🧪 Testing with Bats-Core

To run the tests, first deploy your infrastructure (tofu apply), then run:
```bash
# Make sure you have the helper modules (support, assert, file)
git submodule add https://github.com/bats-core/bats-support.git test/test_helper/bats-support
git submodule add https://github.com/bats-core/bats-assert.git test/test_helper/bats-assert
git submodule add https://github.com/bats-core/bats-file.git test/test_helper/bats-file

# Run the test suite
bats vpn-my-test.bats
```

---

### Understanding the Bats Commands

**Example: Testing if the SSH port is open**

With Bats:
```bash
@test "SSH port is open" {
  run timeout 3 bash -c "echo > /dev/tcp/$VPN_IP/22"
  assert_success
}
```
Without Bats (Plain Bash):
```bash
echo "Test: SSH port is open"
timeout 3 bash -c "echo > /dev/tcp/$VPN_IP/22"
status=$?

if [ $status -ne 0 ]; then
  echo "Failure: SSH port 22 is not open (Status: $status)"
  exit 1
fi
echo "Success: SSH port is open"
```

---

**Example: Checking if the IP variable exists**

With Bats:
```bash
@test "Server IP exists" {
  assert_not_equal "$VPN_IP" ""
}
```
Without Bats (Plain Bash):
```bash
echo "Test: Server IP exists"
if [ -z "$VPN_IP" ]; then
  echo "Failure: $VPN_IP is empty!"
  exit 1
fi
echo "Success: Server IP is $VPN_IP"
```

---

**Example: Checking for local client files**

With Bats:
```bash
@test "Client configs exist locally" {
  assert_dir_exists "clients"
  assert_file_exists clients/client1.ovpn
}
```
Without Bats (Plain Bash):
```bash
echo "Test: Client configs exist locally"
if [ ! -d "clients" ]; then
  echo "Failure: 'clients' directory not found!"
  exit 1
fi

if [ ! -f "clients/client1.ovpn" ]; then
  echo "Failure: 'clients/client1.ovpn' file not found!"
  exit 1
fi
echo "Success: Client files are present"
```

---

**Example: Checking if the OpenVPN service is “active”**

With Bats:
```bash
@test "OpenVPN is running on server" {
  run ssh -o ... root@"$VPN_IP" \
      "systemctl is-active --no-pager openvpn-server@server"

  assert_success
  assert_output --partial "active"
}
```
Without Bats (Plain Bash):
```bash
echo "Test: OpenVPN is running on server"
output=$(ssh -o ... root@"$VPN_IP" \
         "systemctl is-active --no-pager openvpn-server@server")
status=$?

if [ $status -ne 0 ]; then
  echo "Failure: SSH command failed (Status: $status)"
  exit 1
fi

# Check if the output contains the word "active"
if ! echo "$output" | grep -q "active"; then
  echo "Failure: Service not 'active'. Output was: $output"
  exit 1
fi
echo "Success: OpenVPN service is active"
```