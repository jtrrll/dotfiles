{
  lib,
  ...
}:
{
  imports = [ ../../modules/wrapper/herdr_desktop.nix ];

  config = {
    chat.enable = lib.mkDefault true;
  };
}
