# minima-shell

A NixOS/home-manager flake providing a Wayland-focused desktop environment with [Hyprland](https://hyprland.org/), [Sway](https://swaywm.org/), [SwayFX](https://github.com/Ericmorgenta/swayfx), and [Scroll](https://github.com/dawsers/scroll/) support.

For the early shell-only, non-Nix installation path, see [NONNIX.md](./NONNIX.md).

> [!WARNING]
> This project is not done and is still **alpha**; it will contain bugs.

---

## Table of Contents

- [Prerequisites](#prerequisites)
- [Quick Start](#quick-start)
- [Flake Outputs](#flake-outputs)
- [Features](#features)
- [Keybinds](#keybinds)
  - [User-Defined Keybinds](#user-defined-keybinds)
  - [General (Hardcoded)](#general-hardcoded)
  - [Workspaces](#workspaces)
  - [Focus Movement](#focus-movement-vim-style)
  - [Move Windows](#move-windows)
  - [Resize Windows](#resize-windows)
  - [hy3 Layout](#hy3-layout-hyprland-only)
  - [Screenshots](#screenshots)
  - [Mouse](#mouse)
  - [Multimedia](#multimedia)
- [Related Documentation](#related-documentation)

---

## Prerequisites

Minima is a Home Manager module. **Home Manager is required**, regardless of how you use minima:

- On a non-NixOS distro, minima runs as a standalone Home Manager configuration on top of an already-installed window manager.
- On NixOS, minima is a NixOS module that installs the window manager
and passes system-level options down to Home Manager, which actually manages
the compositor config, QuickShell panel, and desktop styling.

You also need a window manager — **Hyprland** (the default), **Sway**,
**SwayFX**, or **Scroll**. Select it with `minima.<wm>.enable`
hyprland defaults to true with the dwindle layout.

---

## Quick Start

### Home Manager (standalone, any distro)

```nix
{
  inputs.nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
  inputs.home-manager = {
    url = "github:nix-community/home-manager";
    inputs.nixpkgs.follows = "nixpkgs";
  };
  inputs.minima = {
    url = "github:Poellebob/minima-shell";
    inputs.nixpkgs.follows = "nixpkgs";
  };

  outputs = { self, nixpkgs, home-manager, minima, ... }: {
    homeConfigurations."your-username" = home-manager.lib.homeManagerConfiguration {
      pkgs = nixpkgs.legacyPackages.x86_64-linux;
      modules = [
        minima.homeModules.default
        {
          home.stateVersion = "25.11";
          minima = {
            enable = true;
            hyprland.enable = true;  # default; or sway.enable / scroll.enable
            theming.enable = true;
            darkTheme = true;
            wallpaper.engineEnabled = true;
            panel.alwaysVisible = true;
          };
        }
      ];
    };
  }
}
```

> This expects the selected window manager to already be installed on your system.
> The NixOS module installs the window manager for you based on which one is enabled.

### NixOS

```nix
{
  inputs.nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
  inputs.home-manager = {
    url = "github:nix-community/home-manager";
    inputs.nixpkgs.follows = "nixpkgs";
  };
  inputs.minima = {
    url = "github:Poellebob/minima-shell";
    inputs.nixpkgs.follows = "nixpkgs";
  };

  outputs = { self, nixpkgs, home-manager, minima, ... }: {
    nixosConfigurations.myhost = nixpkgs.lib.nixosSystem {
      system = "x86_64-linux";
      modules = [
        home-manager.nixosModules.home-manager
        minima.nixosModules.minima
        {
          # System-level: installs & wraps the window manager, passes options
          # down to home-manager via sharedModules.
          minima = {
            enable = true;
            sway.enable = true;  # or hyprland.enable (default) / scroll.enable
            enableNvidia = false;
            # Optional; install and configure the terminal separately.
            # terminal.command = "foot";
          };

          home-manager.users."your-username" = {
            imports = [
              minima.homeModules.default
            ];
            home.stateVersion = "25.11";
            minima = {
              enable = true;
              theming.enable = true;
              darkTheme = true;
              wallpaper.engineEnabled = true;
              panel.alwaysVisible = true;
            };
          };
        }
      ];
    };
  };
}
```

---

## Flake Outputs

```nix
outputs = { self, ... }: {
  homeModules.minima = ...;   # Home Manager module
  homeModules.default  = ...; # alias for homeModules.minima
  nixosModules.minima = ...;  # NixOS module
  nixosModules.default = ...; # alias for nixosModules.minima
}
```

All configuration options are documented in [OPTIONS.md](./OPTIONS.md).

---

## Shell Diagnostics

The shell starts independently of power-profiles-daemon. The power panel checks
for its system D-Bus name asynchronously and loads profile controls only when
the daemon is running. If it is absent, battery information remains available
and the panel continues checking without delaying shell startup.

The NixOS module enables persistent journal storage and systemd core-dump
handling for systemd sessions. Home Manager-only installations must configure
these on the host. Persistent journal storage is a system-wide setting;
journald handles rotation and retention limits.

Shell stdout and stderr, including internal INFO-level QuickShell messages, go
to the journal and survive service restarts. Inspect them with:

```sh
journalctl --user -u minima-shell.service -b
journalctl --user -u minima-shell.service -b -1
journalctl --user -u minima-shell.service --since "1 hour ago" -o short-precise
journalctl --user -u minima-shell.service --since "1 hour ago" > minima-shell.log
```

For native crashes, inspect `coredumpctl list` and then `coredumpctl info <PID>`.
Core dumps depend on host storage limits and may contain sensitive process data;
inspect them before sharing. QML warnings and normal exits do not produce core
dumps.

## Features

- **Hyprland / Sway / SwayFX / Scroll** — pick your window manager with `minima.hyprland.enable`, `minima.sway.enable` (+ `minima.sway.fx`), or `minima.scroll.enable`; Hyprland layouts include dwindle, master, scrolling, and hy3
- **QuickShell panel & launcher** — animated bar, app launcher with qalc, clipboard manager, wallpaper engine support
- **Session as systemd units** — panel and helper daemons run as user units started by the compositor at startup, so rebuilds apply without relogging
- **Material you theming** — matugen-rendered colors using a seed color, applied to the panel, launcher, and Sway
- **KDE-style styling** — Breeze cursor/GTK/Qt theming, Papirus icons, `kdeglobals`
- **Extra packages** — add anything with `minima.extraPackages`
- **NVIDIA support** — flip on `minima.enableNvidia` for proprietary driver handling
- **Desktop integration** — XDG portals, desktop menus, Dolphin-adjacent KDE packages

---

## Keybinds

### User-Defined Keybinds

Keybindings use common modifier names that work across all window managers:

| Modifiers |
|-----------|
| `Main`    |
| `Shift`   |
| `Ctrl`    |
| `Alt`     |

```nix
minima.keybinds = {
  session.launcher = [ "Main" "Space" ];
  custom = [
    { exec = "firefox"; bind = [ "Main" "B" ]; }
    { exec = "dolphin"; bind = [ "Main" "E" ]; }
  ];
};
```

### Built-In

All built-in bindings are configurable through `minima.keybinds`; set a binding
to `[]` to disable it. `Main + Return` (Super+Enter by default) runs
`minima.terminal.command` on Hyprland, Sway, SwayFX, and Scroll. Set it to a shell
command such as `"foot"` after installing that terminal, or leave it `null`
(the default) for no terminal binding. NixOS passes the command to Home Manager
as a default that each user can override. `minima.keybinds.custom` adds
executable or raw compositor bindings.

Minima does not manage your login shell, terminal, editor, or SSH agent. Configure
them separately. KDE's default terminal is also separate from the keybind; see
[Core Options](./OPTIONS.md#core-options).

> hy3 actions only apply if the layout is hy3

| Keybind | Action (Hyprland) | Action (Sway) | Action (Scroll) |
|--------|-------------------|---------------|---------------|
| `Main + Return` | Open terminal | Open terminal | Open terminal |
| `Main + q` | Kill focused window | Kill focused window | Kill focused window |
| `Main + e` | Open file manager | Open file manager | Open file manager |
| `Main + b` | Open browser | Open browser | Open browser |
| `Main + Space` | Toggle floating | Toggle floating | Toggle floating |
| `Main + f` | Toggle fullscreen | Toggle fullscreen | Toggle fullscreen |
| `Main + Shift + s` | Pin (sticky) | Toggle sticky | Toggle sticky |
| `Main + Alt + Delete` | Lock screen (swaylock) | Lock screen (swaylock) | Lock screen (swaylock) |
| `Main + v` | Open clipboard manager | Open clipboard manager | Open clipboard manager |
| `Main + d` | Open app launcher | Open app launcher | Open app launcher |
| `Main + Shift + c` | Reload config | Reload config | Reload config |
| `Main + Alt + l` | hy3: toggle tab group | Tabbed layout | Set window height to 100% |
| `Main + Alt + h` | hy3: toggle tab group | Stacking layout | Set window height to 50% |
| `Main + Alt + j` | hy3: vertical split | Split vertical | Move window into column on left |
| `Main + Alt + k` | hy3: horizontal split | Split horizontal | Move window into column on right |
| `Main + Shift + a` | toggle split | Split toggle | Direction mode |
| `Main + a` | hy3: focus parent | Focus parent | - |
| `Main + Ctrl + a` | hy3: focus child | Focus child | - |
| `Main + Escape` | hy3: untab group | Default layout | - |
| `Main + Tab` | hy3: next tab | - | Workspace overview |
| `Main + Shift + -` | Move to scratchpad | - | Move to scratchpad |
| `Main + -` | Toggle scratchpad | - | Show scratchpad |
| `XF86PowerOff` | Open logout menu | Open logout menu | Open logout menu |

### Workspaces

| Keybind | Action |
|--------|--------|
| `$mod + 1-9, 0` | Switch to workspace 1-10 |
| `$mod + Shift + 1-0` | Move window to workspace |
| `$mod + Ctrl + Right` | Next workspace |
| `$mod + Ctrl + Left` | Previous workspace |

### Focus Movement (vim-style)

| Keybind | Action |
|--------|--------|
| `$mod + H` | Focus left |
| `$mod + L` | Focus right |
| `$mod + K` | Focus up |
| `$mod + J` | Focus down |

### Move Windows

| Keybind | Action |
|--------|--------|
| `$mod + Ctrl + H` | Move window left |
| `$mod + Ctrl + L` | Move window right |
| `$mod + Ctrl + K` | Move window up |
| `$mod + Ctrl + J` | Move window down |

### Resize Windows

| Keybind | Action |
|--------|--------|
| `$mod + Shift + H` | Shrink width 100px |
| `$mod + Shift + L` | Grow width 100px |
| `$mod + Shift + K` | Shrink height 100px |
| `$mod + Shift + J` | Grow height 100px |


### Screenshots

| Keybind | Action |
|--------|--------|
| `Print` | Screenshot selection → clipboard |
| `Shift + Print` | Screenshot fullscreen → clipboard |
| `$mod + Print` | Screenshot selection → edit in swappy |
| `$mod + Shift + Print` | Screenshot fullscreen → edit in swappy |

### Mouse

| Keybind | Action |
|--------|--------|
| `$mod + LMB drag` | Move window |
| `$mod + RMB drag` | Resize window |
| `$mod + MMB` | Kill focused window |

### Multimedia

| Keybind | Action |
|--------|--------|
| `XF86AudioRaiseVolume` | Volume up 5% |
| `XF86AudioLowerVolume` | Volume down 5% |
| `XF86AudioMute` | Toggle mute |
| `XF86AudioMicMute` | Toggle mic mute |
| `XF86MonBrightnessUp` | Brightness up 10% |
| `XF86MonBrightnessDown` | Brightness down 10% |
| `XF86AudioNext` | Next track |
| `XF86AudioPrev` | Previous track |
| `XF86AudioPlay/Pause` | Play/Pause |

---

## Related Documentation

- [OPTIONS.md](./OPTIONS.md) - All configuration options and how to use them
