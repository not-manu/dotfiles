#!/usr/bin/env bash
set -euo pipefail

file="${XDG_STATE_HOME:-$HOME/.local/state}/tmux/pins"
[[ -f "$file" ]] || { mkdir -p "${file%/*}"; : >"$file"; }

clean() { printf '%s' "$1" | sed $'s/\033\\[[0-9;]*m//g; s/[[:space:]]*$//'; }

rewrite() {
  awk -F'\t' -v n="${1:-0}" -v s="$2" -v p="${3:-}" '
    { line[NR] = ($1 == s) ? "" : $0 }
    END {
      max = NR > n ? NR : n
      if (n) line[n] = s "\t" p
      while (max && line[max] == "") max--
      for (i = 1; i <= max; i++) print line[i]
    }' "$file" >"$file.tmp"
  mv "$file.tmp" "$file"
}

case "${1:-}" in
  list) awk -F'\t' 'NF { print NR "\t" $1 "\t" $2 }' "$file" ;;
  name) awk -F'\t' -v n="$2" 'NR == n && NF { print $1; found = 1 } END { exit !found }' "$file" ;;
  path) awk -F'\t' -v s="$(clean "$2")" '$1 == s { print $2; found = 1 } END { exit !found }' "$file" ;;
  set)
    s=$(clean "$3")
    [[ -z "$s" || "$s" == :* ]] && exit 0
    if tmux has-session -t "=$s" 2>/dev/null; then
      p=$(tmux display -p -t "=$s:" '#{session_path}')
    else
      p=$("$0" path "$s") || exit 0
    fi
    rewrite "$2" "$s" "$p"
    ;;
  unset) rewrite 0 "$(clean "$2")" ;;
esac
