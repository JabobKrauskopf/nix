{
  pkgs,
  otherPkgs,
  ...
}:

{
  imports = [
    ./hardware-configuration.nix
    ./disks
    ../../common/desktops/main.nix
  ];

  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;

  backup = {
    enable = true;
    time = "12:00";
    paths = [ "/home/jakob" ];
    exclude = [
      "/home/jakob/Downloads"
      "/home/jakob/mod.io"
      "/home/jakob/.cache"
      "/home/jakob/.local/share/Trash"
      "/home/jakob/.local/share/baloo"
      "/home/jakob/.local/share/uv"
      "/home/jakob/.local/share/Steam/steamapps"
      "/home/jakob/.local/share/Steam/ubuntu12_*"
      "/home/jakob/.local/share/Steam/userdata/*/gamerecordings"
      "/home/jakob/.rustup"
      "/home/jakob/.cargo/registry"
      "/home/jakob/.cargo/git"
      "/home/jakob/.npm"
      "/home/jakob/.rembg"
      "/home/jakob/.vscode/extensions"
      "/home/jakob/.config/**/Cache"
      "/home/jakob/.config/**/Code Cache"
      "/home/jakob/.config/**/GPUCache"
      "/home/jakob/.config/**/Service Worker/CacheStorage"
      "node_modules"
      ".venv"
      "__pycache__"
    ];
  };

  # Open ports in the firewall.
  # networking.firewall.allowedTCPPorts = [ ... ];
  # networking.firewall.allowedUDPPorts = [ ... ];
  # Or disable the firewall altogether.
  # networking.firewall.enable = false;

  # This value determines the NixOS release from which the default
  # settings for stateful data, like file locations and database versions
  # on your system were taken. It‘s perfectly fine and recommended to leave
  # this value at the release version of the first install of this system.
  # Before changing this value read the documentation for this option
  # (e.g. man configuration.nix or on https://nixos.org/nixos/options.html).
  system.stateVersion = "26.05"; # Did you read the comment?
}
