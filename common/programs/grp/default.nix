{ pkgs, ... }:

{
  environment.systemPackages = [
    (pkgs.writeShellScriptBin "grp" (builtins.readFile ./grp.sh))
  ];
}
