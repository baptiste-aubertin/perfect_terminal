# Dotfiles

Zsh environment setup using Homebrew. Works without root access.

## What's Included

- **Homebrew** - Package manager (installed to `~/homebrew`)
- **Zsh 5.9+** - Modern shell via Homebrew
- **Oh-My-Zsh** - Zsh framework
- **Powerlevel10k** - Fast, customizable prompt
- **zsh-autosuggestions** - Fish-like suggestions

## Quick Install

```bash
cd ~/dotfiles && ./install.sh
```

Then start zsh:

```bash
exec ~/homebrew/bin/zsh -l
```

Or log out and back in.

## Files

| File | Description |
|------|-------------|
| `install.sh` | Main installer script |
| `p10k.zsh` | Powerlevel10k configuration |

## What Gets Installed

| Location | Description |
|----------|-------------|
| `~/homebrew/` | Homebrew and all packages |
| `~/homebrew/bin/zsh` | Zsh binary |
| `~/.oh-my-zsh/` | Oh-My-Zsh installation |
| `~/.zshrc` | Zsh configuration |
| `~/.p10k.zsh` | Prompt configuration |
| `~/.bashrc` | Modified to auto-launch zsh |

## Commands

```bash
# Update Homebrew and zsh
brew update && brew upgrade zsh

# Reconfigure prompt
p10k configure

# Save prompt config to dotfiles
cp ~/.p10k.zsh ~/dotfiles/p10k.zsh

# Check zsh version
zsh --version
```

## Troubleshooting

### Fonts look wrong

Powerlevel10k needs a Nerd Font. Install MesloLGS NF from:
https://www.nerdfonts.com/

### Reset everything

```bash
rm -rf ~/.zshrc ~/.oh-my-zsh ~/.p10k.zsh
cd ~/dotfiles && ./install.sh
```

## Uninstall

```bash
rm -rf ~/.zshrc ~/.oh-my-zsh ~/.p10k.zsh ~/homebrew
# Then edit ~/.bashrc to remove the zsh launch block
```
