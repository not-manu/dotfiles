#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=en_US.UTF-8

cache="${XDG_CACHE_HOME:-$HOME/.cache}/tmux/picker-git"
hide=1

case "${1:-}" in
  --all) hide=0 ;;
  --refresh)
    mkdir -p "${cache%/*}"
    tmp=$(mktemp "$cache.XXXXXX")
    tmux list-sessions -f '#{!=:#{=1:session_name},_}' -F '#{session_path}' | sort -u | {
      while IFS= read -r p; do
        (
          b=$(git -C "$p" branch --show-current 2>/dev/null) || exit 0
          printf '%s\t%s\t%s\n' "$p" "$b" "$(starship module git_status --path "$p" 2>/dev/null)"
        ) &
      done
      wait
    } >"$tmp"
    mv "$tmp" "$cache"
    ;;
esac

tmux list-sessions -F $'#{session_activity}\t#{session_name}\t#{session_path}\t#{session_windows}' |
  sort -rn -t $'\t' -k1,1 |
  awk -F'\t' -v now="$(date +%s)" -v hide="$hide" -v cur="$(tmux display -p '#S')" -v cache="$cache" '
  BEGIN {
    RESET = "\033[0m"; BOLD = "\033[1m";
    TX     = "\033[38;2;206;205;195m";
    CYAN   = "\033[38;2;58;169;159m";
    FAINT  = "\033[38;2;87;86;83m";
    ORANGE = "\033[38;2;218;112;44m";
    while ((getline line < cache) > 0) {
      split(line, f, "\t");
      br[f[1]] = f[2];
      g = f[3]; sub(/ /, "", g); gs[f[1]] = g;
    }
  }
  function width(s,   t, c) {
    t = s; gsub(/\033\[[0-9;]*m/, "", t);
    c = gsub(/[^\001-\177]/, "", t);
    return length(t) + c;
  }
  function pad(n,   s) { s = ""; while (n-- > 0) s = s " "; return s; }
  function rel(t,   d) {
    d = now - t;
    if (d < 60)      return d "s";
    if (d < 3600)    return int(d / 60) "m";
    if (d < 86400)   return int(d / 3600) "h";
    if (d < 604800)  return int(d / 86400) "d";
    if (d < 2592000) return int(d / 86400 / 7) "w";
    return int(d / 86400 / 30) "mo";
  }
  {
    if (hide && substr($2, 1, 1) == "_") next;
    m++; act[m] = $1; name[m] = $2; path[m] = $3; win[m] = $4;
    if (width($2) > maxn) maxn = width($2);
    if (width(br[$3]) > maxb) maxb = width(br[$3]);
    if (width(gs[$3]) > maxg) maxg = width(gs[$3]);
  }
  END {
    for (i = 1; i <= m; i++) {
      p = path[i];
      row = (name[i] == cur ? ORANGE "•" RESET : " ") "\t" TX BOLD name[i] RESET "\t" pad(maxn - width(name[i]));
      if (maxb) row = row "  " CYAN br[p] RESET pad(maxb - width(br[p]));
      if (maxg) row = row "  " gs[p] RESET pad(maxg - width(gs[p]));
      printf "%s  %s%2d   %3s%s\n", row, FAINT, win[i], rel(act[i]), RESET;
    }
  }
'
