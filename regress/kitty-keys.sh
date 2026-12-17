#!/bin/sh

PATH=/bin:/usr/bin
export TERM=screen
[ -z "$TEST_TMUX" ] && TEST_TMUX=$(readlink -f ../tmux)
D=$(mktemp -d) || exit 1
outer="$TEST_TMUX -S$D/outer -f/dev/null"
inner="$TEST_TMUX -S$D/inner -f/dev/null"
trap '$inner kill-server 2>/dev/null; $outer kill-server 2>/dev/null; rm -rf "$D"' EXIT

# Use the outer pane as a terminal and inject keyboard events.
cat >"$D/app" <<'EOF'
stty raw -echo
printf '\033[>15u'
cat >"$1"
EOF
$inner new -d "sh $D/app $D/received" || exit 1
$outer new -d "TMUX= $inner -T kittykeys attach" || exit 1
sleep 1

# A binding owns its repeats and release, even if Control went up first.
$inner bind -n C-x display-message test || exit 1
$outer send-keys -l "$(printf '\033[120;5u\033[120;5:2u\033[120;1:3u')" || exit 1
printf '\033[119u\033[100;1:2u\033[119;1:3u\033[1;1:3A' >"$D/expected"
$outer send-keys -l "$(cat "$D/expected")" || exit 1
sleep 1
cmp "$D/expected" "$D/received" || exit 1
