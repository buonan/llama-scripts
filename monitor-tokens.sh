#!/bin/bash
set -x

watch -n 8 'curl -s http://127.0.0.1:8080/slots | jq -r ".[] | (.n_ctx) as \$ctx | (.n_prompt_tokens + (.next_token[0].n_decoded // 0)) as \$used | \"Status: \(.is_processing)\nContext: \(\$used) / \(\$ctx) tokens\nUsed:   \((100 * \$used / \$ctx) | floor)%\nFree:   \((100 * (1 - \$used / \$ctx)) | floor)%\nPrompt: \(.n_prompt_tokens) | Generated: \(.next_token[0].n_decoded // 0) | Output budget left: \(.next_token[0].n_remain // 0)\""' 

