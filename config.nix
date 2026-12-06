{
  config,
  lib,
  pkgs,
  ...
}:

with lib;
let
  cfg = config.minima;

  primaryOutput = let
    displays = mapAttrsToList (name: value: { inherit name; } // value) cfg.displays;
    primary = findFirst (d: d.primary) null displays;
    origin = findFirst (d: d.position.x == 0 && d.position.y == 0) null displays;
  in
    if primary != null then primary.name
    else if origin != null then origin.name
    else if displays != [] then (head displays).name
    else "";

  quickshellStoreDir = pkgs.runCommand "quickshell-config" { src = ./shell; } ''
    mkdir -p $out
    cd $src
    shopt -s dotglob
    for f in *; do
      cp -r "$f" $out/
    done
    chmod -R u+rw $out
  '';

  minimaConfigJson = pkgs.writeText "minima-config.json" (
    builtins.toJSON {
      system = {
        wm = if wm == null then "sway" else wm;
        matugenConfigPath = "${matugenConfigFile}";
        matugenBin = "${cfg.matugen.package}/bin/matugen";
        primaryOutput = primaryOutput;
        nixDisplays = builtins.attrNames cfg.displays;
      };
      theme = {
        darkTheme = cfg.darkTheme;
      };
      panel = {
        enabled = cfg.panel.enable;
        top = true;
        panelAlwaysVisible = cfg.panel.alwaysVisible;
      };
      calendar = {
        weekStart = cfg.calendar.weekStart;
      };
      launcher = {
        enabled = cfg.launcher.enable;
        qalcPath = cfg.launcher.qalcPath;
      };
      clipboard = {
        enabled = cfg.clipboard.enable;
      };
      wallpaper = {
        enabled = cfg.wallpaper.enable;
        engineEnabled = cfg.wallpaper.engineEnabled;
        enginePath = "${pkgs.linux-wallpaperengine}/bin/linux-wallpaperengine";
        workshopPath = cfg.wallpaper.workshopPath;
        fps = cfg.wallpaper.fps;
        fill = cfg.wallpaper.fill;
        matureContent = cfg.wallpaper.matureContent;
        volume = cfg.wallpaper.volume;
      };
    }
  );

  matugenTemplateFile = pkgs.writeText "quickshell.template.json" (
    builtins.readFile ./config/matugen/quickshell.template.json
  );

  matugenConfigFile = pkgs.writeText "matugen-config.toml" ''
    [config]
    mode = "${cfg.matugen.mode}"

    [templates.quickshell]
    input_path = "${matugenTemplateFile}"
    output_path = "~/.config/minima/colors.json"

    [colors]
    source = "${cfg.matugen.sourceColor}"
    scheme = "${cfg.matugen.scheme}"
  '';

  wm =
    if cfg.hyprland.enable then
      "hyprland"
    else if cfg.sway.enable then
      (if cfg.sway.fx then "swayfx" else "sway")
    else if cfg.scroll.enable then
      "scroll"
    else
      null;

  # Only the script path enters compositor config; shell syntax stays in the script.
  terminalLauncher =
    if cfg.terminal.command == null then null else pkgs.writeShellScript "minima-terminal" cfg.terminal.command;

  mkSwayConfig = import ./config/sway/config.nix {
    inherit
      cfg
      pkgs
      lib
      terminalLauncher
      ;
  };
  mkHyprlandConfig = import ./config/hyprland/hyprland.nix {
    inherit
      cfg
      pkgs
      lib
      terminalLauncher
      ;
  };
in
{
  config = mkIf cfg.enable {
    minima.hyprland.enable = mkIf (cfg.sway.enable || cfg.scroll.enable) (mkDefault false);
    minima.sway.enable = mkIf cfg.sway.fx (mkDefault true);

    minima.swayConfigFile = mkIf cfg.sway.enable (
      mkSwayConfig (if cfg.sway.fx then "swayfx" else "sway") cfg.sway.extraConfig
    );
    minima.scrollConfigFile = mkIf cfg.scroll.enable (mkSwayConfig "scroll" cfg.scroll.extraConfig);
    minima.hyprlandLua = mkIf cfg.hyprland.enable mkHyprlandConfig;

    minima.quickshellStoreDir = quickshellStoreDir;
    minima.minimaConfigFile = "${minimaConfigJson}";
    minima.matugenConfigFile = matugenConfigFile;
  };
}
