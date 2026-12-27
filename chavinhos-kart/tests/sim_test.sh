#!/bin/bash
# Corridas simuladas (bots) em paralelo. Falha se a física ou a IA quebrar em alguma pista.
LOG=$(mktemp -d); PIDS=(); FAIL=0
JOBS=("pista=0" "pista=1" "pista=2" "pista=3" "pista=4" "pista=5" "pista=0 torto=1" "pista=1 torto=1" "pista=2 torto=1" "pista=3 torto=1" "pista=4 torto=1")
for i in "${!JOBS[@]}"; do
  timeout 150 godot --headless --path . -- --simbot ${JOBS[$i]} >"$LOG/$i.log" 2>&1 & PIDS+=($!)
done
for i in "${!JOBS[@]}"; do echo "SIM == ${JOBS[$i]}"; wait "${PIDS[$i]}" || FAIL=1; grep SIM "$LOG/$i.log"; done
if grep -hE -A3 "SCRIPT ERROR|Parse Error|Failed to load script" "$LOG"/*.log | head -40 | grep .; then FAIL=1; fi
exit $FAIL
