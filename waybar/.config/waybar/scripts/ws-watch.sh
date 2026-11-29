#!/usr/bin/env bash
# Push workspace-button updates to waybar the moment Hyprland reports a change,
# instead of letting the buttons poll on a timer.
#
# waybar's custom modules refresh when they receive SIGRTMIN+N and were
# configured with "signal": N. So this just watches Hyprland's event socket and
# fires that signal on anything that can change the strip.
set -u

sig=8
sock="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}/hypr/${HYPRLAND_INSTANCE_SIGNATURE:-}/.socket2.sock"

# single instance, tracked by pidfile. (Do NOT pkill by command line here: the
# launcher's own shell cmdline contains this script's path, so a pattern match
# can kill the very shell that is starting us.)
pidfile="${XDG_RUNTIME_DIR:-/tmp}/waybar-ws-watch.pid"
if [ -f "$pidfile" ]; then
    old=$(cat "$pidfile" 2>/dev/null)
    [ -n "${old:-}" ] && kill "$old" 2>/dev/null
fi
echo "$$" > "$pidfile"
trap 'rm -f "$pidfile"' EXIT INT TERM

refresh() {
    pkill -RTMIN+"$sig" -x waybar 2>/dev/null
}

while :; do
    if [ -S "$sock" ]; then
        socat -u "UNIX-CONNECT:$sock" - 2>/dev/null | while IFS= read -r line; do
            case "${line%%>>*}" in
                workspace|workspacev2|createworkspace|destroyworkspace|moveworkspace|\
                renameworkspace|openwindow|closewindow|movewindow|activewindow|focusedmon)
                    refresh
                    ;;
            esac
        done
    fi
    # socket missing or the compositor restarted: wait and reconnect
    sleep 1
done
