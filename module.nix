{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.services.loom;
in
{
  options.services.loom = {
    enable = lib.mkEnableOption "AMD Loom CLI tools, hardware permissions, and optional loom-serve daemon";

    package = lib.mkOption {
      type = lib.types.package;
      default = pkgs.hrx-loom or (pkgs.python3Packages.callPackage ./package.nix { });
      defaultText = lib.literalExpression "pkgs.hrx-loom";
      description = "The hrx-loom package to use.";
    };

    users = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [ ];
      description = "Users to add to the render and video groups for /dev/kfd and /dev/dri access.";
    };

    enableXdnaUdev = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = "Install udev rule granting the render group rw access to AMD XDNA NPU devices (/dev/accel/accel*).";
    };

    serve = {
      enable = lib.mkEnableOption "loom-serve systemd service";

      listen = lib.mkOption {
        type = lib.types.str;
        default = "127.0.0.1:8080";
        description = "Address and port for loom-serve to listen on.";
      };

      device = lib.mkOption {
        type = lib.types.str;
        default = "amdgpu://?completion_spin_ns=4294967295";
        description = "Loom HAL device URI (defaults to active-wait amdgpu for low-latency Strix Halo / RDNA inference).";
      };

      models = lib.mkOption {
        type = lib.types.listOf lib.types.str;
        default = [ ];
        example = [ "/var/lib/loom/models/Qwen3-0.6B/model.json" ];
        description = "Optional model.json or serve.json paths to load at startup. Additional models can be registered dynamically via POST /v1/models/register.";
      };

      extraArgs = lib.mkOption {
        type = lib.types.listOf lib.types.str;
        default = [ ];
        example = [ "--workers=8" "--pool_backing=fixed" ];
        description = "Extra CLI arguments passed to loom-serve.";
      };
    };
  };

  config = lib.mkIf cfg.enable {
    environment.systemPackages = [ cfg.package ];

    hardware.graphics.enable = lib.mkDefault true;

    users.users = lib.genAttrs cfg.users (_: {
      extraGroups = [ "render" "video" ];
    });

    services.udev.extraRules = lib.mkIf cfg.enableXdnaUdev ''
      KERNEL=="accel*", SUBSYSTEM=="accel", GROUP="render", MODE="0660"
    '';

    systemd.services.loom-serve = lib.mkIf cfg.serve.enable {
      description = "AMD Loom Model Inference Server";
      after = [ "network.target" ];
      wantedBy = [ "multi-user.target" ];

      environment = {
        HOME = "/var/lib/loom";
        XDG_CACHE_HOME = "/var/cache/loom";
        HF_HOME = "/var/lib/loom/huggingface";
      };

      serviceConfig = {
        ExecStart = lib.escapeShellArgs (
          [
            "${cfg.package}/bin/loom-serve"
            "--device=${cfg.serve.device}"
            "--listen=${cfg.serve.listen}"
          ]
          ++ map (m: "--model=${m}") cfg.serve.models
          ++ cfg.serve.extraArgs
        );
        DynamicUser = true;
        SupplementaryGroups = [ "render" "video" ];
        StateDirectory = "loom";
        CacheDirectory = "loom";
        Restart = "on-failure";
        RestartSec = "5s";
      };
    };
  };
}
