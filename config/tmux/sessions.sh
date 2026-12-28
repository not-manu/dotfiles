#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=en_US.UTF-8

DIR="$(cd "$(dirname "$0")" && pwd)"
cache="${XDG_CACHE_HOME:-$HOME/.cache}/tmux/picker-git"
hide=1

case "${1:-}" in
  --all) hide=0 ;;
  --refresh)
    mkdir -p "${cache%/*}"
    tmp=$(mktemp "$cache.XXXXXX")
    {
      tmux list-sessions -f '#{!=:#{=1:session_name},_}' -F '#{session_path}'
      "$DIR/pins.sh" list | cut -f3
    } | sort -u | {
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

tmux list-sessions -F $'#{session_activity}\t#{session_name}\t#{session_path}\t#{session_windows}\t#{@nap_asleep}' |
  sort -t $'\t' -k2,2 |
  awk -F'\t' -v now="$(date +%s)" -v hide="$hide" -v cur="$(tmux display -p '#S')" -v cache="$cache" -v pins="$DIR/pins.sh list" '
  BEGIN {
    RESET = "\033[0m"; BOLD = "\033[1m";
    TX     = "\033[38;2;206;205;195m";
    MUTED  = "\033[38;2;135;133;128m";
    CYAN   = "\033[38;2;58;169;159m";
    FAINT  = "\033[38;2;87;86;83m";
    ORANGE = "\033[38;2;218;112;44m";
    while ((getline line < cache) > 0) {
      split(line, f, "\t");
      br[f[1]] = f[2];
      g = f[3]; sub(/ /, "", g); gs[f[1]] = g;
    }
    maxk = 1;
    while ((pins | getline line) > 0) {
      split(line, f, "\t");
      pin[++k] = f[2]; pinpath[k] = f[3]; slot[f[2]] = f[1];
      if (length(f[1]) > maxk) maxk = length(f[1]);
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
  function add(name, p) {
    shown[++m] = name; at[name] = p;
    if (width(name) > maxn) maxn = width(name);
    if (width(br[p]) > maxb) maxb = width(br[p]);
    if (width(gs[p]) > maxg) maxg = width(gs[p]);
  }
  {
    if (hide && substr($2, 1, 1) == "_") next;
    run[$2] = 1; act[$2] = $1; win[$2] = $4; spath[$2] = $3;
    if ($5 != "") zz[$2] = 1;
    if (!($2 in slot)) rest[++r] = $2;
  }
  END {
    for (n = 1; n <= k; n++) add(pin[n], pin[n] in run ? spath[pin[n]] : pinpath[n]);
    for (i = 1; i <= r; i++) add(rest[i], spath[rest[i]]);
    for (i = 1; i <= m; i++) {
      name = shown[i]; p = at[name];
      num = MUTED slot[name] RESET pad(maxk - length(slot[name]));
      dot = (name == cur) ? ORANGE "●" RESET : (name in zz) ? FAINT "z" RESET : " ";
      look = (name in run && !(name in zz)) ? TX BOLD : FAINT;
      row = num " " dot "\t" look name RESET "\t" pad(maxn - width(name));
      if (maxb) row = row "  " CYAN br[p] RESET pad(maxb - width(br[p]));
      if (maxg) row = row "  " gs[p] RESET pad(maxg - width(gs[p]));
      if (name in run) row = row sprintf("  %s%2d   %3s%s", FAINT, win[name], rel(act[name]), RESET);
      print row;
    }
  }
'
