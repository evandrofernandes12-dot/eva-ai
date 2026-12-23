#!/bin/bash
# Corridas simuladas (bots) em paralelo. Falha se a física ou a IA quebrar em alguma pista.
LOG=$(mktemp -d); PIDS=(); FAIL=0
for i in 0 1 2 3 4; do
  timeout 150 godot --headless --path . -- --simbot pista=$i >"$LOG/$i.log" 2>&1 & PIDS+=($!)
done
for i in 0 1 2 3 4; do wait "${PIDS[$i]}" || FAIL=1; grep SIM "$LOG/$i.log"; done
if grep -hE -A3 "SCRIPT ERROR|Parse Error|Failed to load script" "$LOG"/*.log | head -40 | grep .; then FAIL=1; fi
exit $FAIL
