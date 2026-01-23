#!/bin/bash
#
# Zsh Environment Installer (Homebrew-based)
#
# Installs: Homebrew + Zsh + Oh-My-Zsh + Powerlevel10k + Autosuggestions
# Works without root access, matches production VM setup.
#

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
HOMEBREW_PREFIX="$HOME/homebrew"

echo "=== Zsh Environment Installer (Homebrew) ==="
echo ""

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
NC='\033[0m' # No Color

ok() { echo -e "${GREEN}[OK]${NC} $1"; }
err() { echo -e "${RED}[ERROR]${NC} $1"; }

# Check for required tools
check_dependencies() {
    local missing=()
    for cmd in curl git; do
        if ! command -v "$cmd" &>/dev/null; then
            missing+=("$cmd")
        fi
    done

    if [ ${#missing[@]} -ne 0 ]; then
        err "Missing required tools: ${missing[*]}"
        exit 1
    fi
}

# Install Homebrew
install_homebrew() {
    if [ -x "$HOMEBREW_PREFIX/bin/brew" ]; then
        ok "Homebrew already installed at $HOMEBREW_PREFIX"
        return 0
    fi

    echo "[1/7] Installing Homebrew to $HOMEBREW_PREFIX..."

    # Use git-based install for custom prefix (no root required)
    git clone --depth=1 https://github.com/Homebrew/brew "$HOMEBREW_PREFIX"

    # Initialize Homebrew
    eval "$($HOMEBREW_PREFIX/bin/brew shellenv)"
    brew update --force --quiet

    ok "Homebrew installed"
}

# Setup Homebrew environment
setup_brew_env() {
    eval "$($HOMEBREW_PREFIX/bin/brew shellenv)"
}

# Install zsh via Homebrew
install_zsh() {
    setup_brew_env

    if brew list zsh &>/dev/null; then
        ok "Zsh already installed via Homebrew"
        return 0
    fi

    echo "[2/7] Installing zsh via Homebrew..."
    brew install zsh
    ok "Zsh installed: $(brew --prefix zsh)/bin/zsh"
}

# Clean up old configuration
cleanup_existing() {
    echo "[3/7] Cleaning up existing configuration..."
    rm -rf ~/.zshrc ~/.zsh_history ~/.oh-my-zsh ~/.p10k.zsh ~/.cache/p10k-* 2>/dev/null || true
    rm -rf ~/local/bin/zsh ~/local/share/zsh ~/local/lib/zsh 2>/dev/null || true
    ok "Cleanup complete"
}

# Install Oh-My-Zsh
install_ohmyzsh() {
    if [ -d "$HOME/.oh-my-zsh" ]; then
        ok "Oh-My-Zsh already installed"
        return 0
    fi

    echo "[4/7] Installing Oh-My-Zsh..."
    RUNZSH=no CHSH=no sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)" "" --unattended
    ok "Oh-My-Zsh installed"
}

# Install Powerlevel10k theme
install_p10k() {
    local p10k_dir="${ZSH_CUSTOM:-$HOME/.oh-my-zsh/custom}/themes/powerlevel10k"

    if [ -d "$p10k_dir" ]; then
        ok "Powerlevel10k already installed"
        return 0
    fi

    echo "[5/7] Installing Powerlevel10k theme..."
    git clone --depth=1 https://github.com/romkatv/powerlevel10k.git "$p10k_dir" 2>/dev/null
    ok "Powerlevel10k installed"
}

# Install zsh-autosuggestions
install_autosuggestions() {
    local as_dir="${ZSH_CUSTOM:-$HOME/.oh-my-zsh/custom}/plugins/zsh-autosuggestions"

    if [ -d "$as_dir" ]; then
        ok "zsh-autosuggestions already installed"
        return 0
    fi

    echo "[6/7] Installing zsh-autosuggestions..."
    git clone --depth=1 https://github.com/zsh-users/zsh-autosuggestions "$as_dir" 2>/dev/null
    ok "zsh-autosuggestions installed"
}

# Configure .zshrc
configure_zshrc() {
    echo "[7/7] Configuring shell..."

    # Create .zshrc
    cat > ~/.zshrc << 'EOF'
# Enable Powerlevel10k instant prompt.
if [[ -r "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh" ]]; then
  source "${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-${(%):-%n}.zsh"
fi

# Homebrew
eval "$($HOME/homebrew/bin/brew shellenv)"

# Path to Oh My Zsh installation
export ZSH="$HOME/.oh-my-zsh"

# Theme
ZSH_THEME="powerlevel10k/powerlevel10k"

# Plugins
plugins=(git zsh-autosuggestions)

source $ZSH/oh-my-zsh.sh

# Load p10k config
[[ ! -f ~/.p10k.zsh ]] || source ~/.p10k.zsh
EOF

    # Copy p10k config if available
    if [ -f "$SCRIPT_DIR/p10k.zsh" ]; then
        cp "$SCRIPT_DIR/p10k.zsh" ~/.p10k.zsh
        ok "p10k config applied"
    fi

    # Update .bashrc to launch zsh
    if ! grep -q "Launch zsh if available" ~/.bashrc 2>/dev/null; then
        cat >> ~/.bashrc << 'EOF'

# Homebrew
eval "$($HOME/homebrew/bin/brew shellenv)"

# Launch zsh if available
if [ -x "$HOME/homebrew/bin/zsh" ] && [ -z "$ZSH_VERSION" ]; then
    exec "$HOME/homebrew/bin/zsh" -l
fi
EOF
        ok ".bashrc configured"
    else
        # Update existing config to use Homebrew zsh
        sed -i 's|$HOME/local/bin/zsh|$HOME/homebrew/bin/zsh|g' ~/.bashrc 2>/dev/null || true
        ok ".bashrc updated for Homebrew"
    fi

    ok "Shell configured"
}

# Main
main() {
    check_dependencies
    install_homebrew
    install_zsh
    cleanup_existing
    install_ohmyzsh
    install_p10k
    install_autosuggestions
    configure_zshrc

    echo ""
    echo "=== Installation Complete ==="
    echo ""
    echo "Zsh location: $HOMEBREW_PREFIX/bin/zsh"
    echo "Version: $($HOMEBREW_PREFIX/bin/zsh --version)"
    echo ""
    echo "To start zsh now:"
    echo "  exec ~/homebrew/bin/zsh -l"
    echo ""
}

main "$@"
