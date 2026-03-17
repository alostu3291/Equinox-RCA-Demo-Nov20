#!/bin/bash
# Get the most recent Apex log to see what's failing

echo "Fetching most recent Apex execution log..."
sf apex get log --number 1 --json | jq -r '.result[0].log' | grep "USER_DEBUG\|EXCEPTION\|ERROR" | tail -50
