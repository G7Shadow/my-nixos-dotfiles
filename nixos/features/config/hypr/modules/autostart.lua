local function hostname()
  local f = io.open("/etc/hostname", "r")
  if not f then return "" end
  local name = f:read("*l") or ""
  f:close()
  return name
end

hl.on("hyprland.start", function()
  local host = hostname()

  if host == "Alpha" then
    -- Noctalia shell (wrapped). Provides bar/launcher/notifications/etc.
    hl.exec_cmd("noctalia")
  else
    -- `quickshell` is the wrapped binary: its PATH carries python3, wallust and the
    -- other tools the shell shells out to. `qs` here is the unwrapped alias from the
    -- upstream package (nix-wrapper-modules links it alongside the wrapper), and
    -- without python3 on PATH the theme switcher (SUPER+T) finds no colorschemes.
    hl.exec_cmd("quickshell")
  end

  hl.exec_cmd("wl-paste --type text --watch cliphist store")
  hl.exec_cmd("wl-paste --type image --watch cliphist store")
  hl.exec_cmd("hypridle")
  hl.exec_cmd("xsettingsd &")
  hl.exec_cmd("hyprctl setcursor macOS 24")
end)
