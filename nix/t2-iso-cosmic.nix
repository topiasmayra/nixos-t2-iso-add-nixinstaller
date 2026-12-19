{
  config,
  lib,
  pkgs,
  modulesPath,
  disko,
  ...
}:

let
  diskoPkg = disko.packages.${pkgs.stdenv.hostPlatform.system}.disko;
  t2-install = pkgs.writeShellApplication {
    name = "t2-install";
    runtimeInputs = [
      pkgs.gum
      pkgs.util-linux
      diskoPkg
      pkgs.git
      pkgs.coreutils
      pkgs.gnused
      config.system.build.nixos-install
      config.system.build.nixos-enter
      config.system.build.nixos-generate-config
    ];
    text = ''
      if [ "$(id -u)" -ne 0 ]; then
        echo "Run as root: sudo t2-install" >&2
        exit 1
      fi

      gum style --bold "T2 Mac NixOS installer"

      mapfile -t disks < <(lsblk -dpno NAME,SIZE,MODEL -e 7,11 | sed 's/  */ /g')
      if [ "''${#disks[@]}" -eq 0 ]; then
        echo "No disks found" >&2
        exit 1
      fi
      choice=$(gum choose --header "Select the target disk" "''${disks[@]}")
      disk=''${choice%% *}

      hostname=$(gum input --placeholder "hostname" --value "nixos" --header "Hostname")
      username=$(gum input --placeholder "username" --header "Username")
      password=$(gum input --password --placeholder "password" --header "Password")

      if ! [[ $hostname =~ ^[a-zA-Z0-9]([a-zA-Z0-9-]*[a-zA-Z0-9])?$ ]]; then
        echo "Invalid hostname" >&2
        exit 1
      fi
      if ! [[ $username =~ ^[a-z_][a-z0-9_-]*$ ]]; then
        echo "Invalid username" >&2
        exit 1
      fi
      if [ -z "$password" ]; then
        echo "Password must not be empty" >&2
        exit 1
      fi

      gum confirm "ALL DATA on $disk will be erased. Continue?" || exit 1

      rm -rf /tmp/t2-install
      cp -rL /etc/t2-install-template /tmp/t2-install
      chmod -R u+w /tmp/t2-install
      sed -i \
        -e "s|@DISK@|$disk|g" \
        -e "s|@HOSTNAME@|$hostname|g" \
        -e "s|@USERNAME@|$username|g" \
        /tmp/t2-install/flake.nix /tmp/t2-install/disko.nix /tmp/t2-install/configuration.nix

      disko --mode destroy,format,mount --yes-wipe-all-disks /tmp/t2-install/disko.nix

      nixos-generate-config --no-filesystems --root /mnt
      cp /mnt/etc/nixos/hardware-configuration.nix /tmp/t2-install/hardware-configuration.nix

      nixos-install --flake "/tmp/t2-install#$hostname" --no-root-passwd
      printf '%s:%s\n' "$username" "$password" | nixos-enter --root /mnt -c chpasswd

      rm -rf /mnt/etc/nixos
      mkdir -p /mnt/etc/nixos
      cp -rT /tmp/t2-install /mnt/etc/nixos

      gum style --bold "Installation complete. Reboot, then rebuild with:"
      echo "  sudo nixos-rebuild switch --flake /etc/nixos#$hostname"
    '';
  };
in
{
  imports = [
    "${modulesPath}/installer/cd-dvd/installation-cd-minimal.nix"
    ./common.nix
  ];

  services.displayManager.cosmic-greeter.enable = true;
  services.desktopManager.cosmic.enable = true;
  services.displayManager.autoLogin = {
    enable = true;
    user = "nixos";
  };
  services.system76-scheduler.enable = true;

  services.pulseaudio.enable = lib.mkForce false;
  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    pulse.enable = true;
    alsa.enable = true;
  };

  networking.networkmanager.enable = true;
  networking.wireless.enable = lib.mkForce false;

  nix.settings.experimental-features = [
    "nix-command"
    "flakes"
  ];

  environment.systemPackages = with pkgs; [
    gum
    diskoPkg
    git
    neovim
    btop
    curl
    pciutils
    usbutils
    parted
    firefox
    t2-install
  ];

  environment.etc."t2-install-template".source = ./install-template;

  isoImage.edition = lib.mkForce "t2-cosmic";
}
