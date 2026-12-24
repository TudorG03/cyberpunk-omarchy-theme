#!/bin/bash
# Checks the deck's ask.sh against fake claude, codex and curl commands. Sends nothing.
set -uo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.." || exit 1
ask=$PWD/plugins/nightcity.deck/ask.sh
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
mkdir -p "$tmp/bin" "$tmp/config/omarchy"
export XDG_CONFIG_HOME=$tmp/config PATH=$tmp/bin:$PATH LOG=$tmp/log
status=0

cat >"$tmp/bin/claude" <<'F'
#!/bin/bash
q=$(cat); echo "claude $*" >>"$LOG"
[[ -z $(ls -A) ]] || echo "claude saw files" >>"$LOG"
if [[ $* == *broken* ]]; then echo '{"type":"result","is_error":true,"result":"limit reached"}'; exit 1; fi
if [[ $* == *slow* ]]; then echo $$ >"$LOG.pid"; exec sleep 30; fi
for t in "You asked: " "$q"; do jq -nc --arg t "$t" '{type:"stream_event",event:{type:"content_block_delta",delta:{type:"text_delta",text:$t}}}'; done
echo '{"type":"result","is_error":false,"result":"x"}'
F
cat >"$tmp/bin/codex" <<'F'
#!/bin/bash
cat >/dev/null; echo "codex $*" >>"$LOG"
echo '{"type":"item.completed","item":{"type":"agent_message","text":"from codex"}}'
F
cat >"$tmp/bin/curl" <<'F'
#!/bin/bash
echo "curl ${*: -1} $(cat)" >>"$LOG"
[[ $* == *down* ]] && exit 7
printf 'data: {"choices":[{"delta":{"role":"assistant","content":null}}]}\n\ndata: {"choices":[{"delta":{"content":"from local"}}]}\n\ndata: [DONE]\n'
F
cat >"$tmp/bin/nvidia-smi" <<'F'
#!/bin/bash
[[ -n $GPU ]] || exit 9
[[ $* == *compute-apps* ]] && { printf 'C:\\Games\\My Game.exe, 900\n/opt/bin/llama-server, 12000\n'; exit; }
echo "$GPU"
F
chmod +x "$tmp"/bin/*

cat >"$tmp/config/omarchy/deck-models.json" <<'F'
[ {"id":"good","provider":"claude","model":"good"},
  {"id":"broken","provider":"claude","model":"broken"},
  {"id":"gpt","provider":"codex","model":"g"},
  {"id":"down","provider":"openai","model":"d","url":"http://localhost:1/down"},
  {"id":"local","provider":"openai","model":"l","url":"http://127.0.0.1:2/v1","body":{"extra":7}},
  {"id":"nokey","provider":"openai","model":"n","url":"https://localhost.example.com/v1","key_env":"NOPE"},
  {"id":"slow","provider":"claude","model":"slow"} ]
F

check() {
  local name=$1 id=$2 question=$3 want=$4 got
  got=$(printf '%s' "$question" | "$ask" ask "$id" | jq -r 'if .model then "<\(.model)>" elif .text then .text elif .failed then "!\(.why)!" elif .done then "." else .error end' | tr -d '\n')
  [[ $got == "$want" ]] || { echo "FAIL: ask $name"; echo "  want $want"; echo "  got  $got"; status=1; }
}
tricky=$'--help "quotes" $(id) `id` \'x\' é'
check "answers and keeps odd characters" good "$tricky" "<good>You asked: $tricky."
check "falls back to the next model" broken hi "<broken>!limit reached!<gpt>from codex."
check "keeps local questions local" down "secret" "<down>!no answer from http://localhost:1/down!<local>from local."
check "reports a missing key, then wraps round" nokey hi "<nokey>!NOPE is not set in deck-models.env!<slow>!claude stopped with an error!<good>You asked: hi." &
fallback=$!
sleep 1; pkill -P "$(cat "$LOG.pid")" 2>/dev/null; kill "$(cat "$LOG.pid")" 2>/dev/null
wait "$fallback" || status=1

grep -q '"extra":7' "$LOG" || { echo "FAIL: ask ignores body"; status=1; }
grep -q 'saw files' "$LOG" && { echo "FAIL: ask runs where there are files"; status=1; }
[[ $("$ask" models | jq -c '[.[] | select(.local) | .id]') == '["down","local"]' ]] || { echo "FAIL: ask local detection"; status=1; }

# gpu_max: load, other programs' memory, the server's own memory, and an unreadable GPU.
echo '[{"id":"q","provider":"openai","model":"l","url":"http://127.0.0.1:2/v1","gpu_max":20,"gpu_process":"llama-server"},
  {"id":"good","provider":"claude","model":"good"}]' >"$tmp/config/omarchy/deck-models.json"
none="No model could answer."
GPU="20, 15200, 16000" check "uses a free GPU" q hi "<q>from local."
GPU="21, 12500, 16000" check "skips a busy GPU" q hi "<q>!the GPU is busy (21% load, limit 20%)!$none"
GPU="1, 15500, 16000" check "skips a full GPU" q hi "<q>!other programs hold 21% of the GPU's memory (limit 20%)!$none"
GPU="" check "skips an unreadable GPU" q hi "<q>!can't read the GPU's usage!$none"
rm "$tmp/config/omarchy/deck-models.json"
[[ $("$ask" models | jq -r '.[0].id') == haiku ]] || { echo "FAIL: ask bundled models"; status=1; }

# Closing the deck stops the script; the model's process has to go with it.
echo '[{"id":"slow","provider":"claude","model":"slow"}]' >"$tmp/config/omarchy/deck-models.json"
rm -f "$LOG.pid"
"$ask" ask slow <<<hi >/dev/null & asker=$!
for _ in {1..40}; do [[ -s $LOG.pid ]] && break; sleep 0.1; done
kill "$asker"; wait "$asker" 2>/dev/null
sleep 0.3
kill -0 "$(cat "$LOG.pid")" 2>/dev/null && { echo "FAIL: ask leaves the model running"; status=1; }
exit "$status"
