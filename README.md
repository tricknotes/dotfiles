My dotfiles.

## Setup
```
$ bin/setup
```

## WSL (Ubuntu)
```
$ bin/provision-wsl
```

Sets up apt, the Homebrew packages in `wsl/Brewfile`, Docker Engine as a root systemd service, and the files under `wsl/` (paths mirror where they are installed; `wsl/windows/.wslconfig` goes to the Windows user profile). Run it again after changing anything under `wsl/`.
