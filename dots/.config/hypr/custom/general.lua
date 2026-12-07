hl.config({
    input = {
        kb_layout = "us,ru",
        kb_variant = ",",
        kb_options = "grp:caps_toggle",
        accel_profile = "flat",
        force_no_accel = true,
        sensitivity = 0.4,
    },
    misc = {
        focus_on_activate = false,
    },
})

require("custom.workspaces")
