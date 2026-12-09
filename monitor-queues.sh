#!/bin/sh
set -eu

THRESHOLD="${QUEUE_ALERT_THRESHOLD:-1000}"
INITIAL_DELAY_SECONDS="${QUEUE_MONITOR_INITIAL_DELAY_SECONDS:-20}"
INTERVAL_SECONDS="${QUEUE_MONITOR_INTERVAL_SECONDS:-600}"

echo "Queue monitor started"

check_queues() {
  if ! output="$(rabbitmqctl list_queues -s name messages 2>&1)"; then
    echo "Queue monitor: check FAILED: $(printf '%s\n' "$output" | sed '/^$/d' | head -n 1)"
    return 0
  fi

  queue_count="$(printf '%s\n' "$output" | sed '/^$/d' | wc -l | tr -d ' ')"

  tab="$(printf '\t')"
  printf '%s\n' "$output" | while IFS="$tab" read -r queue_name queue_length; do
    queue_name="${queue_name:-}"
    queue_length="${queue_length:-0}"

    case "$queue_length" in
      ''|*[!0-9]*)
        continue
        ;;
    esac

    if [ "$queue_length" -gt "$THRESHOLD" ]; then
      echo "SERROR Queue '${queue_name}' has ${queue_length} items (threshold=${THRESHOLD})"
    fi
  done

  echo "Queue monitor: check successfully finished (queue count=${queue_count})"
}

sleep "$INITIAL_DELAY_SECONDS"

while true; do
  check_queues
  sleep "$INTERVAL_SECONDS"
done
