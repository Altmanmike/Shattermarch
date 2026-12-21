#!/bin/bash
# « Héberger la guerre » comme depuis le menu : le premier joueur lance le serveur et garde la partie d'une bataille à l'autre.
# Usage : tests/heberge.sh [joueurs] [batailles] [capture en s]
cd "$(dirname "$0")/.."
G="${GODOT:-$HOME/Downloads/Godot_v4.6.3-stable_win64.exe/Godot_v4.6.3-stable_win64_console.exe}"
N=${1:-6}; B=${2:-3}; PRISE=${3:-12}; PORT=24597
mkdir -p shots; rm -f shots/hote*.log
"$G" --headless --path . -- --drone --heberge=${CONTINENT:-brisemarche} --batailles=$B --prise=$PRISE --min=$((N / 2)) --port=$PORT --hero=hjarn > shots/hote.log 2>&1 &
sleep 3
H=(rugmar seve orsane vesk tobrec brannoc isaude quill hjarn rikka)
for i in $(seq 1 $((N - 1))); do
  "$G" --headless --path . -- --drone --join=127.0.0.1 --port=$PORT --name=Test$i --hero=${H[$((i % 10))]} > shots/hote$i.log 2>&1 &
done
wait
for f in shots/hote*.log; do echo "$f : $(grep -h "Carte du serveur\|Serveur Shatter" $f | tr '\n' ' ') $(grep -h RESULT $f | grep -oE '"(winner|map)":"[^"]*"' | tr '\n' ' ')"; done
echo "--- erreurs"
grep -hE "ERROR|SCRIPT" -A2 shots/hote*.log | sort | uniq -c | sort -rn | head -20
