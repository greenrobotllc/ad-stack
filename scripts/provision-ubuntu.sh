#!/usr/bin/env bash
# One-time hardening + Docker install for a fresh Ubuntu 24.04 VPS (e.g. an SSD Nodes KVM).
# Run as root:  curl -fsSL …/provision-ubuntu.sh | bash -s -- <deploy-user> "<ssh public key>"
#   or copy it over and:  sudo bash provision-ubuntu.sh deploy "$(cat ~/.ssh/id_ed25519.pub)"
set -euo pipefail

DEPLOY_USER="${1:?usage: provision-ubuntu.sh DEPLOY_USER SSH_PUBLIC_KEY}"
PUBKEY="${2:?pass the SSH public key of the deploy user}"

export DEBIAN_FRONTEND=noninteractive
apt-get update
apt-get -y upgrade
apt-get -y install ca-certificates curl gnupg ufw fail2ban unattended-upgrades git rclone

# Security updates install themselves.
dpkg-reconfigure -f noninteractive unattended-upgrades

# Docker Engine from Docker's own repository.
install -m 0755 -d /etc/apt/keyrings
curl -fsSL https://download.docker.com/linux/ubuntu/gpg -o /etc/apt/keyrings/docker.asc
chmod a+r /etc/apt/keyrings/docker.asc
echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.asc] https://download.docker.com/linux/ubuntu $(. /etc/os-release && echo "$VERSION_CODENAME") stable" \
  > /etc/apt/sources.list.d/docker.list
apt-get update
apt-get -y install docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
cat > /etc/docker/daemon.json <<'JSON'
{ "log-driver": "json-file", "log-opts": { "max-size": "20m", "max-file": "5" }, "live-restore": true }
JSON
systemctl restart docker

# Deploy user with key-only SSH.
id "$DEPLOY_USER" >/dev/null 2>&1 || adduser --disabled-password --gecos "" "$DEPLOY_USER"
usermod -aG docker,sudo "$DEPLOY_USER"
install -d -m 700 -o "$DEPLOY_USER" -g "$DEPLOY_USER" "/home/$DEPLOY_USER/.ssh"
echo "$PUBKEY" > "/home/$DEPLOY_USER/.ssh/authorized_keys"
chown "$DEPLOY_USER:$DEPLOY_USER" "/home/$DEPLOY_USER/.ssh/authorized_keys"
chmod 600 "/home/$DEPLOY_USER/.ssh/authorized_keys"
echo "$DEPLOY_USER ALL=(ALL) NOPASSWD:ALL" > "/etc/sudoers.d/90-$DEPLOY_USER"

cat > /etc/ssh/sshd_config.d/90-hardening.conf <<'SSH'
PermitRootLogin no
PasswordAuthentication no
KbdInteractiveAuthentication no
MaxAuthTries 3
SSH
systemctl reload ssh

# Firewall: SSH, HTTP, HTTPS (+ HTTP/3). Docker-published ports are only Caddy's.
ufw default deny incoming
ufw default allow outgoing
ufw allow OpenSSH
ufw allow 80/tcp
ufw allow 443/tcp
ufw allow 443/udp
ufw --force enable
systemctl enable --now fail2ban

# 2 GB swap so a composer/npm build never OOM-kills MySQL on the smallest plan.
if ! swapon --show | grep -q /swapfile; then
  fallocate -l 2G /swapfile && chmod 600 /swapfile && mkswap /swapfile && swapon /swapfile
  echo '/swapfile none swap sw 0 0' >> /etc/fstab
fi

echo "Done. Log in as $DEPLOY_USER, clone adserver, adnetwork and ad-stack side by side, then run ad-stack/scripts/deploy.sh."
