# Linux (GNU or uutils coreutils)

alias ls='ls --color=auto'

if (( $+commands[xdg-open] )); then
  alias o='xdg-open'
fi

# pbcopy / pbpaste as on macOS, so that the global alias C works here too.
if (( $+commands[wl-copy] )) && [[ -n $WAYLAND_DISPLAY ]]; then
  pbcopy() { wl-copy "$@" }
  pbpaste() { wl-paste --no-newline "$@" }
fi
