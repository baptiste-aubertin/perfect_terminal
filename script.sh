#!/usr/bin/env bash
#
# perfect_terminal - one-shot terminal setup for a fresh Debian or Ubuntu machine.
#
# Installs:
#   - zsh + oh-my-zsh + powerlevel10k + zsh-autosuggestions (config from ./utils)
#   - tmux + tpm + tmux2k status line (config from ./utils)
#   - uv (Python versions, venvs and tools)
#   - nvitop (only when an NVIDIA GPU is detected)
#
# Safe to re-run: every step is skipped when it is already done.
#
# Environment overrides:
#   GPU_TOOLS=1|0      force the NVIDIA tools on or off (default: auto-detect)
#   SKIP_UPGRADE=1     do not run `apt-get upgrade`

set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ZSH_CUSTOM="${ZSH_CUSTOM:-$HOME/.oh-my-zsh/custom}"
LOCAL_BIN="${XDG_BIN_HOME:-$HOME/.local/bin}"

# ---------------------------------------------------------------------------
# helpers
# ---------------------------------------------------------------------------

log()  { printf '\n\033[1;34m==> %s\033[0m\n' "$*"; }
warn() { printf '\033[1;33mwarning:\033[0m %s\n' "$*" >&2; }
die()  { printf '\033[1;31merror:\033[0m %s\n' "$*" >&2; exit 1; }

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

require_debian_like() {
  [ -r /etc/os-release ] || die "cannot read /etc/os-release; this script supports Debian and Ubuntu only"
  # shellcheck disable=SC1091
  . /etc/os-release
  case " ${ID:-} ${ID_LIKE:-} " in
    *debian*|*ubuntu*) log "Detected ${PRETTY_NAME:-$ID}" ;;
    *) die "unsupported distribution '${ID:-unknown}'; this script supports Debian and Ubuntu only" ;;
  esac
}

# Debian minimal installs often have no sudo: run apt directly when root.
setup_sudo() {
  if [ "$(id -u)" -eq 0 ]; then
    SUDO=""
  elif command -v sudo >/dev/null 2>&1; then
    SUDO="sudo"
  else
    die "not running as root and sudo is not installed"
  fi
}

apt_get() {
  $SUDO env DEBIAN_FRONTEND=noninteractive NEEDRESTART_MODE=l apt-get "$@"
}

