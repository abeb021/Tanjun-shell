---@module 'hl'

hl.window_rule({
    match = { class = "org.telegram.desktop", title = "Media viewer" },
    float = true,
    size = "70% 70%",
    center = true,
})

hl.window_rule({
    match = { class = "xdg-desktop-portal-gtk" },
    float = true,
    center = true,
    size = "(monitor_w*0.5) (monitor_h*0.5)",
})

hl.window_rule({
    match = { title = "^(File Upload|Open|Save|Select|Library|.* - Open File|.* - Save File)$" },
    float = true,
    center = true,
    size = "(monitor_w*0.5) (monitor_h*0.5)",
})

hl.window_rule({
    match = { class = "mpv" },
    float = true,
    stay_focused = true,
})

-- Zoom's meeting surface is an alpha XWayland window. Inactive opacity
-- and blur punch a hole through the call UI and the camera tile.
hl.window_rule({
    name = "zoom-opaque",
    match = { class = "[Zz]oom" },
    opacity = "1 override 1 override 1 override",
    no_blur = true,
})

hl.window_rule({
    match = { title = "Picture-in-Picture" },
    float = true,
})

hl.window_rule({
    match = { title = "Yazi" },
    float = true,
    size = "70% 70%",
    center = true,
})

hl.layer_rule({
    match = { namespace = "hyprpicker" },
    no_anim = true,
})

hl.layer_rule({
    match = { namespace = "selection" },
    no_anim = true,
})

for _, ns in ipairs({
    "tanjun-bar",
    "tanjun-sidebar",
    "tanjun-launcher",
    "tanjun-clipboard",
    "tanjun-overview",
    "tanjun-settings",
    "tanjun-polkit",
    "tanjun-osd",
    "tanjun-toast",
    "tanjun-bar-drag",
    "tanjun-pop-away",
}) do
    hl.layer_rule({
        match = { namespace = ns },
        no_anim = true,
    })
end

-- The bar, its menus and the drawer are frosted: blur what is actually behind
-- them instead of what is behind the window. ignore_alpha keeps the fully
-- transparent parts of those full-screen surfaces sharp, so only the material
-- itself gets the backdrop blur.
for _, ns in ipairs({ "tanjun-bar", "tanjun-sidebar" }) do
    hl.layer_rule({
        match = { namespace = ns },
        blur = true,
        ignore_alpha = 0.05,
    })
end
