{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.programs.bottom;
  format = pkgs.formats.toml { };
  hasConfig = cfg.settings != { } || cfg.themeFile != null;
  settingsFile = format.generate "bottom.toml" cfg.settings;
  configFile =
    if cfg.themeFile == null then
      settingsFile
    else
      pkgs.concatText "bottom.toml" [
        settingsFile
        cfg.themeFile
      ];
in
{
  options.programs.bottom = {
    enable = lib.mkEnableOption "bottom, a cross-platform graphical process/system monitor";

    package = lib.mkPackageOption pkgs "bottom" { };

    settings = lib.mkOption {
      type = format.type;
      default = { };
      example = {
        flags = {
          avg_cpu = true;
          temperature_type = "c";
        };
      };
      description = ''
        Configuration written to `bottom.toml`.
        See <https://bottom.pages.dev/stable/configuration/config-file/> for supported options.
      '';
    };

    themeFile = lib.mkOption {
      type = lib.types.nullOr lib.types.path;
      default = null;
      description = ''
        Optional TOML file with `[styles]` tables appended to the generated settings.
        When set, `settings` should not define `styles` itself.
      '';
    };

    finalPackage = lib.mkOption {
      type = lib.types.package;
      readOnly = true;
      visible = false;
      description = "The configured bottom package.";
    };
  };

  config = lib.mkIf cfg.enable {
    programs.bottom.finalPackage =
      if hasConfig then
        pkgs.symlinkJoin {
          name = "${lib.getName cfg.package}-configured-${lib.getVersion cfg.package}";
          paths = [ cfg.package ];
          nativeBuildInputs = [ pkgs.makeWrapper ];
          preferLocalBuild = true;
          postBuild = ''
            rm $out/bin/btm
            makeWrapper ${lib.getExe' cfg.package "btm"} $out/bin/btm \
              --inherit-argv0 \
              --add-flags ${lib.escapeShellArg "--config_location ${configFile}"}
          '';
          inherit (cfg.package) meta;
        }
      else
        cfg.package;

    environment.systemPackages = [ cfg.finalPackage ];
  };

  meta.maintainers = with lib.maintainers; [ greyxp1 ];
}
