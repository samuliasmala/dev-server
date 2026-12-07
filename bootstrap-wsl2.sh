#!/bin/bash
# Script to create development environment in WSL2 Ubuntu

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Append rather than overwrite: Ubuntu's image ships wsl.conf with systemd and default user settings
if ! grep -q '^\[automount\]' /etc/wsl.conf 2>/dev/null; then
    sudo tee -a /etc/wsl.conf >/dev/null <<EOF

[automount]
# https://github.com/microsoft/WSL/issues/4778
# fmask cannot be 111 because then code and explorer.exe wouldn't work from WSL
options = "metadata,umask=002,fmask=011"
EOF
fi
if ! grep -q '^\[boot\]' /etc/wsl.conf; then
    sudo tee -a /etc/wsl.conf >/dev/null <<EOF

[boot]
systemd=true
EOF
fi

# The bootstrap manages services with systemctl, and wsl.conf changes apply only after a restart
if [ "$(ps -p 1 -o comm=)" != "systemd" ]; then
    echo "systemd is not running. Run 'wsl --shutdown' in PowerShell, reopen Ubuntu and run this script again."
    exit 1
fi

bash "$SCRIPT_DIR/bootstrap-common.sh" || exit 1

# wslu (wslview) is no longer packaged; explorer.exe opens URLs in the default Windows browser
grep -q '^export BROWSER=' ~/.bashrc || cat >> ~/.bashrc <<"EOF"

# Open links in the default Windows browser
export BROWSER=explorer.exe
EOF

echo "Run 'wsl --shutdown' in PowerShell and reopen Ubuntu to apply the wsl.conf mount options, new PATH and docker group"
