#!/usr/bin/env bash
set -euo pipefail

SIDECAR="$HOME/.local/share/tmux/resurrect/claude-panes.txt"
mkdir -p "$(dirname "$SIDECAR")"

is_claude_cmd() {
  [[ "$1" == claude || "$1" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]
}

session_for_pane() {
  local file json re='"sessionId":"([^"]+)"'
  for file in "$HOME"/.claude/sessions/*.json; do
    [[ -e "$file" ]] || continue
    json=$(<"$file")
    [[ "$json" == *"\"tmux\":\""*".$1\""* ]] || continue
    kill -0 "$(basename "$file" .json)" 2>/dev/null || continue
    [[ "$json" =~ $re ]] && echo "${BASH_REMATCH[1]}" && return 0
  done
  return 1
}

save() {
  : > "$SIDECAR"
  local pane command target cwd cmd wake session
  while IFS=$'\t' read -r pane target cmd cwd wake; do
    if [[ -n "$wake" ]]; then
      command=$wake
    elif is_claude_cmd "$cmd"; then
      if session=$(session_for_pane "$pane"); then
        command="claude --resume $session"
      else
        command="claude --continue"
      fi
    else
      continue
    fi
    printf '%s\t%s\t%s\n' "$target" "$cwd" "$command" >> "$SIDECAR"
  done < <(tmux list-panes -a -F '#{pane_id}	#{session_name}:#{window_index}.#{pane_index}	#{pane_current_command}	#{pane_current_path}	#{@nap_wake}')
}

restore() {
  [[ -f "$SIDECAR" ]] || exit 0
  sleep 1
  local target cwd command current
  while IFS=$'\t' read -r target cwd command; do
    [[ -n "$target" ]] || continue
    current=$(tmux display -p -t "$target" '#{pane_current_command}	#{pane_current_path}' 2>/dev/null) || continue
    [[ "${current%%	*}" =~ ^-?(zsh|bash|sh)$ ]] || continue
    [[ "${current#*	}" == "$cwd" ]] || command="cd $(printf %q "$cwd") && $command"
    tmux set -p -t "$target" @nap_wake "$command" \; set -t "=${target%%:*}:" @nap_asleep 1
  done < "$SIDECAR"
  tmux list-clients -F '#{client_session}' | sort -u | while IFS= read -r session; do
    nap wake "$session"
  done
}

case "${1:-}" in
  save) save ;;
  restore) restore ;;
  *) echo "usage: $0 {save|restore}" >&2; exit 2 ;;
esac
