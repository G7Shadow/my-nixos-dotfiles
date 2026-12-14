hl.on("hyprland.start", function()
  -- `quickshell` is the wrapped binary: its PATH carries python3, wallust and the
  -- other tools the shell shells out to. `qs` here is the unwrapped alias from the
  -- upstream package (nix-wrapper-modules links it alongside the wrapper), and
  -- without python3 on PATH the theme switcher (SUPER+T) finds no colorschemes.
  hl.exec_cmd("quickshell")
  hl.exec_cmd("wl-paste --type text --watch cliphist store")
  hl.exec_cmd("wl-paste --type image --watch cliphist store")
  hl.exec_cmd("hypridle")
  hl.exec_cmd("xsettingsd &")
  hl.exec_cmd("hyprctl setcursor macOS 24")
end)
