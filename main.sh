#!/bin/env bash
set -uo pipefail
trap '[[ ! -s error.txt ]] && rm -f error.txt' EXIT

###########
# LOGGING #
###########

RED="\e[31m"
GREEN="\e[32m"
YELLOW="\e[33m"
RESET="\e[0m"

log()     { echo -e "${YELLOW}[*] $*${RESET}"; }
success() { echo -e "${GREEN}✔ $*${RESET}"; }
error()   { echo -e "${RED}✖ $*${RESET}"; }

###########
# HELPERS #
###########

check_arch() {
  source /etc/os-release
  if [[ "$ID" != "arch" && "$ID_LIKE" != *"arch"* ]]; then
    error "This script is only for Arch-based distributions!"
    exit 1
  fi
  log "Confirmed Arch-based system."
}

install_pkg() {
  if pacman -Q "$1" > /dev/null 2>&1; then
    success "$1 already installed"
    return 0
  fi

  log "Installing $1..."
  sudo pacman -S --noconfirm "$1" > /dev/null 2>>error.txt
}

########
# MAIN #
########

check_arch

log "Installing openssh"
install_pkg "openssh"
log "Enabling SSH"
sudo systemctl enable --now sshd
success "SSH setup done"

log "Installing tailscale"
install_pkg "tailscale"
log "Enabling tailscale"
sudo systemctl enable --now tailscaled.service
log "In order to setup tailscale you need a auth key"
while true
do
  PROMPT="${YELLOW}[?] Enter Tailscale Auth Key: ${RESET}"
  echo -ne "${YELLOW}[?] Enter Tailscale Auth Key: ${RESET}"
  read AUTH_KEY

  if sudo tailscale up --auth-key="$AUTH_KEY" > /dev/null 2>>error.txt; then 
    success "tailscale setup done"
    break
  else 
    error "Given Auth Key $AUTH_KEY is invaid try again"
  fi
done
