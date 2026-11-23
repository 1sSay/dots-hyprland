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
    no_follow_mouse = true,
    dim_around = false,
    opacity = "1.0 override 1.0 override 1.0 override",
})
