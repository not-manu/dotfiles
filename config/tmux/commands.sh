#!/usr/bin/env bash

row() { printf ' \t\033[38;2;206;205;195m%s\033[0m\t%*s%s\n' "$1" $((14 - ${#1})) '' "$2"; }

row :new "create new session"
row :rename "rename current session"
row :kill "kill current session"
row :detach "detach client"
row :reload "reload tmux config"
row :new-window "create new window"
row :close-window "kill current window"
row :nap-others "sleep idle programs in other sessions"
