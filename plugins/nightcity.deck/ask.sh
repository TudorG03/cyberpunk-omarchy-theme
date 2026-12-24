#!/bin/bash
# Asks a language model for the database tab's !q.
#   ask.sh models            the configured models, as JSON
#   ask.sh ask ID < question answers with model ID, or with the next one that works
# Answers are JSON lines: {"model"} when a model starts, {"text"} for each piece,
# {"failed","why"} when one gives up, and {"done":true} or {"error"} at the end.
# ~/.config/omarchy/deck-models.json replaces the bundled list; API keys for it go in
# deck-models.env beside it. Each model gets the question only: no files, tools or history.
set -o pipefail
here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
self=$here/$(basename "${BASH_SOURCE[0]}")
config=${XDG_CONFIG_HOME:-$HOME/.config}/omarchy
list=$config/deck-models.json
[[ -f $list ]] || list=$here/models.json
system="Answer the question accurately and briefly, in plain text without Markdown. \
Lead with the answer. Use more than a few sentences only when the question needs it. \
You have no internet access or tools here, so say so if the answer depends on recent information."

models() {
  jq -ce 'map(select(.id and .provider and .model) | .name //= .model
    | .local = ((.url // "") | test("^https?://(localhost|127\\.[0-9.]+|\\[::1\\])([:/]|$)")))
    | if length > 0 then . else error("empty") end' "$list" 2>/dev/null
}

fail() { jq -nc --arg why "$1" '{fail: $why}'; exit 1; }

# Fails unless the GPU has room: load and memory both at or under the entry's gpu_max percent.
# Memory counts because a paused game shows no load. The model server's own share, named by
# gpu_process, does not count, so a loaded model stays usable.
gpu_free() {
  local max=$1 own=$2 load=0 l used=0 total=0 mine=0 i
  for i in 1 2 3; do
    IFS=', ' read -r l used total < <(nvidia-smi --query-gpu=utilization.gpu,memory.used,memory.total --format=csv,noheader,nounits 2>/dev/null)
    [[ $l =~ ^[0-9]+$ && $used =~ ^[0-9]+$ && $total =~ ^[1-9][0-9]*$ ]] || fail "can't read the GPU's usage"
    (( l > load )) && load=$l
    (( i < 3 )) && sleep 0.2
  done
  if [[ -n $own ]]; then
    mine=$(nvidia-smi --query-compute-apps=process_name,used_memory --format=csv,noheader,nounits 2>/dev/null |
      awk -F', ' -v own="$own" '{ n = split($1, path, "/"); if (path[n] == own) sum += $NF } END { print sum + 0 }')
  fi
  (( load <= max )) || fail "the GPU is busy ($load% load, limit $max%)"
  l=$(( (used - mine) * 100 / total ))
  (( l <= max )) || fail "other programs hold $l% of the GPU's memory (limit $max%)"
}

# One model's answer: {"text"} lines, then {"fail"} if it went wrong.
backend() {
  local entry=$1 question model
  question=$(cat)
  field() { jq -r --arg k "$1" '.[$k] // ""' <<<"$entry"; }
  model=$(field model)
  [[ -z $(field gpu_max) ]] || gpu_free "$(field gpu_max)" "$(field gpu_process)"
  case $(field provider) in
    claude)
      command -v claude >/dev/null || fail "the claude command is not installed"
      printf '%s' "$question" | timeout --foreground 120 claude -p --model "$model" --safe-mode --tools "" --no-session-persistence \
        --system-prompt "$system" --output-format stream-json --include-partial-messages --verbose 2>/dev/null |
        jq -c --unbuffered 'if .type == "stream_event" and .event.delta.type? == "text_delta" then {text: .event.delta.text}
          elif .is_error == true then {fail: (.result // "request failed")} else empty end' ||
        fail "claude stopped with an error" ;;
    codex)
      command -v codex >/dev/null || fail "the codex command is not installed"
      # Codex has no switch for all tools: turn off what it can, and keep the rest read-only.
      printf '%s\n\n%s' "$system" "$question" | timeout --foreground 120 codex exec --json --ephemeral --ignore-user-config \
        --skip-git-repo-check -s read-only -m "$model" -c model_reasoning_effort=low \
        --disable shell_tool --disable unified_exec --disable hooks --disable apps --disable plugins \
        --disable browser_use --disable computer_use --disable image_generation - 2>/dev/null |
        jq -c --unbuffered 'if .type == "item.completed" and .item.type == "agent_message" then {text: .item.text}
          elif .type == "turn.failed" then {fail: (.error.message // "request failed")} else empty end' ||
        fail "codex stopped with an error" ;;
    openai)
      # Any server with an OpenAI-style /chat/completions: llama.cpp, Ollama, OpenRouter and so on.
      local key="" name
      name=$(field key_env)
      if [[ -n $name ]]; then
        key=$(sed -n "s/^$name=//p" "$config/deck-models.env" 2>/dev/null | tail -1)
        key=${key%\"}; key=${key#\"}
        [[ -n $key ]] || fail "$name is not set in deck-models.env"
      fi
      jq -c --arg q "$question" --arg s "$system" '{model, stream: true,
          messages: [{role: "system", content: $s}, {role: "user", content: $q}]} + (.body // {})' <<<"$entry" |
        curl -sSNf --connect-timeout 5 --max-time 300 -H 'Content-Type: application/json' \
          -H @<([[ -z $key ]] || printf 'Authorization: Bearer %s\n' "$key") --data-binary @- \
          "$(field url)/chat/completions" 2>/dev/null |
        sed -un 's/^data: *{/{/p' |
        jq -c --unbuffered 'if .error then {fail: (.error.message? // "request failed")}
          else (.choices[0].delta.content // "") | select(. != "") | {text: .} end' ||
        fail "no answer from $(field url)" ;;
    *) fail "unknown provider $(field provider)" ;;
  esac
}

ask() {
  local question entry id chosen_local first=1 pid="" work
  question=$(cat)
  # An empty folder, so that no project instructions or files come along.
  work=$(mktemp -d) && cd "$work" || exit 1
  # Each backend leads its own process group, so stopping this script stops it too.
  trap '[[ -n $pid ]] && kill -- "-$pid" 2>/dev/null; rmdir "$work" 2>/dev/null' EXIT
  trap 'exit 143' TERM INT HUP
  local entries
  # The chosen model first, then the ones after it, wrapping round.
  mapfile -t entries < <(models | jq -c --arg id "$1" '(map(.id) | index($id) // 0) as $i | .[$i:] + .[:$i] | .[]')
  for entry in "${entries[@]}"; do
    id=$(jq -r .id <<<"$entry")
    if (( first )); then chosen_local=$(jq -r .local <<<"$entry"); first=0
    # A question for a local model never leaves the machine.
    elif [[ $chosen_local == true && $(jq -r .local <<<"$entry") != true ]]; then continue
    fi
    jq -c '{model: .id}' <<<"$entry"
    local line got="" why=""
    exec 3< <(exec setsid "$self" backend "$entry" <<<"$question" 2>/dev/null)
    pid=$!
    while IFS= read -r line <&3; do
      case $line in
        '{"text":'*) got=1; printf '%s\n' "$line" ;;
        '{"fail":'*) [[ -n $why ]] || why=$(jq -r .fail <<<"$line") ;;
      esac
    done
    exec 3<&-
    pid=""
    if [[ -n $got && -z $why ]]; then echo '{"done":true}'; return; fi
    jq -nc --arg id "$id" --arg why "${why:-empty answer}" '{failed: $id, why: $why}'
  done
  echo '{"error":"No model could answer."}'
}

case $1 in
  models) models || echo '[]' ;;
  ask) ask "$2" ;;
  backend) backend "$2" ;;
esac
