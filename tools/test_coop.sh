#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
port=$((41000 + $$ % 12000))
missions=(complex training)
script=tests/coop_rejoin.gd
label=rejoin
limit=45
if [[ ${1:-} == --report ]]; then
  script=tests/coop_report.gd
  label=report
fi
if [[ ${1:-} == --world ]]; then
  missions=(complex)
  script=tests/coop_world.gd
  label=world
  limit=210
fi
run_peer() {
  XDG_DATA_HOME="$dir/$1" timeout "$limit" godot --headless --script "$script" -- "$1" "$port" "$mission" > "$dir/$1.log" 2>&1
}
for mission in "${missions[@]}"; do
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
  grep -Fq "host $label passed: true" "$dir/host.log"
  grep -Fq "guest $label passed: true" "$dir/guest.log"
  if ((result)); then exit 1; fi
  port=$((port+1))
done
