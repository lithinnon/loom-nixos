# loom-nixos

Standalone Nix flake for AMD Loom (`hrx-loom` `0.3.0`) on NixOS—packaged from the prebuilt PyPI wheel (~61 MiB NAR, zero ROCm/LLVM dependencies).

## Quick Try

```bash
nix run . -- --version
nix shell . -c amdf-info --format=json
nix shell . -c loom-fetch --list
```

## NixOS Integration

Add to your `flake.nix` inputs:

```nix
loom-nixos.url = "github:lithinnon/loom-nixos";
```

Then import the NixOS module in your configuration (adding `overlays.default` is optional, only needed if you want `pkgs.hrx-loom` available elsewhere):

```nix
{ inputs, ... }:
{
  imports = [ inputs.loom-nixos.nixosModules.default ];
  # nixpkgs.overlays = [ inputs.loom-nixos.overlays.default ];

  services.loom = {
    enable = true;
    users = [ "alice" ];
    enableXdnaUdev = true; # for /dev/accel/accel* (XDNA 2 NPU)

    # Optional background loom-serve daemon:
    # serve.enable = true;
  };
}
```

## Storage-Minimal Model Fetching

Use `--materialize=symlink` so `loom-fetch` symlinks into `~/.cache/huggingface/hub` instead of duplicating multi-GB weights:

```bash
loom-fetch huggingface:loom-fun/unsloth-Qwen3-0.6B-loom \
  --materialize=symlink \
  --output=~/models/Qwen3-0.6B
```
