---@module 'hl'

hl.on("hyprland.start", function()
    -- Idle lives in the shell (shell/services/Idle.qml), not a compositor daemon.
    -- hyprsunset is the gamma daemon the shell drives over hyprctl.
    hl.exec_cmd("python3 ~/.local/share/tanjun/shell/scripts/tanjun-paint.py restore & quickshell & hyprsunset")
    hl.exec_cmd("wl-paste --type text --watch cliphist store")
    hl.exec_cmd("wl-paste --type image --watch cliphist store")
end)
