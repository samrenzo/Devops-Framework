#!/usr/bin/env bash
#
# bootstrap.sh — baseline setup for any box (desktop, VirtualBox VM, or EC2)
# used in the devops-platform build. Idempotent: safe to re-run.
#
# Usage:
#   sudo ./bootstrap.sh
#
set -euo pipefail

log() { echo -e "\033[1;32m[bootstrap]\033[0m $*"; }
warn() { echo -e "\033[1;33m[bootstrap][warn]\033[0m $*"; }

if [[ $EUID -ne 0 ]]; then
  echo "Run as root (sudo ./bootstrap.sh)" >&2
  exit 1
fi

# ---- 1. Detect distro so this works on Ubuntu (desktop/VM) and Amazon Linux (EC2) ----
if [[ -f /etc/os-release ]]; then
  . /etc/os-release
  DISTRO_ID="${ID:-unknown}"
else
  DISTRO_ID="unknown"
fi
log "Detected distro: $DISTRO_ID"

case "$DISTRO_ID" in
  ubuntu|debian)
    PKG_UPDATE="apt-get update -y"
    PKG_INSTALL="apt-get install -y"
    ;;
  amzn|rhel|centos|fedora)
    PKG_UPDATE="yum update -y"
    PKG_INSTALL="yum install -y"
    ;;
  *)
    warn "Unrecognized distro ($DISTRO_ID) — you'll need to install packages manually."
    PKG_UPDATE=":"
    PKG_INSTALL=":"
    ;;
esac

log "Updating package index..."
eval "$PKG_UPDATE"

# ---- 2. Core tooling every later phase assumes exists ----
CORE_PKGS="git curl wget vim tmux jq unzip htop net-tools ca-certificates gnupg"
log "Installing core packages: $CORE_PKGS"
eval "$PKG_INSTALL $CORE_PKGS"

# ---- 3. Minimal hardening baseline (safe defaults, not paranoid) ----
log "Applying baseline hardening..."

# 3a. SSH: disable root login + password auth if sshd is present
if [[ -f /etc/ssh/sshd_config ]]; then
  SSHD_CONF=/etc/ssh/sshd_config
  cp -n "$SSHD_CONF" "${SSHD_CONF}.orig" 2>/dev/null || true
  sed -i \
    -e 's/^#\?PermitRootLogin.*/PermitRootLogin no/' \
    -e 's/^#\?PasswordAuthentication.*/PasswordAuthentication no/' \
    "$SSHD_CONF"
  systemctl reload sshd 2>/dev/null || service sshd reload 2>/dev/null || true
  log "sshd hardened: root login + password auth disabled (key-based only)."
else
  warn "sshd_config not found, skipping SSH hardening."
fi

# 3b. Basic firewall (ufw on Ubuntu, firewalld on Amazon Linux)
if command -v ufw >/dev/null 2>&1; then
  ufw allow OpenSSH
  ufw --force enable
  log "ufw enabled, OpenSSH allowed."
elif command -v firewall-cmd >/dev/null 2>&1; then
  systemctl enable --now firewalld
  firewall-cmd --permanent --add-service=ssh
  firewall-cmd --reload
  log "firewalld enabled, ssh service allowed."
else
  warn "No supported firewall tool found (ufw/firewalld) — configure manually or rely on AWS Security Groups."
fi

# 3c. Unattended security updates (Ubuntu only, cheap insurance)
if [[ "$DISTRO_ID" == "ubuntu" ]]; then
  eval "$PKG_INSTALL unattended-upgrades"
  dpkg-reconfigure -f noninteractive unattended-upgrades || true
  log "unattended-upgrades enabled."
fi

# ---- 4. Git identity check (won't overwrite existing config) ----
if ! git config --global user.name >/dev/null 2>&1; then
  warn "git user.name not set. Run: git config --global user.name \"Your Name\""
fi
if ! git config --global user.email >/dev/null 2>&1; then
  warn "git user.email not set. Run: git config --global user.email \"you@example.com\""
fi

log "Bootstrap complete. Reboot recommended if kernel packages were updated."
