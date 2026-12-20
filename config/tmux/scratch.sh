#!/usr/bin/env bash
set -u

self="$HOME/.config/tmux/scratch.sh"

case "$1" in
open)
  sess="$2" win="$3" path="$4" client="$5"
  [[ "$sess" == _scratch_* ]] && exec tmux detach-client -t "$client"
  [[ "$sess" == _* ]] && exit 0
  exec tmux display-popup -c "$client" -d "$path" -w 85% -h 80% -S "fg=#1c1b1a" \
    -E "$self attach _scratch_${win#@}"
  ;;
attach)
  unset TMUX
  if ! tmux has-session -t "=$2" 2>/dev/null; then
    tmux set -t "$(tmux new-session -dPF '#{session_id}' -s "$2" -c "$PWD")" status off
  fi
  exec tmux attach -t "=$2"
  ;;
gc)
  {
    tmux list-windows -a -F $'w\t#{window_id}\t#{session_name}'
    tmux list-sessions -F $'s\t#{session_name}'
  } | awk -F'\t' '
    $1 == "w" && $3 !~ /^_/ { live["_scratch_" substr($2, 2)] }
    $1 == "s" && $2 ~ /^_scratch_/ && !($2 in live) { print $2 }
  ' | while IFS= read -r s; do
    tmux kill-session -t "=$s" 2>/dev/null
  done
  ;;
strip)
  awk -F'\t' '$2 !~ /^_scratch_/' "$2" >"$2.tmp" && mv "$2.tmp" "$2"
  ;;
esac
