# WSL: loaded after linux.zsh

# Open a file or directory with its Windows handler; explorer.exe takes Windows paths.
# `function o` rather than `o()`, so that an alias `o` from linux.zsh is not expanded here.
unalias o 2>/dev/null
function o {
  explorer.exe "$(wslpath -w "${1:-.}")"
}

