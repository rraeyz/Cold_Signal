#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
port=$((41000 + $$ % 12000))
run_peer() {
  XDG_DATA_HOME="$dir/$1" timeout 45 godot --headless --script tests/coop_rejoin.gd -- "$1" "$port" "$mission" > "$dir/$1.log" 2>&1
}
for mission in complex training; do
  dir=$(mktemp -d)
  echo "Co-op $mission"
  run_peer host &
  host=$!
  for i in {1..100}; do
    if grep -qs 'Host ready' "$dir/host.log"; then break; fi
    if ! kill -0 "$host" 2>/dev/null; then cat "$dir/host.log"; exit 1; fi
    sleep .1
  done
  result=0
  run_peer guest || result=1
  wait "$host" || result=1
  cat "$dir"/*.log
  if grep -Eq 'SCRIPT ERROR|^ERROR:' "$dir"/*.log; then exit 1; fi
  grep -Fq 'host rejoin passed: true' "$dir/host.log"
  grep -Fq 'guest rejoin passed: true' "$dir/guest.log"
  if ((result)); then exit 1; fi
  port=$((port+1))
done
