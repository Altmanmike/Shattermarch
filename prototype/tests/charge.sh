#!/bin/bash
# Match complet avec N clients de test connectés au serveur. Usage : tests/charge.sh [joueurs] [durée de capture, 0 = celle de la carte] [captures:0|1]
# Plusieurs à la fois : PORT et LOGS (dossier des journaux) différents. CARTE : la carte.
cd "$(dirname "$0")/.."
G="${GODOT:-$HOME/Downloads/Godot_v4.6.3-stable_win64.exe/Godot_v4.6.3-stable_win64_console.exe}"
N=${1:-20}; PRISE=${2:-60}; SHOTS=${3:-0}; PORT=${PORT:-24599}; L=${LOGS:-shots}
mkdir -p $L
"$G" --headless --path . -- --server --once --carte=${CARTE:-base} --port=$PORT $([ $PRISE != 0 ] && echo --prise=$PRISE) --min=$((N / 2)) > $L/server.log 2>&1 &
S=$!
sleep 2
H=(rugmar seve orsane vesk tobrec brannoc isaude quill hjarn rikka)
for i in $(seq 1 $((N - SHOTS))); do
  "$G" --headless --path . -- --drone --join=127.0.0.1 --port=$PORT --name=Test$i --hero=${H[$((i / 2 % 10))]} > $L/client$i.log 2>&1 &
done
if [ "$SHOTS" = 1 ]; then
  "$G" --path . --position 2080,90 -- --drone --join=127.0.0.1 --port=$PORT --name=Toi --hero=${HERO:-rugmar} --shots=shots $EXTRA > $L/client0.log 2>&1 &
fi
wait $S
echo "serveur terminé, code $?"
wait
grep -h "RESULT" $L/server.log
echo "--- erreurs"
grep -hE "ERROR|SCRIPT|error" -A2 $L/*.log | sort | uniq -c | sort -rn | head -20
