# shellcheck shell=bash
# Dotline OS — Interactive Shell Ergonomics (keeps non-interactive scripts untouched)
case "$-" in
  *i*) ;;
  *) return 0 2>/dev/null || exit 0 ;;
esac

export STARSHIP_CONFIG=/etc/xdg/starship.toml

if command -v starship >/dev/null 2>&1; then
  eval "$(starship init bash)"
fi

if command -v zoxide >/dev/null 2>&1; then
  eval "$(zoxide init bash)"
fi

if command -v direnv >/dev/null 2>&1; then
  eval "$(direnv hook bash)"
fi

if command -v eza >/dev/null 2>&1; then
  alias ls='eza --group-directories-first'
  alias ll='eza -la --group-directories-first --git'
fi

if command -v bat >/dev/null 2>&1; then
  alias cat='bat --paging=never --style=plain'
fi

if command -v mold >/dev/null 2>&1; then
  # Opt-in fast linker hint for Rust/C/C++ engineers
  alias cargo-fast='RUSTFLAGS="-C link-arg=-fuse-ld=mold" cargo'
fi
