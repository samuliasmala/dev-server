#!/bin/bash
# Sourced by the bootstrap scripts to parse their shared flags.

INSTALL_DB=1
INSTALL_DOCKER=1

for arg in "$@"; do
  case "$arg" in
    --no-db) INSTALL_DB=0 ;;
    --no-docker) INSTALL_DOCKER=0 ;;
    *)
      echo "Unknown flag: $arg" >&2
      echo "Usage: $(basename "$0") [--no-db] [--no-docker]" >&2
      exit 1
      ;;
  esac
done
