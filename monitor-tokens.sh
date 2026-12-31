#!/bin/bash
set -x

HOST="${1:-127.0.0.1}"
PORT="${2:-8080}"

JQ_FILTER='
.[] |
(.n_ctx) as $ctx |
(.n_prompt_tokens + (.next_token[0].n_decoded // 0)) as $used |
"Status: \(.is_processing)
Context: \($used) / \($ctx) tokens
Used:   \((100 * $used / $ctx) | floor)%
Free:   \((100 * (1 - $used / $ctx)) | floor)%
Prompt: \(.n_prompt_tokens) | Generated: \(.next_token[0].n_decoded // 0) | Output budget left: \(.next_token[0].n_remain // 0)"
'

HOST="$HOST" PORT="$PORT" JQ_FILTER="$JQ_FILTER" \
  watch -n 8 'curl -s "http://$HOST:$PORT/slots" | jq -r "$JQ_FILTER"'

