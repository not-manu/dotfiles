#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C

file="${XDG_STATE_HOME:-$HOME/.local/state}/tmux/pins"
[[ -f "$file" ]] || { mkdir -p "${file%/*}"; : >"$file"; }

clean() { printf '%s' "$1" | sed $'s/\033\\[[0-9;]*m//g; s/[[:space:]]*$//'; }

rows() {
  awk -F ' *\t[ \t]*|  +' '/[^ \t]/ {
    sub(/[ \t]+$/, "")
    sub(/^~/, ENVIRON["HOME"], $3)
    print $1 "\t" $2 "\t" $3
  }' "$file" | sort
}

rewrite() {
  {
    rows | awk -F'\t' -v k="$1" -v s="$2" '$1 != k && $2 != s'
    if [[ -n "$1" ]]; then printf '%s\t%s\t%s\n' "$1" "$2" "$3"; fi
  } >"$file.tmp"
  mv "$file.tmp" "$file"
}

case "${1:-}" in
  list) rows ;;
  name) rows | awk -F'\t' -v k="$2" '$1 == k { print $2; found = 1 } END { exit !found }' ;;
  path) rows | awk -F'\t' -v s="$(clean "$2")" '$2 == s { print $3; found = 1 } END { exit !found }' ;;
  set)
    [[ "$2" =~ ^([1-9]|[a-z][0-9])$ ]] || exit 1
    s=$(clean "$3")
    [[ -z "$s" || "$s" == :* ]] && exit 0
    if tmux has-session -t "=$s" 2>/dev/null; then
      p=$(tmux display -p -t "=$s:" '#{session_path}')
    else
      p=$("$0" path "$s") || exit 0
    fi
    rewrite "$2" "$s" "$p"
    ;;
  unset) rewrite "" "$(clean "$2")" ;;
esac
