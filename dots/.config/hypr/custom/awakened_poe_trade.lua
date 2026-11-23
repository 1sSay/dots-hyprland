-- Awakened PoE Trade must run with --ozone-platform=x11 (see CUSTOM.md).
-- Let electron-overlay-window manage input/focus and positioning itself.
hl.window_rule({
    name = "awakened-poe-trade-overlay",
    match = { class = "^(awakened-poe-trade|Awakened-poe-trade|Awakened PoE Trade)$" },
    float = true,
    border_size = 0,
    rounding = 0,
    no_blur = true,
    no_shadow = true,
    no_anim = true,
    no_follow_mouse = false,
    focus_on_activate = true,
    dim_around = false,
    opacity = "1.0 override 1.0 override 1.0 override",
})

-- Allow the overlay library to return focus to PoE even when the global
-- misc.focus_on_activate setting is disabled.
hl.window_rule({
    name = "path-of-exile-overlay-focus-return",
    match = { class = "^(steam_app_238960|[Pp]ath[Oo]f[Ee]xile[Ss]team\\.exe|[Pp]ath[Oo]f[Ee]xile\\.exe)$" },
    focus_on_activate = true,
})
