#!/bin/bash

hf models ls --limit 1000 --no-truncate --format json | jq '[.[] .id]'

