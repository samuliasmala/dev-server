# dev-server

Bootstrap scripts to quickly set up a new Ubuntu development server.

## Installation instructions

The first thing to do is to clone this repository to get access to scripts:
```bash
git clone https://github.com/samuliasmala/dev-server.git
```

### Multipass dev server

A local Ubuntu VM created with [Multipass](https://canonical.com/multipass). `cloud-init.yaml` creates the `asmala` user (no SSH keys), clones this repository and runs `bootstrap-system.sh` on first boot.

#### Create the VM

```bash
# First boot upgrades and installs packages, which exceeds the default 5 min timeout
# If repo is on WSL copy cloud-init.yaml to host and execute commands from PowerShell
multipass launch 26.04 --name dev --cpus 8 --memory 32G --disk 512G --timeout 1800 --cloud-init cloud-init.yaml

# Check that the first boot setup finished ("status: done")
multipass exec dev -- cloud-init status --wait
```

If the status is `error`, see `/var/log/cloud-init-output.log` in the VM.

#### Log in

| Method | Command | Notes |
|---|---|---|
| Multipass shell | `multipass shell dev`, then `sudo -iu asmala` | Always works from the host. Logs in as `ubuntu`, hence the `sudo`. |
| SSH | `ssh asmala@<ip>` | IP from `multipass info dev`. Needs a public key in `authorized_keys`, see below. |
| Tailscale | `ssh asmala@dev` or `mosh asmala@dev` | From any device in the tailnet, also WSL and mobile. Needs `sudo tailscale up` in the VM first. |

Password login is disabled and no keys are installed on first boot. To allow a key, append its public key to `/home/asmala/.ssh/authorized_keys` (e.g. via `multipass shell dev`). VS Code connects with the Remote - SSH extension using either SSH address.

#### Finish the installation

Run as `asmala` in the VM:

1. Connect to Tailscale and open the printed login link: `sudo tailscale up`
1. Create an SSH key: `ssh-keygen -t ed25519 -f ~/.ssh/id_ed25519 -C "$USER@$HOSTNAME"`
1. Add the public key (`cat ~/.ssh/id_ed25519.pub`) to [GitHub](https://github.com/settings/keys) and test it: `ssh -T git@github.com`
1. Save a GitHub token to `~/.config/github.pat` (only for `bootstrap-devbox.sh`, which prints the instructions if the file is missing)
1. Run the bootstrap: `cd ~/dev-server && git pull && ./bootstrap-devbox.sh` (or `./bootstrap-common.sh` for a plain development machine)
1. Log out and back in to get the new `PATH` and the `docker` group
1. Log in to the tools: `docker login`, `claude login`, `codex login`

#### Transfer files

Between the host and the VM:

```bash
# Copy to the VM (-r for directories). Files are written as ubuntu, so use a path ubuntu can write to
multipass transfer notes.txt dev:/home/ubuntu/
# Copy from the VM
multipass transfer dev:/home/ubuntu/notes.txt .

# Or over SSH straight to asmala's home
scp notes.txt asmala@<ip>:
rsync -a project/ asmala@<ip>:project/

# Or share a host directory (on Windows first: multipass set local.privileged-mounts=true)
multipass mount C:\Users\me\share dev:/mnt/share
```

From another server over Tailscale, run on that server. Its public key must be in `authorized_keys` first:

```bash
# Example: copy only the .env files, keeping the directory structure. Clone the repositories in the VM first
rsync -am --exclude='node_modules/' --exclude='.cache/' --exclude='.nvm/' \
  --include='*/' --include='.env*' --exclude='*' \
  ~/ asmala@dev:
```

### Cloud server (cloud-init)

Give `cloud-init.yaml` as user data when creating the server. `asmala` gets no SSH keys, so log in as the default user with the key chosen in the provider's console (`ssh ubuntu@<ip>`), add your public key to `/home/asmala/.ssh/authorized_keys` and follow _Finish the installation_ above.

### Bootstrap scripts

- `bootstrap-system.sh`: system-level setup (packages, firewall, SSH hardening, locale, databases, Docker). Needs no user account or GitHub access and is safe to re-run.
- `bootstrap-common.sh`: runs `bootstrap-system.sh`, then the user-level setup (dotfiles, Node, CLI tools). Needs an SSH key registered on GitHub.
- `bootstrap-devbox.sh`: runs `bootstrap-common.sh`, then the devbox extras.

### WSL2 Ubuntu

Based on the [WSL install guide](https://docs.microsoft.com/en-us/windows/wsl/install).

1. Open PowerShell as Administrator and run the following commands:  
  `wsl --update` to make sure you're running the latest version  
  `wsl --version` to test you have latest version  
  `wsl --install`  
  Note: if installing for another (second non-admin) user you must open PowerShell in normal mode (not as Administrator) and run `wsl --install -d Ubuntu` instead (this may also work for the first user who is admin and if so would be preferred installation method).  

1. Install Windows Terminal from Microsoft Store and set following settings:
    - Startup -> Default profile -> Ubuntu
    - Ubuntu -> Starting directory -> `~` (this should be default nowadays)

1. Put ssh keyfiles and configs to `~/.ssh` directory: `tar xvf ssh-keys.tar.gz`
1. Clone dev-server repository: `git clone git@github.com:samuliasmala/dev-server.git`
1. Run `./dev-server/bootstrap-wsl2.sh`
1. Install Docker [Docker Desktop WSL 2 backend](https://docs.docker.com/docker-for-windows/wsl/)
   - If installing for other than Administrator, add Windows user to docker-users group by running following command in PowerShell as Administrator after installation:  
   `net localgroup docker-users "your-user-id from C:\Users" /ADD`
1. Add Ubuntu user to Docker group to avoid the use of sudo: `sudo usermod -aG docker $USER`
1. Install [VcXsrv Windows X Server](https://sourceforge.net/projects/vcxsrv/)
1. Enable VS Code Backup and sync by logging in (under gear icon) with GitHub account
