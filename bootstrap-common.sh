#!/bin/bash
# Usage: bootstrap-common.sh [--no-db] [--no-docker]

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/bootstrap-flags.sh"

# Check that .ssh folder exists
if [ ! -e $HOME/.ssh/id_ed25519 ]; then
    echo "SSH key not found from $HOME/.ssh/id_ed25519. Please create SSH key pair and add the public key to Github before running this script."
    echo "ssh-keygen -t ed25519 -f ~/.ssh/id_ed25519 -C \"$USER@$HOSTNAME\""
    exit 1
fi

# Check that git connection works
ssh -T git@github.com 2>&1 | grep -q "successfully authenticated"
if [ $? -ne 0 ]; then
    echo "GitHub SSH connection failed. Please add your public key to GitHub before running this script:"
    echo "https://github.com/settings/keys"
    exit 1
fi

bash "$SCRIPT_DIR/bootstrap-system.sh" "$@"

# Move to home directory, required at least to install dotfiles
cd

# Install Oh my tmux (before dotfiles, whose --tmux task appends to its tmux.conf.local)
# Download to a file (not piped) so the installer skips its "review?" prompt.
TMUX_INSTALLER=$(mktemp)
curl -fsSL "https://github.com/gpakosz/.tmux/raw/refs/heads/master/install.sh" -o "$TMUX_INSTALLER"
bash "$TMUX_INSTALLER"
rm -f "$TMUX_INSTALLER"

# Install dotfiles to customize shell
[ -d dotfiles ] || git clone git@github.com:samuliasmala/dotfiles.git dotfiles
./dotfiles/install.sh --all

# Source .profile to set ~/.local/bin in PATH
source ~/.profile

# Install tealdeer (tldr client) from upstream binary release.
# Ubuntu's tldr-hs and tealdeer 1.6 hardcode a dead archive URL; 1.8+ uses the working one.
TEALDEER_VERSION=v1.8.1
mkdir -p ~/.local/bin
curl -fsSL -o ~/.local/bin/tldr "https://github.com/tealdeer-rs/tealdeer/releases/download/${TEALDEER_VERSION}/tealdeer-linux-x86_64-musl"
chmod +x ~/.local/bin/tldr

# Install nvm
wget -qO- https://raw.githubusercontent.com/nvm-sh/nvm/v0.40.4/install.sh | bash
export NVM_DIR="$HOME/.nvm"
[ -s "$NVM_DIR/nvm.sh" ] && . "$NVM_DIR/nvm.sh" # This loads nvm

# Set Node default global packages which are installed with nvm install
echo "pm2" > $NVM_DIR/default-packages

# Install Node 24 and default packages
nvm install --no-progress 24

# Install pnpm and add completions.
# `install -g` pins/pre-downloads pnpm as the global default; `enable` creates the
# `pnpm` shim on PATH (install -g alone does NOT, so pnpm would be "command not found").
corepack install -g pnpm@latest
corepack enable pnpm
mkdir -p ~/.local/scripts/
pnpm completion bash > ~/.local/scripts/completion-for-pnpm.bash
echo "
# pnpm autocomplete
source ~/.local/scripts/completion-for-pnpm.bash
# pnpm autocomplete for pn alias
complete -o default -F _pnpm_completion pn" >> ~/.bashrc

# Install Bun
curl -fsSL https://bun.sh/install | bash

# Install uv
curl -LsSf https://astral.sh/uv/install.sh | sh

# Install SQL Server tools: sqlpackage (dacpac deploys) and go-sqlcmd
dotnet tool install -g microsoft.sqlpackage
curl -fsSL https://github.com/microsoft/go-sqlcmd/releases/latest/download/sqlcmd-linux-amd64.tar.bz2 | tar -xj -C ~/.local/bin sqlcmd

if [ "$INSTALL_DB" -eq 1 ]; then
  # Configure Postgresql
  # Create Postgres database and user
  sudo -u postgres createuser -s $USER
  sudo -u postgres psql -c "CREATE DATABASE $USER WITH ENCODING 'UTF8';"
  sudo -u postgres psql -c "ALTER USER $USER WITH ENCRYPTED PASSWORD 'pswd';"
  # Enable passwordless access
  echo "localhost:5432:*:$USER:pswd" > ~/.pgpass && chmod 0600 ~/.pgpass

  # Configure MySQL
  sudo mysql -u root --execute="CREATE USER '$USER'@'localhost' IDENTIFIED BY 'pswd';"
  sudo mysql -u root --execute="CREATE DATABASE $USER;"
  sudo mysql -u root --execute="GRANT ALL PRIVILEGES ON * . * TO '$USER'@'localhost';"
  sudo mysql -u root --execute="FLUSH PRIVILEGES;"
  # Enable passwordless access
  echo "[client]
user = $USER
password = pswd" > ~/.my.cnf && chmod 0600 ~/.my.cnf

  # APP SPECIFIC SETTINGS
  # Kuura
  sudo -u postgres createuser -s kuura
  sudo -u postgres psql -c "ALTER USER kuura WITH ENCRYPTED PASSWORD 'kuurataan_kunnolla';"
  echo "localhost:5432:*:kuura:kuurataan_kunnolla" >> ~/.pgpass

  # Restart Postgres to apply config changes
  sudo service postgresql restart
fi

if [ "$INSTALL_DOCKER" -eq 1 ]; then
  sudo usermod -aG docker $USER
  # Install Docker completions (bash-completion package is required)
  mkdir -p ~/.local/share/bash-completion/completions
  docker completion bash > ~/.local/share/bash-completion/completions/docker
fi

# Install Claude Code
curl -fsSL https://claude.ai/install.sh | bash

# Install Codex
curl -fsSL https://chatgpt.com/codex/install.sh | sh

# Print instructions
echo "Run '. .profile' to source .profile (which sources .bashrc etc.) to enable nvm, node and npm. Alternatively start new shell session"
echo "Next:
- Connect to Tailscale: sudo tailscale up
- Login to GitHub CLI: gh auth login
- Login to Claude Code: claude login
- Login to Codex: codex login"
if [ "$INSTALL_DOCKER" -eq 1 ]; then
  echo "- Login to Docker: docker login"
fi
