#!/bin/bash
# System-level setup. Needs sudo but no user account, SSH key or GitHub access,
# so cloud-init can run it as root on first boot (see cloud-init.yaml).
# Safe to re-run: bootstrap-common.sh calls it again on every run.

# cloud-init has no TTY, and sudo's env_reset drops an exported DEBIAN_FRONTEND
apt_get() { sudo env DEBIAN_FRONTEND=noninteractive apt-get "$@"; }

# Upgrade system
apt_get update
apt_get upgrade -y

# Disable root login and password authentication for better security.
sudo sed -i 's/^#\?PermitRootLogin.*/PermitRootLogin no/' /etc/ssh/sshd_config
sudo sed -i 's/^#\?PasswordAuthentication.*/PasswordAuthentication no/' /etc/ssh/sshd_config
sudo systemctl restart ssh

# Add misc packages
apt_get install -y zip unzip build-essential ufw tmux mosh net-tools fzf jq fail2ban pandoc poppler-utils smem

# Configure firewall
sudo ufw default deny incoming
sudo ufw default allow outgoing
# Allow SSH
sudo ufw allow 22/tcp
# Allow Mosh
sudo ufw allow 60000:61000/udp
sudo yes | sudo ufw enable

# Set timezone to Helsinki
echo "Europe/Helsinki" | sudo tee /etc/timezone
sudo ln -sf /usr/share/zoneinfo/Europe/Helsinki /etc/localtime

# A VM whose host sleeps wakes up with its clock behind by the sleep time, and
# Ubuntu's chrony steps the clock only on its first updates (makestep 1 3)
if [ -d /etc/chrony/conf.d ]; then
	echo "makestep 1 -1" | sudo tee /etc/chrony/conf.d/vm-step.conf
	sudo systemctl restart chrony
	# chrony polls up to every 17 min, so check all sources each minute to catch the jump soon after wake
	sudo tee /etc/systemd/system/chrony-burst.service > /dev/null <<'EOF'
[Unit]
Description=Measure all NTP sources now to catch clock jumps after host sleep
After=chrony.service
Requisite=chrony.service

[Service]
Type=oneshot
ExecStart=/usr/bin/chronyc burst 4/4
EOF
	sudo tee /etc/systemd/system/chrony-burst.timer > /dev/null <<'EOF'
[Unit]
Description=Measure all NTP sources every minute

[Timer]
OnBootSec=1min
OnUnitActiveSec=1min
AccuracySec=5s

[Install]
WantedBy=timers.target
EOF
	sudo systemctl daemon-reload
	sudo systemctl enable --now chrony-burst.timer
fi

# Disable bash bell
sudo sed -i 's/# set bell-style none/set bell-style none/' /etc/inputrc

# Locale generation has to be done before postgresql installation, or it should be restarted:
# service postgresql restart
sudo locale-gen fi_FI.UTF-8 en_US.UTF-8

# Set max_user_watches higher to avoid "Error: ENOSPC: System limit for number of file watchers reached" when using Gulp
echo fs.inotify.max_user_watches=524288 | sudo tee /etc/sysctl.d/60-inotify.conf && sudo sysctl --system

# Use Python3 as default Python
sudo ln -sf /usr/bin/python3 /usr/bin/python

# DATABASES
# Unversioned: Ubuntu 24.04 ships PostgreSQL 16, 26.04 ships 18
apt_get install -y postgresql postgresql-contrib redis mysql-server
PG_MAJOR=$(ls /usr/lib/postgresql | sort -n | tail -1)
apt_get install -y "postgresql-$PG_MAJOR-pgvector"

# Install Docker (get.docker.com warns and sleeps 20 s when it is already installed)
command -v docker >/dev/null || curl https://get.docker.com | bash

# Install GitHub CLI
sudo mkdir -p -m 755 /etc/apt/keyrings \
	&& out=$(mktemp) && wget -nv -O$out https://cli.github.com/packages/githubcli-archive-keyring.gpg \
	&& cat $out | sudo tee /etc/apt/keyrings/githubcli-archive-keyring.gpg > /dev/null \
	&& sudo chmod go+r /etc/apt/keyrings/githubcli-archive-keyring.gpg \
	&& sudo mkdir -p -m 755 /etc/apt/sources.list.d \
	&& echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/githubcli-archive-keyring.gpg] https://cli.github.com/packages stable main" | sudo tee /etc/apt/sources.list.d/github-cli.list > /dev/null \
	&& apt_get update \
	&& apt_get install gh -y

# Install glow (markdown renderer) from the Charm apt repository
sudo mkdir -p -m 755 /etc/apt/keyrings
curl -fsSL https://repo.charm.sh/apt/gpg.key | sudo gpg --dearmor --yes -o /etc/apt/keyrings/charm.gpg
sudo chmod go+r /etc/apt/keyrings/charm.gpg
echo "deb [signed-by=/etc/apt/keyrings/charm.gpg] https://repo.charm.sh/apt/ * *" | sudo tee /etc/apt/sources.list.d/charm.list > /dev/null
apt_get update && apt_get install -y glow

# Install Tailscale
command -v tailscale >/dev/null || curl -fsSL https://tailscale.com/install.sh | sh
