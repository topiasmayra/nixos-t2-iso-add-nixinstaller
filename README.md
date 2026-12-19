## NixOS Installers for T2 Macs

This flake can be used to build a NixOS installer that can be used with T2 Macs.

This repo provides three ISOs:
* `t2-iso-minimal`
* `t2-iso-gnome`
* `t2-iso-cosmic`

It is recommended to use `t2-iso-minimal` for installing NixOS. `t2-iso-gnome` can be used to preview what the system will look like after the installation.

Prebuilt installers are available in the [releases page](https://github.com/t2linux/nixos-t2-iso/releases).

As ISO files can be quite large depending on their content, they are split into multiple parts. You can join them with this command after downloading all the files for the variant you want:
```
cat t2-iso-<variant>.iso-part-* > t2-iso-<variant>.iso
```

## Building

You can build with this command:
```
nix build .#packages.x86_64-linux.t2-iso-minimal
```

### Building the COSMIC ISO

Requirements: an x86_64 Linux machine with [Nix](https://nixos.org/download) installed and flakes enabled (`experimental-features = nix-command flakes`).

1. Clone the repo and enter it:
   ```
   git clone https://github.com/t2linux/nixos-t2-iso && cd nixos-t2-iso
   ```
2. Build the ISO (the `https://cache.soopy.moe` substituter is configured by the flake; accept the prompt or pass `--accept-flake-config`):
   ```
   nix build .#packages.x86_64-linux.cosmic --accept-flake-config
   ```
3. The image is in `result/iso/`. Write it to a USB drive:
   ```
   sudo dd if=result/iso/*.iso of=/dev/sdX bs=4M status=progress oflag=sync
   ```
   Replace `/dev/sdX` with your USB device (check with `lsblk`).

To only check that the expression evaluates, run `nix eval .#packages.x86_64-linux.cosmic.drvPath`.

### Installing from the COSMIC ISO

Boot it, open a terminal and run `sudo t2-install`. It asks for the target disk, hostname, username and password, partitions the disk with disko and runs `nixos-install --flake`. The flake is copied to `/etc/nixos`, so after rebooting you can rebuild with `sudo nixos-rebuild switch --flake /etc/nixos#<hostname>`.

The build has to be done in Linux. If you are on macOS, you should do the build in a Linux VM.
