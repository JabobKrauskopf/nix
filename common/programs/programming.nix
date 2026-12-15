{
  pkgs,
  inputs,
  otherPkgs,
  ...
}:

{
  imports = [
    ./docker.nix
    ./python.nix
    ./rust.nix
  ];

  environment.systemPackages =
    with pkgs;
    with otherPkgs;
    [
      nixpkgs-unstable.claude-code
      inputs.git-private.packages.${pkgs.stdenv.hostPlatform.system}.default
      uv
    ];

  environment.sessionVariables = {
    SSL_CERT_FILE = "/etc/ssl/certs/ca-certificates.crt";
  };
}
