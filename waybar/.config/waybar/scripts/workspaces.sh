#!/usr/bin/env bash
# One clickable workspace button for waybar.
#
# Why this exists: waybar's hyprland/workspaces module activates a workspace by
# sending the legacy IPC string "dispatch workspace <name>". Hyprland 0.56 with
# a Lua config evaluates that as Lua -- "return hl.dispatch(workspace 3)" -- and
# rejects it as a syntax error, so clicks silently did nothing. Here the click
# command is ours to choose, and it uses the form that works:
#     hyprctl dispatch 'hl.dsp.focus{workspace=N}'
#
# Usage: workspaces.sh <index>     prints waybar JSON for that workspace
#
# The state cache is shared by all ten module instances and refreshed at most
# once a second, so the whole strip costs ~2 hyprctl calls/sec regardless of
# how many buttons are polling.
set -u

idx="${1:?usage: workspaces.sh <index>}"
cache="${XDG_RUNTIME_DIR:-/tmp}/waybar-ws.state"
# Cache age in ms. Only meant to coalesce the burst of ten executions that one
# event triggers -- not to rate-limit real changes.
cache_age_ms() {
    [ -f "$cache" ] || { echo 999999; return; }
    local mt
    mt=$(date -r "$cache" +%s%N 2>/dev/null) || { echo 999999; return; }
    echo $(( ( $(date +%s%N) - mt ) / 1000000 ))
}

if [ "$(cache_age_ms)" -gt 200 ]; then
    {
        hyprctl -j monitors   | jq -r '.[] | select(.focused) | "F \(.activeWorkspace.id)"'
        hyprctl -j workspaces | jq -r '.[] | select(.id > 0) | "W \(.id) \(.windows)"'
    } > "$cache.tmp" 2>/dev/null && mv "$cache.tmp" "$cache"
fi

state=empty
if [ -f "$cache" ]; then
    while read -r tag a b; do
        case "$tag" in
            F) [ "$a" = "$idx" ] && state=focused ;;
            W) if [ "$a" = "$idx" ] && [ "${b:-0}" -gt 0 ] && [ "$state" != focused ]; then
                   state=occupied
               fi ;;
        esac
    done < "$cache"
fi

case "$idx" in
    1)  label="壹" ;;
    2)  label="贰" ;;
    3)  label="叁" ;;
    4)  label="肆" ;;
    5)  label="伍" ;;
    6)  label="陆" ;;
    7)  label="柒" ;;
    8)  label="捌" ;;
    9)  label="玖" ;;
    10) label="拾" ;;
    *)  label="$idx" ;;
esac

printf '{"text": "%s", "class": "%s", "tooltip": "workspace %s\\n%s"}\n' \
    "$label" "$state" "$idx" "$state"
