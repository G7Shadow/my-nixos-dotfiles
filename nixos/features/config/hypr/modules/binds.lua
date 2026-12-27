local mainMod  = "SUPER"
local terminal = "kitty --single-instance"

local function hostname()
  local f = io.open("/etc/hostname", "r")
  if not f then return "" end
  local name = f:read("*l") or ""
  f:close()
  return name
end

local host = hostname()
local noctalia = host == "Alpha"

local function shell(cmd)
  return hl.dsp.exec_cmd(cmd)
end

local function noctalia_ipc(call)
  return shell("noctalia ipc call " .. call)
end

hl.bind(mainMod .. " + Return", shell(terminal))
hl.bind(mainMod .. " + Q", hl.dsp.window.close())
hl.bind(mainMod .. " + M", hl.dsp.exit())
hl.bind(mainMod .. " + E", shell("thunar"))
hl.bind(mainMod .. " + V", hl.dsp.window.float({ action = "toggle" }))
if noctalia then
  hl.bind(mainMod .. " + SHIFT + L", noctalia_ipc("lockScreen lock"))
  hl.bind(mainMod .. " + R", noctalia_ipc("launcher toggle"))
else
  hl.bind(mainMod .. " + SHIFT + L", hl.dsp.global("quickshell:lock"))
  hl.bind(mainMod .. " + R", hl.dsp.global("quickshell:launcher"))
end
hl.bind(mainMod .. " + P", hl.dsp.window.pseudo())
hl.bind(mainMod .. " + J", hl.dsp.layout("togglesplit"))

-- Master layout
hl.bind(mainMod .. " + SHIFT + M", hl.dsp.layout("addmaster"))
hl.bind(mainMod .. " + CTRL + M", hl.dsp.layout("removemaster"))
hl.bind(mainMod .. " + equal", hl.dsp.layout("mfact +0.05"))
hl.bind(mainMod .. " + minus", hl.dsp.layout("mfact -0.05"))
hl.bind(mainMod .. " + SHIFT + Return", hl.dsp.layout("swapwithmaster master"))
hl.bind(mainMod .. " + F", hl.dsp.layout("focusmaster"))
hl.bind(mainMod .. " + Tab", hl.dsp.layout("cyclenext"))
hl.bind(mainMod .. " + SHIFT + Tab", hl.dsp.layout("cycleprev"))
hl.bind(mainMod .. " + O", hl.dsp.layout("orientationnext"))

-- Focus
hl.bind(mainMod .. " + l", hl.dsp.focus({ direction = "l" }))
hl.bind(mainMod .. " + h", hl.dsp.focus({ direction = "r" }))
hl.bind(mainMod .. " + k", hl.dsp.focus({ direction = "u" }))
hl.bind(mainMod .. " + j", hl.dsp.focus({ direction = "d" }))

-- Workspaces
for i = 1, 10 do
  local key = i % 10
  hl.bind(mainMod .. " + " .. key, hl.dsp.focus({ workspace = i }))
  hl.bind(mainMod .. " + SHIFT + " .. key, hl.dsp.window.move({ workspace = i }))
end

-- Special workspace (scratchpad)
hl.bind(mainMod .. " + S", hl.dsp.workspace.toggle_special("magic"))
hl.bind(mainMod .. " + SHIFT + S", hl.dsp.window.move({ workspace = "special:magic" }))

-- Scroll workspaces
hl.bind(mainMod .. " + mouse_down", hl.dsp.focus({ workspace = "e+1" }))
hl.bind(mainMod .. " + mouse_up", hl.dsp.focus({ workspace = "e-1" }))

-- Move/resize with mouse
hl.bind(mainMod .. " + mouse:272", hl.dsp.window.drag(), { mouse = true })
hl.bind(mainMod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })

-- Shell panels
if noctalia then
  hl.bind("SUPER + Space", noctalia_ipc("launcher toggle"))
  hl.bind("SUPER + comma", noctalia_ipc("settings toggle"))
  hl.bind("SUPER + C", noctalia_ipc("calendar toggle"))
  hl.bind("CTRL + ALT + Delete", noctalia_ipc("sessionMenu toggle"))
  hl.bind("CTRL + ALT + L", noctalia_ipc("lockScreen lock"))
  hl.bind("SUPER + A", noctalia_ipc("controlCenter toggle"))
  hl.bind("SUPER + N", noctalia_ipc("notifications toggleHistory"))

  -- Media keys (wpctl/brightnessctl; Noctalia shows OSD)
  hl.bind("XF86AudioRaiseVolume", shell("wpctl set-volume -l 1.4 @DEFAULT_AUDIO_SINK@ 5%+"), { locked = true, repeating = true })
  hl.bind("XF86AudioLowerVolume", shell("wpctl set-volume -l 1.4 @DEFAULT_AUDIO_SINK@ 5%-"), { locked = true, repeating = true })
  hl.bind("XF86AudioMute", shell("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"), { locked = true, repeating = true })
  hl.bind("XF86MonBrightnessUp", shell("brightnessctl set 5%+"), { locked = true, repeating = true })
  hl.bind("XF86MonBrightnessDown", shell("brightnessctl set 5%-"), { locked = true, repeating = true })
else
  hl.bind("SUPER + Space", hl.dsp.global("quickshell:launcher"))
  hl.bind("SUPER + T", hl.dsp.global("quickshell:theme"))
  hl.bind("SUPER + SHIFT + T", hl.dsp.global("quickshell:wallpaper"))
  hl.bind("SUPER + comma", hl.dsp.global("quickshell:settings"))
  hl.bind("SUPER + C", hl.dsp.global("quickshell:calendar"))
  hl.bind("CTRL + ALT + Delete", hl.dsp.global("quickshell:logout"))
  hl.bind("CTRL + ALT + L", hl.dsp.global("quickshell:lock"))
  hl.bind("SUPER + N", hl.dsp.global("quickshell:nightlight"))
  hl.bind("SUPER + A", hl.dsp.global("quickshell:controlcenter"))

  -- Media keys (quickshell, locked + repeating)
  hl.bind("XF86AudioRaiseVolume", hl.dsp.global("quickshell:volumeUp"), { locked = true, repeating = true })
  hl.bind("XF86AudioLowerVolume", hl.dsp.global("quickshell:volumeDown"), { locked = true, repeating = true })
  hl.bind("XF86AudioMute", hl.dsp.global("quickshell:volumeMute"), { locked = true, repeating = true })
  hl.bind("XF86MonBrightnessUp", hl.dsp.global("quickshell:brightnessUp"), { locked = true, repeating = true })
  hl.bind("XF86MonBrightnessDown", hl.dsp.global("quickshell:brightnessDown"), { locked = true, repeating = true })
end

hl.bind("XF86AudioMicMute", shell("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"),
  { locked = true, repeating = true })

hl.bind("XF86AudioNext", shell("playerctl next"), { locked = true })
hl.bind("XF86AudioPause", shell("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPlay", shell("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPrev", shell("playerctl previous"), { locked = true })
