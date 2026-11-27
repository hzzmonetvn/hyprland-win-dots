#!/usr/bin/env bash
set -euo pipefail

action="${1:-}"
win_json="$(hyprctl activewindow -j)"

if [ -z "$win_json" ] || [ "$win_json" = "{}" ]; then
    exit 0
fi

fullscreen_mode="$(printf '%s' "$win_json" | jq -r '.fullscreen // 0')"
is_floating="$(printf '%s' "$win_json" | jq -r '.floating // false')"
mon_id="$(printf '%s' "$win_json" | jq -r '.monitor // 0')"

get_usable_area() {
    local mon_json
    mon_json="$(hyprctl monitors -j | jq --argjson id "$mon_id" '.[] | select(.id == $id)')"
    if [ -z "$mon_json" ]; then
        mon_json="$(hyprctl monitors -j | jq '.[0]')"
    fi
    read -r usable_x usable_y usable_w usable_h < <(printf '%s' "$mon_json" | jq -r '
        ((.width / (.scale // 1)) | floor) as $mw |
        ((.height / (.scale // 1)) | floor) as $mh |
        (.reserved[0] // 0) as $rl |
        (.reserved[1] // 0) as $rt |
        (.reserved[2] // 0) as $rr |
        (.reserved[3] // 0) as $rb |
        [(.x + $rl), (.y + $rt), ($mw - $rl - $rr), ($mh - $rt - $rb)] | @tsv
    ')
    bar_h="$(hyprctl getoption plugin:hyprbars:bar_height -j 2>/dev/null | jq -r '.int // 0')"
    if ! [[ "$bar_h" =~ ^[0-9]+$ ]]; then
        bar_h=0
    fi
}

case "$action" in
    down)
        if [ "$fullscreen_mode" != "0" ]; then
            hyprctl dispatch 'hl.dsp.window.fullscreen({ mode = "maximized", action = "toggle" })'
        elif [ "$is_floating" = "true" ]; then
            read -r win_x win_y win_w win_h < <(printf '%s' "$win_json" | jq -r '[(.at[0] // 0), (.at[1] // 0), (.size[0] // 0), (.size[1] // 0)] | @tsv')
            get_usable_area
            if (( win_w >= usable_w * 90 / 100 && win_h >= usable_h * 90 / 100 )) || (( win_y < usable_y + bar_h )); then
                target_w=$((usable_w * 75 / 100))
                avail_h=$((usable_h > bar_h ? usable_h - bar_h : usable_h))
                target_h=$((avail_h * 78 / 100))
                target_x=$((usable_x + (usable_w - target_w) / 2))
                target_y=$((usable_y + bar_h + (avail_h - target_h) / 2))
                hyprctl dispatch "hl.dsp.window.resize({ x = $target_w, y = $target_h, \"exact\" })"
                hyprctl dispatch "hl.dsp.window.move({ x = $target_x, y = $target_y, \"exact\" })"
            else
                hyprctl dispatch 'hl.dsp.window.move({ workspace = "special:special", follow = false })'
            fi
        else
            hyprctl dispatch 'hl.dsp.window.move({ workspace = "special:special", follow = false })'
        fi
        ;;
    snap-left|snap-right)
        if [ "$fullscreen_mode" != "0" ]; then
            hyprctl dispatch 'hl.dsp.window.fullscreen({ mode = "maximized", action = "toggle" })'
        fi

        if [ "$is_floating" = "true" ]; then
            get_usable_area
            target_y="$usable_y"
            target_h="$usable_h"
            if [ "$bar_h" -gt 0 ] && [ "$usable_h" -gt "$bar_h" ]; then
                target_y=$((usable_y + bar_h))
                target_h=$((usable_h - bar_h))
            fi
            half_w=$((usable_w / 2))
            if [ "$action" = "snap-left" ]; then
                target_x="$usable_x"
            else
                target_x=$((usable_x + half_w))
            fi
            hyprctl dispatch "hl.dsp.window.resize({ x = $half_w, y = $target_h, \"exact\" })"
            hyprctl dispatch "hl.dsp.window.move({ x = $target_x, y = $target_y, \"exact\" })"
        else
            dir="l"
            if [ "$action" = "snap-right" ]; then
                dir="r"
            fi
            hyprctl dispatch "hl.dsp.window.move({ direction = \"$dir\" })"
        fi
        ;;
    *)
        exit 1
        ;;
esac
