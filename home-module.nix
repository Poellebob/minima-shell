{
  config,
  lib,
  pkgs,
  ...
}:

with lib;
let
  cfg = config.minima;
  texScheme = if cfg.tex.scheme == null then "scheme-small" else cfg.tex.scheme;
  sharePicker = pkgs.writeShellApplication {
    name = "minima-share-picker";
    runtimeInputs = [
      (
        if config.wayland.windowManager.hyprland.finalPackage != null then
          config.wayland.windowManager.hyprland.finalPackage
        else
          pkgs.hyprland
      )
      pkgs.jq
      pkgs.slurp
    ];
    text = ''
      export MINIMA_CONFIG=${lib.escapeShellArg cfg.minimaConfigFile}
      ${builtins.readFile ./config/hyprland/share-picker.sh}
    '';
  };
in
{
  imports = [
    ./lib.nix
    ./kdeglobals.nix
    ./config.nix
    ./session.nix
  ];

  config = mkIf cfg.enable {
    assertions = [
      {
        assertion =
          length (
            filter id [
              cfg.hyprland.enable
              cfg.sway.enable
              cfg.scroll.enable
            ]
          ) <= 1;
        message = "minima: only one window manager (hyprland, sway, scroll) can be enabled at a time";
      }
    ];

    home.packages =
      with pkgs;
      [
        matugen
        bluez
        upower
        grim
        slurp
        swappy
        awww
        xdg-utils
        cliphist
        wl-clipboard
        cfg.quickshellPackage
        wireplumber
        jq
        power-profiles-daemon
        brightnessctl
        libnotify
        nerd-fonts.jetbrains-mono
        papirus-icon-theme
        playerctl
        rose-pine-cursor
        qt5.qtwayland
        qt6.qtwayland
        kdePackages.qt6ct
        linux-wallpaperengine
        libqalculate
        killall
        kdePackages.breeze
        kdePackages.breeze-gtk
        kdePackages.breeze-icons
      ]
      ++ optionals cfg.hyprland.enable [
        aquamarine
      ]
      ++ cfg.extraPackages
      ++ optionals cfg.tex.enable [
        (pkgs.texlive.combine (
          {
            ${texScheme} = pkgs.texlive.${texScheme};
          }
          // lib.optionalAttrs (cfg.tex.packages != null) cfg.tex.packages
        ))
      ];

    services.batsignal = {
      enable = true;
      extraArgs = [
        "-w"
        "20"
        "-c"
        "10"
        "-d"
        "5"
      ];
    };

    xdg.portal = mkIf cfg.desktop.xdgPortal {
      enable = true;
      extraPortals = [
        pkgs.xdg-desktop-portal-gtk
        pkgs.kdePackages.xdg-desktop-portal-kde
      ]
      ++ optionals (cfg.sway.enable || cfg.scroll.enable) [
        pkgs.xdg-desktop-portal-wlr
      ]
      ++ optionals (cfg.hyprland.enable) [
        pkgs.xdg-desktop-portal-hyprland
      ];
      config = {
        common.default = [
          "kde"
          "gtk"
        ];
      }
      // lib.optionalAttrs (cfg.sway.enable || cfg.scroll.enable) {
        minima = {
          "org.freedesktop.impl.portal.ScreenCast" = [ "wlr" ];
        };
      }
      // lib.optionalAttrs cfg.hyprland.enable {
        minima = {
          "org.freedesktop.impl.portal.ScreenCast" = [ "hyprland" ];
        };
      };
    };

    qt = mkIf cfg.theming.enable {
      enable = true;
      platformTheme.name = "kde";
      style.name = "breeze";
      style.package = pkgs.kdePackages.breeze;
    };

    gtk = mkIf cfg.theming.enable {
      enable = true;
      theme = {
        name = "Breeze-Dark";
        package = pkgs.kdePackages.breeze-gtk;
      };
      iconTheme = {
        name = "Papirus-Dark";
        package = pkgs.papirus-icon-theme;
      };
      cursorTheme = {
        name = "BreezeX-RosePine-Linux";
        package = pkgs.rose-pine-cursor;
        size = 24;
      };
    };

    home.sessionVariables = mkMerge [
      {
        QT_SCALE_FACTOR_ROUNDING_POLICY = "RoundPreferFloor";
        QT_WAYLAND_DISABLE_WINDOWDECORATION = "1";
        QT_QPA_PLATFORM = "wayland;xcb";
        GDK_BACKEND = "wayland,x11";
        SDL_VIDEODRIVER = "wayland,x11";
        CLUTTER_BACKEND = "wayland";
        ELECTRON_OZONE_PLATFORM_HINT = "wayland";
        XDG_SESSION_TYPE = "wayland";
      }
      (mkIf cfg.theming.enable {
        XCURSOR_THEME = "BreezeX-RosePine-Linux";
        XCURSOR_SIZE = "24";
      })
      (mkIf cfg.enableNvidia {
        LIBVA_DRIVER_NAME = "nvidia";
        GBM_BACKEND = "nvidia-drm";
        __GLX_VENDOR_LIBRARY_NAME = "nvidia";
      })
      {
        MINIMA_CONFIG = cfg.minimaConfigFile;
        MATUGEN_CONFIG = cfg.matugenConfigFile;
      }
      (mkIf (cfg.sway.enable || cfg.scroll.enable || cfg.hyprland.enable) {
        XDG_CURRENT_DESKTOP =
          if cfg.scroll.enable then
            "minima:KDE:Scroll"
          else if cfg.sway.enable then
            (if cfg.sway.fx then "minima:KDE:SwayFX" else "minima:KDE:Sway")
          else
            "minima:KDE:Hyprland";
      })
    ];

    xdg.configFile."kdeglobals" = mkIf cfg.theming.enable {
      text = cfg.kdeglobals;
    };

    home.file.".config/sway/config" = mkIf cfg.sway.enable {
      text = "include ${cfg.swayConfigFile}";
    };

    home.file.".config/scroll/config" = mkIf cfg.scroll.enable {
      text = "include ${cfg.scrollConfigFile}";
    };

    xdg.configFile."hypr/xdph.conf" = mkIf (cfg.hyprland.enable && cfg.desktop.xdgPortal) {
      text = ''
        screencopy {
            custom_picker_binary = ${lib.getExe sharePicker}
            cursor_mode = 2
        }
      '';
    };

    wayland.windowManager.hyprland = mkIf cfg.hyprland.enable {
      enable = true;
      package = mkIf cfg.osModule null;
      configType = "lua";
      extraConfig = cfg.hyprlandLua;
      # Import session vars into the user manager at compositor start; the
      # minima units re-import these themselves right before restarting (they
      # are started by the compositor config, not by hyprland-session.target).
      systemd.variables = [
        "DISPLAY"
        "HYPRLAND_INSTANCE_SIGNATURE"
        "WAYLAND_DISPLAY"
        "XDG_CURRENT_DESKTOP"
        "XDG_SESSION_TYPE"
        "XDG_SESSION_ID"
        "GTK_THEME"
        "QT_QPA_PLATFORMTHEME"
      ];
      plugins =
        cfg.hyprland.plugins
        ++ optionals (cfg.hyprland.layout == "hy3") [
          pkgs.hyprlandPlugins.hy3
        ];
    };

    home.file.".config/qalculate/qalc.cfg".source = ./config/qalculate/qalc.cfg;

    home.activation.minimaBootstrap = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
      mkdir -p $HOME/.config/minima
      cp -n ${./colors.json} $HOME/.config/minima/colors.json
      chmod 644 $HOME/.config/minima/colors.json
    '';
  };
}
