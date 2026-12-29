#!/bin/bash
# Teste do online: servidor de verdade + jogadores simulados. Falha (exit 1) se algo não bater.
# Uso, dentro de chavinhos-kart/: tests/online_test.sh   (precisa do godot 4.3 no PATH)
LOG=$(mktemp -d)
export PORT=47999
PIDS=()
trap 'kill -9 "${PIDS[@]}" 2>/dev/null' EXIT
bot() { godot --headless --path . -- --netbot nome=$1 modo=$2 >"$LOG/$1.log" 2>&1 & PIDS+=($!); eval "$1=$!"; }
wait_for() { # arquivo texto segundos
  for _ in $(seq "$3"); do grep -q -- "$2" "$LOG/$1.log" 2>/dev/null && return 0; sleep 1; done; return 1; }
FAIL=0
check() { if eval "$2"; then echo "OK    $1"; else echo "FALHA $1"; FAIL=1; fi; }

godot --headless --path . -- --server --laps=1 --espera=12 --fecha=15 >"$LOG/servidor.log" 2>&1 & PIDS+=($!); SRV=$!
wait_for servidor "ouvindo na porta" 30 || { cat "$LOG/servidor.log"; echo "FALHA servidor não abriu"; exit 1; }
bot Ana dirige; bot Bia parado; bot Caio sai; bot Duda espera; bot Fabi dirige

check "largou sem esperar quem não marcou PRONTO" 'wait_for Ana "na_pista corrida=1" 60'
check "correu na pista mais votada" 'grep -q "corrida=1 pista=4" "$LOG/Ana.log"'
sleep 12
kill -STOP "$Fabi"   # internet da Fabi congela no meio da corrida
bot Edu dirige
check "quem chega no meio fica na sala" 'wait_for Edu "sala_corrida_em_andamento" 25'
check "a corrida termina mesmo com gente parada" 'wait_for Ana "resultado corrida=1" 280'
check "quem ficou parado também recebe o resultado" 'wait_for Bia "resultado corrida=1" 10'
R=$(grep "resultado corrida=1" "$LOG/Ana.log"); echo "      $R"
check "8 karts no resultado" '[[ "$R" == *"karts=8"* ]]'
check "nomes dos jogadores no resultado" '[[ "$R" == *:Ana* && "$R" == *:Bia* && "$R" == *:Fabi* ]]'
check "os karts dos outros se mexem na tela da Ana" '[ "$(sed -E "s/.*mexeram=([0-9]+).*/\1/" <<<"$R")" -ge 7 ]'
check "os poderes dos outros aparecem na tela da Ana" '[ "$(sed -E "s/.*poderes=([0-9]+).*/\1/" <<<"$R")" -ge 3 ]'
check "a corrida secreta aconteceu" 'grep -q "secreta id=" "$LOG/Ana.log"'
check "todos viram o mesmo vencedor" '[ "$(grep -h "secreta venceu" "$LOG/Ana.log" "$LOG/Bia.log" | sed "s/.*venceu=//; s/ id=.*//" | sort -u | wc -l)" = 1 ]'
check "a torcida da Bia chegou ao servidor" '[ "$(grep -m1 torceu "$LOG/Bia.log" | sed "s/.*slot=//")" = "$(grep -m1 "secreta id=" "$LOG/Bia.log" | sed "s/.*torcida=//")" ]'
grep -h "secreta\|torceu" "$LOG"/*.log | sed "s/^/      /"
check "nenhum kart foge da pista" '[ "$(sed -E "s/.*lateral_max=([0-9]+).*/\1/" <<<"$R")" -le 16 ]'
check "Caio saiu no meio pelo menu de pausa e voltou ao menu" 'grep -q no_menu "$LOG/Caio.log"'
grep -h "largou frente" "$LOG"/*.log | sed "s/^/      /"
check "aparelho lento larga junto com os outros" '[ "$(grep -m1 "largou frente" "$LOG/Bia.log" | sed -E "s/.*frente=([0-9]+).*/\1/")" -le 6 ]'
check "segunda corrida começa sozinha" 'wait_for Ana "na_pista corrida=2" 60'
check "Edu entra na segunda corrida" 'wait_for Edu "na_pista corrida=1" 10'
kill -9 "$Ana" "$Bia" "$Edu" "$Fabi" "$Duda" 2>/dev/null; sleep 3
check "servidor continua de pé" 'kill -0 $SRV'
check "sem erros de script" '! grep -hE "SCRIPT ERROR|Parse Error|Failed to load script" "$LOG"/*.log'
echo "--- outros avisos (não reprovam)"; grep -hE "^ERROR|^WARNING" "$LOG"/*.log | grep -v "\"m\" is null" | sort | uniq -c | sort -rn | head -15
if [ $FAIL = 1 ]; then for f in "$LOG"/*.log; do echo "=== $f"; grep -v "\"m\" is null\|mesh_storage.h" "$f" | uniq | tail -40; done; fi
exit $FAIL
