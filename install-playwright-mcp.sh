#!/bin/bash
# Install the Playwright MCP server so Claude Code can drive a real browser
# (screenshots, DOM probes, scripted interaction) in every project.

# Runnable standalone, so pull in the same PATH bits bootstrap-common.sh sets up.
export NVM_DIR="$HOME/.nvm"
[ -s "$NVM_DIR/nvm.sh" ] && . "$NVM_DIR/nvm.sh"
# Ubuntu's .profile only adds ~/.local/bin when it exists at login, so on a fresh
# machine it isn't on PATH yet even though `claude` was just installed there.
export PATH="$HOME/.local/bin:$PATH"

# --prefix keeps this out of nvm's per-version prefix: a plain `npm i -g` lands in
# ~/.nvm/versions/node/<active>/bin, which drops off PATH on the next `nvm use`.
npm install -g --prefix ~/.local @playwright/mcp

# User scope, so the tools are there in every project including the throwaway
# worktrees /jira-implement creates (local scope is keyed by directory path).
# --browser chromium: the default is the Chrome channel, which expects Google
# Chrome at /opt/google/chrome/chrome and isn't installed on these machines.
claude mcp remove playwright -s user >/dev/null 2>&1
claude mcp add --scope user playwright -- \
  playwright-mcp --browser chromium --viewport-size 1440x900

# The server pins its own Playwright version, so it needs its own browser build
# rather than whatever a project's @playwright/test happens to have downloaded.
# --with-deps: a fresh server image lacks the shared libraries and fonts Chrome needs.
playwright-mcp install-browser --with-deps chrome-for-testing

# Snapshots and screenshots land in ./.playwright-mcp of whatever directory the
# server runs in, which is the repo root of the project Claude was started in.
mkdir -p ~/.config/git
grep -qxF '.playwright-mcp/' ~/.config/git/ignore 2>/dev/null \
  || echo '.playwright-mcp/' >> ~/.config/git/ignore

echo "Playwright MCP installed. Restart Claude Code, then check with: claude mcp get playwright"
