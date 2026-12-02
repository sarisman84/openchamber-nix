self:
{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.programs.openchamber;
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
  };

  config = lib.mkIf cfg.enable {
    home.packages = [ self.packages.${pkgs.stdenv.hostPlatform.system}.openchamber ];
    home.activation.seedOpenChamberSettings = lib.hm.dag.entryAfter [ "linkGeneration" ] (
      seed cfg.settingsFile ''"''${OPENCHAMBER_DATA_DIR:-$configHome/openchamber}"'' "settings.json"
      + seed cfg.openCodeConfigFile ''"''${OPENCODE_CONFIG_DIR:-$configHome/opencode}"'' "opencode.json"
    );
  };
}
