# Dotline OS — macOS, Windows & Software Engineering Guide

Dotline OS blends **macOS calm minimalism** with **Windows gaming/productivity muscle memory** and a clean immutable developer workflow.

## 1. Switch Your Muscle Memory in One Command
```bash
dotline-ergonomics macos     # Alt+Space Spotlight launcher, natural scroll, crisp 0.25x motion
dotline-ergonomics windows   # Meta Start launcher, standard wheel scroll, classic Alt+Tab
dotline-ergonomics dotline   # Balanced Dotline hybrid (default)
```

## 2. Two Wayland Sessions Included (Choose at Login)
- **Plasma (Wayland):** Full stripped KDE Plasma 6.8 (~450–650 MB idle), crisp XWayland fractional scaling, native HDR/VRR/tearing, `org.dotline.dotclock` (`Doto` font).
- **Dotline Lite (`labwc`):** Ultra-fast monochrome desktop (~80–150 MB idle) with zero animations:
  - `Alt+Space` or `Super+Space` — Spotlight command palette (`fuzzel`)
  - `Super+Return` or `Ctrl+Alt+T` — Instant void-black `foot` terminal
  - `Super+Left` / `Right` / `Up` / `Down` — Half & quadrant screen tiling (`combine="yes"`)
  - `Super+M` — Maximize / restore window
  - `Super+L` — Instant `swaylock`
  - `Print` — Region screenshot straight to clipboard (`grim` + `slurp` + `wl-copy`)

## 3. Clean, Blazing-Fast Developer Environments (`dotline-dev`)
Keep compilers, SDKs, and Node/Python/Rust packages **out of the immutable host OS** using pre-configured rootless Distrobox containers:
```bash
dotline-dev list
dotline-dev up rust     # Rust + Clang + LLD + mold fast linker
dotline-dev up web      # Node 22 + ripgrep + fd + Python 3
dotline-dev up python   # Python 3.13 + build-essential
dotline-dev up cpp      # CMake + Ninja + Clang + mold + GDB
```

## 4. Micro-Optimizations Baked In for Engineers
- **File watchers raised:** `fs.inotify.max_user_watches=1048576` (stops VS Code / Rust-Analyzer / Vite watcher errors).
- **File descriptors raised:** `nofile` soft `65536` / hard `524288`.
- **Faster Rust/C/C++ linking:** `mold` preinstalled; use `cargo-fast build` alias in interactive shells.
- **Responsive under 100% CPU builds:** `ananicy-cpp` + `cachyos-ananicy-rules` + `vm.compaction_proactiveness=0` + `THP=madvise` keep UI & terminal latency instant even while compiling across every core.
- **Fast CLI defaults:** `starship` (void+crimson prompt), `zoxide`, `fzf`, `ripgrep`, `fd-find`, `bat`, `eza`, `direnv`, `tmux`, `neovim`, `micro`.
