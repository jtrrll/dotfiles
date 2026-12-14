{
  config,
  lib,
  pkgs,
  ...
}:
let
  ghostty = config.programs.ghostty;
  palette = {
    dark = "#030202";
    light = "#f7f5f0";
    grey = "#6e6c69";
    muted = "#a8a6a2";
    surface = ghostty.themes.${lib.head ghostty.settings.theme}.background;
    raised = "#3a3938";
    ansi = {
      red = 1;
      green = 2;
      magenta = 5;
      cyan = 6;
      brightRed = 9;
    };
  };
in
{
  config = lib.mkMerge [
    {
      programs.zellij.enable = lib.mkDefault true;
    }
    (lib.mkIf config.programs.zellij.enable {
      home.packages = [ pkgs.watch ];
      programs.zellij = {
        settings.theme = "jtrrll";
        themes.jtrrll = {
          themes.jtrrll =
            let
              component = base: background: {
                inherit base background;
                emphasis_0 = base;
                emphasis_1 = base;
                emphasis_2 = base;
                emphasis_3 = palette.grey;
              };
              colouredText = base: background: {
                inherit base background;
                emphasis_0 = palette.ansi.brightRed;
                emphasis_1 = palette.ansi.cyan;
                emphasis_2 = palette.ansi.green;
                emphasis_3 = palette.ansi.magenta;
              };
            in
            with palette;
            {
              text_unselected = colouredText muted surface // {
                emphasis_3 = light;
              };
              text_selected = colouredText light raised;
              ribbon_unselected = component muted surface;
              ribbon_hover = component light raised;
              ribbon_selected = component dark light;
              table_title = colouredText light surface;
              table_cell_unselected = colouredText light surface;
              table_cell_selected = colouredText light raised;
              list_unselected = colouredText light surface;
              list_selected = colouredText light raised;
              frame_selected = component light surface;
              frame_unselected = component grey surface;
              frame_highlight = component light surface;
              exit_code_success = component light surface;
              exit_code_error = component ansi.red surface;
            };
        };
      };
    })
  ];
}
