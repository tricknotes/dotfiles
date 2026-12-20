# WSL: loaded after linux.zsh

# Open a file or directory with its Windows handler; explorer.exe takes Windows paths.
# `function o` rather than `o()`, so that an alias `o` from linux.zsh is not expanded here.
unalias o 2>/dev/null
function o {
  explorer.exe "$(wslpath -w "${1:-.}")"
}

# Every Windows directory in PATH costs several ms whenever zsh looks up a command
# that does not exist (vcs_info probes for `stg` at each prompt in a git repository),
# so keep only the ones whose commands are used from here.
path=(
  ${path:#/mnt/[a-z]/*}
  ${(M)path:#(/mnt/c/windows/system32|/mnt/c/windows|/mnt/c/windows/System32/WindowsPowerShell/v1.0/|*/Microsoft\ VS\ Code/bin)}
)
