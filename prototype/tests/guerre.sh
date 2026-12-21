#!/bin/bash
# Plusieurs batailles à la suite, pour vérifier l'enchaînement. Usage : tests/guerre.sh [joueurs] [batailles] [capture en s] [fenêtre:0|1]
cd "$(dirname "$0")/.."
G="${GODOT:-$HOME/Downloads/Godot_v4.6.3-stable_win64.exe/Godot_v4.6.3-stable_win64_console.exe}"
N=${1:-10}; B=${2:-3}; PRISE=${3:-12}; W=${4:-0}; PORT=24598
mkdir -p shots
"$G" --headless --path . -- --server --continent=${CONTINENT:-brisemarche} --batailles=$B --prise=$PRISE --min=$((N / 2)) --port=$PORT > shots/server.log 2>&1 &
S=$!
sleep 2
H=(rugmar seve orsane vesk tobrec brannoc isaude quill hjarn rikka)
for i in $(seq 1 $((N - W))); do
  "$G" --headless --path . -- --drone --join=127.0.0.1 --port=$PORT --name=Test$i --hero=${H[$((i / 2 % 10))]} > shots/client$i.log 2>&1 &
done
if [ "$W" = 1 ]; then
  "$G" --path . --position 2080,90 -- --drone --fin --join=127.0.0.1 --port=$PORT --name=Toi --hero=hjarn --shots=shots/guerre > shots/client0.log 2>&1 &
fi
wait $S
wait
grep -h "RESULT" shots/server.log | cut -c1-400
echo "--- erreurs"
grep -hE "ERROR|SCRIPT|error" -A2 shots/server.log shots/client*.log | sort | uniq -c | sort -rn | head -20
