#!/bin/sh
set -eu

THRESHOLD="${QUEUE_ALERT_THRESHOLD:-1000}"
INITIAL_DELAY_SECONDS="${QUEUE_MONITOR_INITIAL_DELAY_SECONDS:-20}"
INTERVAL_SECONDS="${QUEUE_MONITOR_INTERVAL_SECONDS:-600}"
TAB="$(printf '\t')"  # rabbitmqctl separates columns with tabs

echo "Queue monitor started"

check_queues() {
  output="$(rabbitmqctl list_queues -q name messages consumers 2>/dev/null || true)"

  queue_count="$(printf '%s\n' "$output" | sed '/^$/d' | wc -l | tr -d ' ')"

  printf '%s\n' "$output" | while IFS="$TAB" read -r queue_name queue_length consumers; do
    queue_name="${queue_name:-}"
    queue_length="${queue_length:-0}"
    consumers="${consumers:-0}"

    case "$queue_length$consumers" in
      ''|*[!0-9]*)
        continue
        ;;
    esac

    # One line per queue on every check, read by qabot (Semantly agents) to see queues with no consumers or that
    # keep growing. Keep the format.
    echo "Queue monitor: queue=${queue_name} messages=${queue_length} consumers=${consumers}"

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
