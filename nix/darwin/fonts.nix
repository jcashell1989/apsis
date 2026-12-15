{
  pkgs,
  ...
}:
{
  fonts.packages = import ../fonts.nix pkgs;
}
