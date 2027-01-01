{
  lib,
  ...
}:
{
  imports = [ ./module.nix ];

  config = {
    chat.enable = lib.mkDefault true;
  };
}
