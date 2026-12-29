#!/bin/bash
# Corridas simuladas (bots) em paralelo. Falha se a física ou a IA quebrar em alguma pista.
LOG=$(mktemp -d); PIDS=(); FAIL=0
N=8 # pistas do catálogo; a número N é a Batalha de Balões
JOBS=(); for i in $(seq 0 $N); do JOBS+=("pista=$i"); done
for i in $(seq 0 $((N - 1))); do JOBS+=("pista=$i torto=1"); done
JOBS+=("pista=0 itens=1" "pista=4 itens=1" "pista=$N itens=1" "copa=1" "pista=0 poder=1" "pista=2 poder=1" "pista=6 poder=1" "pista=$N poder=1"); for s in naves dinos castelo submersa doces brinquedos vulcao videogame; do JOBS+=("secreta=$s"); done
# em levas, para não faltar processador
for i in "${!JOBS[@]}"; do
  [ "$i" -gt 0 ] && [ $((i % (N + 1))) = 0 ] && wait "${PIDS[@]}"
  timeout 150 godot --headless --path . -- --simbot ${JOBS[$i]} >"$LOG/$i.log" 2>&1 & PIDS+=($!)
done
for i in "${!JOBS[@]}"; do echo "SIM == ${JOBS[$i]}"; wait "${PIDS[$i]}" || FAIL=1; grep SIM "$LOG/$i.log"; done
if grep -hE -A3 "SCRIPT ERROR|Parse Error|Failed to load script" "$LOG"/*.log | head -40 | grep .; then FAIL=1; fi
exit $FAIL
