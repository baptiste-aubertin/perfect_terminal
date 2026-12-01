# perfect_terminal

One command to turn a fresh Debian or Ubuntu machine into a comfortable terminal.

## What it installs

| Tool | Notes |
| --- | --- |
| zsh + oh-my-zsh | becomes the login shell (`chsh`, with a `.bashrc` fallback for containers) |
| powerlevel10k + zsh-autosuggestions | configured by `utils/zshrc` and `utils/p10k.zsh` |
| tmux | configured by `utils/tmux.conf`; installs tpm and the tmux2k status line |
| uv | installed to `~/.local/bin`; manages Python versions, venvs and tools |
| nvitop | only when an NVIDIA GPU is detected |

## Usage

```bash
git clone https://github.com/baptiste-aubertin/perfect_terminal.git
cd perfect_terminal
bash script.sh
```

Run it as root or as a user with sudo. The script is non-interactive and safe to
re-run: steps that are already done are skipped, and an existing `~/.zshrc` or
`~/.p10k.zsh` that differs from the repo version is backed up before being replaced.

Use a [Nerd Font](https://www.nerdfonts.com/) in your terminal emulator so the
powerlevel10k icons render.

## Options

Set these as environment variables when running the script:

| Variable | Effect |
| --- | --- |
| `GPU_TOOLS=1` / `GPU_TOOLS=0` | force nvitop on or off instead of auto-detecting the GPU |
| `SKIP_UPGRADE=1` | skip `apt-get upgrade` |

Example: `GPU_TOOLS=1 SKIP_UPGRADE=1 bash script.sh`

## Shell configuration

`utils/zshrc` is copied to `~/.zshrc`. Besides the oh-my-zsh setup it adds
`~/.local/bin` to `PATH`, enables uv completions, and falls back to a UTF-8
locale when none is set.

## Prompt layout

`utils/p10k.zsh` sets up a two-line prompt. Line 1 has the OS icon, the directory
and git status. Line 2 has the prompt character, with the right-side segments
(exit status, command duration, virtualenv, ...) on the same line.

The right segments are on line 2 on purpose. If they were on line 1, p10k would
pad that line to the full terminal width. Terminals that rewrap lines on resize
(Ghostty, iTerm2, ...) would then leave stale copies of the prompt on screen
whenever the window shrinks. The right prompt on line 2 hides itself
automatically when your command gets long enough to reach it.
