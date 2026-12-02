self:
{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.programs.openchamber;
  openchamber = self.packages.${pkgs.stdenv.hostPlatform.system}.openchamber;
  seedOption =
    name:
    lib.mkOption {
      type = lib.types.nullOr lib.types.path;
      default = null;
      description = "Initial ${name} file. Copied only if absent; subsequent edits belong to the user. Do not include secrets in store-backed sources.";
    };
  seed =
    source: directory: filename:
    lib.optionalString (source != null) ''
      (
        configHome=${lib.escapeShellArg config.xdg.configHome}
        configHome="''${XDG_CONFIG_HOME:-$configHome}"
        dir=${directory}
        target="$dir/${filename}"
        if [[ ! -e "$target" && ! -L "$target" ]]; then
          run mkdir -p -m 700 -- "$dir"
          run install -m 600 -- ${lib.escapeShellArg "${source}"} "$target"
        fi
      )
    '';
in
{
  options.programs.openchamber = {
    enable = lib.mkEnableOption "OpenChamber with user-writable configuration";
    settingsFile = seedOption "OpenChamber settings.json";
    openCodeConfigFile = seedOption "OpenCode opencode.json";
    desktop = lib.mkOption {
      type = lib.types.submodule ({
        options = {
          # Not lib.mkEnableOption: in current nixpkgs it defaults to
          # false, and the shortcut should appear as soon as the module is
          # enabled.
          enable = lib.mkOption {
            default = true;
            type = lib.types.bool;
            description = "Create a desktop shortcut (application-menu entry) that opens the OpenChamber web UI in the default browser.";
          };
          url = lib.mkOption {
            type = lib.types.str;
            default = "http://127.0.0.1:3000";
            description = "URL the shortcut opens in the default browser. Match it to the host and port your `openchamber serve` instance listens on (the upstream default port is 3000).";
          };
        };
      });
      default = { };
      description = "Desktop shortcut (application-menu entry) for the OpenChamber web UI, for desktop environments such as KDE Plasma.";
    };
  };

  config = lib.mkIf cfg.enable {
    home.packages = [ openchamber ];
    home.activation.seedOpenChamberSettings = lib.hm.dag.entryAfter [ "linkGeneration" ] (
      seed cfg.settingsFile ''"''${OPENCHAMBER_DATA_DIR:-$configHome/openchamber}"'' "settings.json"
      + seed cfg.openCodeConfigFile ''"''${OPENCODE_CONFIG_DIR:-$configHome/opencode}"'' "opencode.json"
    );
    # The xdg.desktopEntries submodule has no `enable` option, so the whole
    # entry is added conditionally.
    xdg.desktopEntries = lib.mkMerge [
      (lib.mkIf cfg.desktop.enable {
        openchamber = {
          name = "OpenChamber";
          comment = "Web UI for OpenCode sessions";
          exec = "xdg-open ${cfg.desktop.url}";
          icon = "${openchamber.core}/share/icons/hicolor/512x512/apps/openchamber.png";
          categories = [ "Development" ];
          settings = {
            Keywords = "openchamber;opencode;agent;";
          };
        };
      })
    ];
  };
}
