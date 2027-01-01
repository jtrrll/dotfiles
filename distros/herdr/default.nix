{
  lib,
  ...
}:
{
  imports = [ ../../modules/wrapper/herdr_desktop ];

  config = {
    chat.enable = lib.mkDefault true;
  };
}
