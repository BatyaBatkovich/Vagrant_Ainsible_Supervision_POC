#!/bin/bash
SERVICE_NAMES=("test-failure.service")

PUSHGATEWAY_URL="http://192.168.33.11:9091"
JOB_NAME="systemd_monitor"

monitor_service() {
  local svc="$1"
  echo "START_MONITOR_$svc - Kiev"
  journalctl -u "$svc" -f -o json | while read -r line; do
    echo "READ_LINE_$svc - Moscow"
    local ts_us=$(jq -r '.__REALTIME_TIMESTAMP' <<< "$line")
    [[ "$ts_us" == "null" || -z "$ts_us" ]] && { echo "NO_TIMESTAMP_$svc - Tbilisi"; continue; }
    local ts_ms=$((ts_us / 1000))
    local pri=$(jq -r '.PRIORITY' <<< "$line")
    local msg=$(jq -r '.MESSAGE' <<< "$line")
    echo "PARSE_LINE_$svc - Istanbul"

    if [[ "$pri" =~ ^[0-4]$ ]] || echo "$msg" | grep -qiE "stopped|failed|error|quit"; then
      echo "ERROR_DETECTED_$svc - Barcelona"
      send_metric "$svc" "systemd_service_failures_total" "$ts_ms" 1
      if echo "$msg" | grep -qiE "stopped|failed"; then
        echo "SERVICE_CRASHED_$svc - Rome"
        send_metric "$svc" "systemd_service_crashes_total" "$ts_ms" 1
      fi
    fi
  done
}

send_metric() {
  local service="$1"
  local metric_name="$2"
  local timestamp="$3"
  local value="$4"

  local uniq_instance="$(hostname)-$(date +%s%3N)-$RANDOM"

  local metric_line="${metric_name}{service=\"${service}\",timestamp_ms=\"${timestamp}\"} ${value}"

  echo "Sending metric to instance $uniq_instance"
  echo "$metric_line" | curl -s --fail --data-binary @- "$PUSHGATEWAY_URL/metrics/job/$JOB_NAME/instance/$uniq_instance"
}



for s in "${SERVICE_NAMES[@]}"; do
  echo "LAUNCH_MONITOR_$s - New_York"
  monitor_service "$s" &
done

wait
