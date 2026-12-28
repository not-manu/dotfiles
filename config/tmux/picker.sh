#!/usr/bin/env bash
set -euo pipefail

DIR="$(cd "$(dirname "$0")" && pwd)"

prompt=$' \xef\x80\x82  '
ghost='1-9 jump · alt+a key · alt+0 unkey · : cmds'
keying='[[ $FZF_INPUT_STATE == disabled ]]'
ask="disable-search+clear-query+change-ghost(1-9 or u1 · enter save · esc cancel)+change-prompt( key  )"
leave="enable-search+clear-query+change-ghost($ghost)+change-prompt($prompt)"

slots=()
for n in 1 2 3 4 5 6 7 8 9; do
  slots+=(--bind "$n:transform:[[ -z {q} && \$FZF_INPUT_STATE == enabled ]] && echo 'become(echo :$n)' || echo 'put($n)'")
  slots+=(--bind "alt-$n:execute-silent($DIR/pins.sh set $n {2})+reload($DIR/sessions.sh)")
done

result=$(ESCDELAY=0 fzf \
  --prompt="$prompt" \
  --ghost="$ghost" \
  --pointer=' ' \
  --layout=reverse \
  --ansi \
  --delimiter='\t' \
  --nth=2 \
  --accept-nth=2 \
  --tabstop=1 \
  --info=inline-right \
  --info-command=true \
  --scrollbar='┃' \
  --no-separator \
  --border=none \
  --input-border=block \
  --gutter=' ' \
  --highlight-line \
  "${slots[@]}" \
  --bind "alt-0:execute-silent($DIR/pins.sh unset {2})+reload($DIR/sessions.sh)" \
  --bind "alt-z:execute-silent(nap sleep \$(echo {2}))+reload($DIR/sessions.sh)" \
  --bind "load:reload-sync(taskpolicy -b $DIR/sessions.sh --refresh)+unbind(load)" \
  --bind "alt-a:$ask" \
  --bind "enter:transform:if ! $keying; then echo accept; elif $DIR/pins.sh set {q} {2}; then echo 'reload($DIR/sessions.sh)+$leave'; else echo bell; fi" \
  --bind "esc:transform:if $keying; then echo '$leave'; else echo abort; fi" \
  --bind "change:transform:q={q}; if $keying; then :; elif [[ \$q =~ ^[a-z][0-9]\$ ]] && $DIR/pins.sh name \$q >/dev/null; then echo \"become(echo :\$q)\"; elif [[ {q} =~ ^: ]]; then echo 'reload:$DIR/commands.sh'; elif [[ {q} =~ ^_ ]]; then echo 'reload:$DIR/sessions.sh --all'; else echo 'reload:$DIR/sessions.sh'; fi" \
  --color=fg:#878580,bg:#100F0F,hl:#DA702C \
  --color=fg+:#CECDC3,bg+:#282726,hl+:#DA702C \
  --color=gutter:#100F0F,ghost:#575653 \
  --color=input-bg:#1C1B1A,input-border:#1C1B1A,query:#CECDC3:regular \
  --color=prompt:#D14D41:regular,info:#575653,spinner:#DA702C,scrollbar:#575653 \
  < <("$DIR/sessions.sh")
) || exit 0

open() {
  tmux switch-client -t "=$1" 2>/dev/null && return
  path=$("$DIR/pins.sh" path "$1") || return 0
  tmux new-session -d -s "$1" -c "$path" \; switch-client -t "=$1"
}

case "$result" in
  :new)          tmux command-prompt -p "new session:" "new-session -d -s '%%' ; switch-client -t '%%'" ;;
  :rename)       tmux command-prompt -I "#S" -p "rename to:" "rename-session '%%'" ;;
  :kill)         tmux confirm-before -p "kill session '#S'? (y/n)" kill-session ;;
  :detach)       tmux detach-client ;;
  :reload)       tmux source-file "$HOME/.config/tmux/tmux.conf" \; display "Config reloaded" ;;
  :new-window)   tmux new-window -c "#{pane_current_path}" ;;
  :close-window) tmux confirm-before -p "kill window '#W'? (y/n)" kill-window ;;
  :nap-others)   tmux run-shell -b 'tmux display -d 4000 "$(nap sleep | tail -n 1)"' ;;
  :[1-9]|:[a-z][0-9]) if name=$("$DIR/pins.sh" name "${result#:}"); then open "$name"; else tmux display "key ${result#:} is empty"; fi ;;
  *)             open "$result" ;;
esac
