#!/bin/bash
# Optional packages not installed by default

# Install Pypy (faster Python interpreter)
sudo apt install -y pypy3

# Install Google Cloud CLI
sudo mkdir -p -m 755 /etc/apt/keyrings
curl -fsSL https://packages.cloud.google.com/apt/doc/apt-key.gpg \
	| sudo gpg --dearmor --yes -o /etc/apt/keyrings/cloud.google.gpg
sudo chmod go+r /etc/apt/keyrings/cloud.google.gpg
echo "deb [signed-by=/etc/apt/keyrings/cloud.google.gpg] https://packages.cloud.google.com/apt cloud-sdk main" | sudo tee /etc/apt/sources.list.d/google-cloud-sdk.list
sudo apt update && sudo apt install -y google-cloud-cli

# Install Azure CLI
# Add the Microsoft package signing key:
sudo mkdir -p -m 755 /etc/apt/keyrings
curl -sLS https://packages.microsoft.com/keys/microsoft.asc \
	| sudo gpg --dearmor --yes -o /etc/apt/keyrings/microsoft.gpg
sudo chmod go+r /etc/apt/keyrings/microsoft.gpg
# Add the azure-cli repo (deb822 format, as documented by Microsoft):
echo "Types: deb
URIs: https://packages.microsoft.com/repos/azure-cli/
Suites: $(lsb_release -cs)
Components: main
Architectures: $(dpkg --print-architecture)
Signed-by: /etc/apt/keyrings/microsoft.gpg" | sudo tee /etc/apt/sources.list.d/azure-cli.sources
sudo apt update && sudo apt install -y azure-cli
# Bash completion ships with the package at /etc/bash_completion.d/azure-cli

# Print instructions how to login to cli accounts
echo "Login to Azure account (headless server, so use device code)
$ az login --use-device-code

Login to Google account
$ gcloud auth login

List projects
$ gcloud projects list

Select project
$ gcloud config set project PROJECT-ID

Deploy project
$ gcloud app deploy"
