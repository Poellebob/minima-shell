{ config, lib, pkgs, scroll-flake, ... }:

with lib;
let
  cfg = config.minima;
  texScheme = if cfg.tex.scheme == null then "scheme-small" else cfg.tex.scheme;
in {
  imports = [
    ./lib.nix
    ./config.nix
  ];

  config = mkMerge [
    (mkIf cfg.enable {
      security.pam.services.login = { };
      minima.hyprland.keyboardLayout = mkDefault config.services.xserver.xkb.layout;

      # Keep shell diagnostics across reboots, with journald managing rotation.
      services.journald.settings.Journal.Storage = mkIf cfg.session.systemd.enable "persistent";
      systemd.coredump.enable = mkIf cfg.session.systemd.enable (mkDefault true);

      programs.hyprland = mkIf cfg.hyprland.enable {
        enable = true;
      };

      programs.sway = mkIf cfg.sway.enable {
        enable = true;
        wrapperFeatures.gtk = true;
        package = (if cfg.sway.fx then pkgs.swayfx else pkgs.sway).overrideAttrs (old: {
          buildCommand = ''
            ${old.buildCommand or ""}
            wrapProgram $out/bin/sway \
              ${lib.optionalString cfg.enableNvidia "--add-flags --unsupported-gpu"}
          '';
        });
        xwayland.enable = true;
      };

      programs.scroll = mkIf cfg.scroll.enable {
        enable = true;
        wrapperFeatures.gtk = true;
        package = scroll-flake.packages.${pkgs.stdenv.hostPlatform.system}.default.overrideAttrs (old: {
          buildCommand = ''
            ${old.buildCommand or ""}
            wrapProgram $out/bin/scroll
          '';
        });
        xwayland.enable = true;
      };



      home-manager.sharedModules = [
        {
          # A shared package set does not accept per-user overlays.
          stylix.overlays.enable = mkIf config.home-manager.useGlobalPkgs (mkDefault false);

          minima = {
            osModule          = true;
            enableNvidia      = mkDefault cfg.enableNvidia;
            keybinds          = mkDefault cfg.keybinds;
            terminal.command  = mkDefault cfg.terminal.command;
            theming           = mkDefault cfg.theming;
            session           = mkDefault cfg.session;
            extraPackages     = mkDefault cfg.extraPackages;
            darkTheme         = mkDefault cfg.darkTheme;
            panel             = {
              enable        = mkDefault cfg.panel.enable;
              alwaysVisible = mkDefault cfg.panel.alwaysVisible;
            };
            launcher          = {
              enable   = mkDefault cfg.launcher.enable;
              qalcPath = mkDefault cfg.launcher.qalcPath;
            };
            clipboard.enable  = mkDefault cfg.clipboard.enable;
            calendar.weekStart = mkDefault cfg.calendar.weekStart;
            wallpaper         = {
              enable        = mkDefault cfg.wallpaper.enable;
              engineEnabled = mkDefault cfg.wallpaper.engineEnabled;
              workshopPath  = mkDefault cfg.wallpaper.workshopPath;
              fps           = mkDefault cfg.wallpaper.fps;
              fill          = mkDefault cfg.wallpaper.fill;
              matureContent = mkDefault cfg.wallpaper.matureContent;
              volume        = mkDefault cfg.wallpaper.volume;
            };
            displays          = mkDefault cfg.displays;
            autostart         = mkDefault cfg.autostart;
            specialWorkspaces = mkDefault cfg.specialWorkspaces;
            tex               = mkDefault cfg.tex;
            desktop           = mkDefault cfg.desktop;

            hyprland = {
              enable = cfg.hyprland.enable;
              modifier = mkDefault cfg.hyprland.modifier;
              keyboardLayout = mkDefault cfg.hyprland.keyboardLayout;
              layout = mkDefault cfg.hyprland.layout;
              extraLua = mkDefault cfg.hyprland.extraLua;
              xwaylandAutostart = mkDefault cfg.hyprland.xwaylandAutostart;
              plugins = mkDefault cfg.hyprland.plugins;
            };
            sway = {
              enable = cfg.sway.enable;
              modifier = mkDefault cfg.sway.modifier;
              fx = mkDefault cfg.sway.fx;
              extraConfig = mkDefault cfg.sway.extraConfig;
            };
            scroll = {
              enable = cfg.scroll.enable;
              modifier = mkDefault cfg.scroll.modifier;
              extraConfig = mkDefault cfg.scroll.extraConfig;
            };

            swayConfigFile    = mkDefault cfg.swayConfigFile;
            scrollConfigFile  = mkDefault cfg.scrollConfigFile;
            quickshellPackage = mkDefault cfg.quickshellPackage;
            quickshellStoreDir = mkDefault cfg.quickshellStoreDir;
            matugenConfigFile = mkDefault cfg.matugenConfigFile;
          };
        }
      ];
    })

    (mkIf cfg.tex.enable {
      environment.systemPackages = [
        (pkgs.texlive.withPackages (ps:
          [ ps.${texScheme} ] ++ attrValues (if cfg.tex.packages == null then {} else cfg.tex.packages)
        ))
      ];
    })

    (mkIf (cfg.desktop.xdgPortal) {
      environment.systemPackages = with pkgs; [
        kdePackages.plasma-workspace
      ];
      environment.etc."/xdg/menus/applications.menu".text = builtins.readFile "${pkgs.kdePackages.plasma-workspace}/etc/xdg/menus/plasma-applications.menu";
      xdg.mime.enable = true;
      xdg.portal = {
        enable = true;
        wlr.enable = true;
        extraPortals = [
          pkgs.xdg-desktop-portal-gtk
          pkgs.kdePackages.xdg-desktop-portal-kde
        ];
        config.common.default = [ "kde" "gtk" ];
      };
    })
  ];
}