has_nvidia_gpu() {
  case "${GPU_TOOLS:-}" in
    1|yes|true)  return 0 ;;
    0|no|false)  return 1 ;;
  esac
  # Driver loaded (also true inside GPU-enabled containers).
  [ -d /proc/driver/nvidia ] && return 0
  command -v nvidia-smi >/dev/null 2>&1 && return 0
  # PCI vendor 0x10de is NVIDIA; works without pciutils, even before a driver is installed.
  grep -qsx 0x10de /sys/bus/pci/devices/*/vendor 2>/dev/null && return 0
  return 1
}

# Copy a config file into place, keeping a timestamped backup of a different existing file.
install_config() {
  local src="$1" dst="$2" backup
  if [ -f "$dst" ] && ! cmp -s "$src" "$dst"; then
    backup="$dst.bak.$(date +%Y%m%d%H%M%S)"
    warn "$dst differs from the repo version; backing it up to $backup"
    cp "$dst" "$backup"
  fi
  cp "$src" "$dst"
}

# ---------------------------------------------------------------------------
# packages
# ---------------------------------------------------------------------------

require_debian_like
setup_sudo

log "Updating apt package lists"
apt_get update

if [ "${SKIP_UPGRADE:-0}" = "1" ]; then
  log "Skipping apt-get upgrade (SKIP_UPGRADE=1)"
else
  log "Upgrading installed packages"
  apt_get upgrade -y
fi

log "Installing zsh, tmux, git and curl"
# procps provides free/uptime/ps, which the tmux2k cpu and ram segments read.
apt_get install -y zsh tmux git curl ca-certificates procps

# ---------------------------------------------------------------------------
# zsh configuration
# ---------------------------------------------------------------------------

log "Installing the zsh and powerlevel10k configuration from ./utils"
install_config "$REPO_DIR/utils/zshrc" "$HOME/.zshrc"
install_config "$REPO_DIR/utils/p10k.zsh" "$HOME/.p10k.zsh"

if [ -d "$HOME/.oh-my-zsh" ]; then
  log "oh-my-zsh is already installed"
else
  log "Installing oh-my-zsh"
  curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh -o "$TMP/omz-install.sh"
  # --unattended: do not chsh, do not start zsh. --keep-zshrc: keep the .zshrc copied above.
  sh "$TMP/omz-install.sh" --unattended --keep-zshrc
fi

if [ -d "$ZSH_CUSTOM/themes/powerlevel10k" ]; then
  log "powerlevel10k is already installed"
else
  log "Installing powerlevel10k"
  git clone --depth=1 https://github.com/romkatv/powerlevel10k.git "$ZSH_CUSTOM/themes/powerlevel10k"
fi

if [ -d "$ZSH_CUSTOM/plugins/zsh-autosuggestions" ]; then
  log "zsh-autosuggestions is already installed"
else
  log "Installing zsh-autosuggestions"
  git clone --depth=1 https://github.com/zsh-users/zsh-autosuggestions.git "$ZSH_CUSTOM/plugins/zsh-autosuggestions"
fi

# ---------------------------------------------------------------------------
# tmux configuration
# ---------------------------------------------------------------------------

log "Installing the tmux configuration from ./utils"
install_config "$REPO_DIR/utils/tmux.conf" "$HOME/.tmux.conf"

TPM_DIR="$HOME/.tmux/plugins/tpm"
if [ -d "$TPM_DIR" ]; then
  log "tmux plugin manager (tpm) is already installed"
else
  log "Installing tmux plugin manager (tpm)"
  git clone --depth=1 https://github.com/tmux-plugins/tpm.git "$TPM_DIR"
fi

log "Installing the tmux plugins listed in ~/.tmux.conf"
"$TPM_DIR/bin/install_plugins"

# ---------------------------------------------------------------------------
# make zsh the default shell
# ---------------------------------------------------------------------------

log "Making zsh the default shell"
ZSH_BIN="$(command -v zsh)"
CURRENT_USER="$(id -un)"
CURRENT_SHELL="$(getent passwd "$CURRENT_USER" | cut -d: -f7)"
if [ "$CURRENT_SHELL" = "$ZSH_BIN" ]; then
  echo "login shell is already $ZSH_BIN"
elif ! $SUDO chsh -s "$ZSH_BIN" "$CURRENT_USER"; then
  warn "could not change the login shell with chsh; the .bashrc hook below will start zsh instead"
fi

# Fallback for hosts where chsh does not apply (containers, LDAP users, ...):
# hand interactive bash sessions over to zsh. Never triggers for scripts,
# scp/rsync, or `ssh host command`, and leaves bash alone once zsh is the login shell.
touch "$HOME/.bashrc"
if grep -q '>>> perfect_terminal >>>' "$HOME/.bashrc"; then
  echo ".bashrc hook is already in place"
else
  cat >> "$HOME/.bashrc" <<'EOF'

# >>> perfect_terminal >>>
if [[ $- == *i* ]] && [ -t 1 ] && command -v zsh >/dev/null 2>&1; then
  case "${SHELL:-}" in
    */zsh) ;;
    *) exec zsh ;;
  esac
fi
# <<< perfect_terminal <<<
EOF
fi

# ---------------------------------------------------------------------------
# uv
# ---------------------------------------------------------------------------

export PATH="$LOCAL_BIN:$PATH"
if command -v uv >/dev/null 2>&1; then
  log "uv is already installed ($(uv --version))"
else
  log "Installing uv"
  # The PATH entry lives in utils/zshrc, so the installer must not edit rc files.
  curl -LsSf https://astral.sh/uv/install.sh | env UV_NO_MODIFY_PATH=1 sh
fi

# ---------------------------------------------------------------------------
# GPU tools
# ---------------------------------------------------------------------------

if has_nvidia_gpu; then
  log "NVIDIA GPU detected: installing nvitop"
  uv tool install nvitop
  if [ ! -d /proc/driver/nvidia ] && ! command -v nvidia-smi >/dev/null 2>&1; then
    warn "no NVIDIA driver is loaded; nvitop will work once the driver is installed"
  fi
else
  log "No NVIDIA GPU detected: skipping nvitop (set GPU_TOOLS=1 to force)"
fi

# ---------------------------------------------------------------------------
# done
# ---------------------------------------------------------------------------

log "All done"
cat <<EOF
Installed: zsh (oh-my-zsh, powerlevel10k, zsh-autosuggestions), tmux (tpm, tmux2k), uv$(has_nvidia_gpu && printf ', nvitop')
Config:    ~/.zshrc, ~/.p10k.zsh and ~/.tmux.conf (from ./utils)
Use a Nerd Font in your terminal emulator so the powerlevel10k icons render.
EOF

if [ -t 0 ] && [ -t 1 ]; then
  echo "Starting zsh..."
  rm -rf "$TMP"  # the EXIT trap does not survive exec
  exec zsh
else
  echo "Log out and back in, or run 'exec zsh', to start using the new shell."
fi
