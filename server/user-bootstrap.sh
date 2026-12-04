#!/bin/bash

cd ~

ssh-keygen -t rsa -b 4096

cat ~/.ssh/id_rsa.pub
read -n 1 -s -r -p "Press any key to continue when you have added id_rsa.pub to Github (not mandatory)"

# Create authorized_keys file so root can add public key to it
touch ~/.ssh/authorized_keys

# Install dotfiles to customize shell
git clone git@github.com:samuliasmala/dotfiles.git .dotfiles
echo 'nyyyyyyyyy' | .dotfiles/bootstrap.sh

# Install nvm
wget -qO- https://raw.githubusercontent.com/nvm-sh/nvm/v0.39.7/install.sh | bash
export NVM_DIR="$HOME/.nvm"
[ -s "$NVM_DIR/nvm.sh" ] && . "$NVM_DIR/nvm.sh" # This loads nvm

ln -s /opt/www
