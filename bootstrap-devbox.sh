#!/bin/bash
# Script to create a devbox development environment on Ubuntu

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

if [ ! -f ~/.config/github.pat ]; then
  echo "Error: ~/.config/github.pat not found."
  echo ""
  echo "To create a GitHub fine-grained personal access token:"
  echo "  1. Go to https://github.com/settings/personal-access-tokens/new"
  echo "  2. Set a name, resource owner (kuura-health organization) and expiration"
  echo "  3. Repository access: select 'All repositories' (or specific ones if preferred)"
  echo "  4. Under 'Repository permissions', enable:"
  echo "     - Contents: Read and write"
  echo "     - Pull requests: Read and write"
  echo "     - Issues: Read and write"
  echo "     - Metadata: Read-only (selected automatically)"
  echo "  5. Click 'Generate token' and copy the token"
  echo "  6. Save it to ~/.config/github.pat:"
  echo "     mkdir -p ~/.config && echo 'github_pat_...' > ~/.config/github.pat && chmod 600 ~/.config/github.pat"
  exit 1
fi

bash "$SCRIPT_DIR/bootstrap-common.sh" || exit 1

# Proactively handle out-of-memory situations. Not systemd-oomd: it only
# watches user@.service cgroups, and dev work runs under session-*.scope.
sudo apt install -y earlyoom
# MainThread is Node's own thread name, so it matches every VS Code language server.
sudo tee /etc/default/earlyoom >/dev/null <<'EOF'
EARLYOOM_ARGS="-r 3600 -m 15 -s 15 --avoid ^(sshd|mosh-server|herdr|claude|systemd|init|dockerd|containerd)$ --prefer ^(MainThread|chrome|headless_shell|next-server|node)$"
EOF
sudo systemctl restart earlyoom

# Authenticate GitHub CLI using the PAT
gh auth login --with-token < ~/.config/github.pat

# Set GitHub CLI to use SSH when cloning repositories
gh config set git_protocol ssh --host github.com

# Add 8 GB swap file to avoid out of memory errors when running multiple applications
sudo fallocate -l 8G /swapfile
sudo chmod 600 /swapfile
sudo mkswap /swapfile
sudo swapon /swapfile
grep -q '^/swapfile ' /etc/fstab || echo '/swapfile none swap sw 0 0' | sudo tee -a /etc/fstab

# Set swappiness to 10 to reduce swap usage and improve performance
sudo sysctl vm.swappiness=10
echo 'vm.swappiness=10' | sudo tee /etc/sysctl.d/99-swappiness.conf

# Give Claude Code a browser (see script for the nvm/PATH caveats)
bash "$SCRIPT_DIR/install-playwright-mcp.sh"
