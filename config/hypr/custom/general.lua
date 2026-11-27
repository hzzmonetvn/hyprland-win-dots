-- Custom general configuration
hl.config({
    general = {
        resize_on_border = true,
        extend_border_grab_area = 14,
        hover_icon_on_border = true,
        snap = {
            enabled = true,
            window_gap = 10,
            monitor_gap = 10,
            respect_gaps = true,
        },
    },
    input = {
        -- Click a window to focus & raise it (like Windows), while still allowing hover-scroll
        follow_mouse = 2,
    },
    decoration = {
        blur = {
            size = 6,
            passes = 2
        }
    }
})
