#!/bin/bash
# SERVICE_NAMES=("nginx.service" "docker.service" "your_service.service")
SERVICE_NAMES=("your_service_name.service") # DEFAULT YOU HAVE ONE SERVICE , ADD IF  YOU NEED

PUSHGATEWAY_URL="http://pushgateway.example.org:9091" # Pushgateway URL
JOB_NAME="systemd_monitor"

# Функция отправки метрики для конкретного сервиса и секунды
send_metric() {
  local service="$1"
  local timestamp="$2"
  local count="$3"
  cat <<EOF | curl --silent --show-error --fail --data-binary @- \
    "$PUSHGATEWAY_URL/metrics/job/$JOB_NAME/instance/$(hostname)"
# HELP systemd_service_failures_total Количество ошибок/сбоев сервиса с временной детализацией по секундам
# TYPE systemd_service_failures_total counter
systemd_service_failures_total{service="$service",second="$timestamp"} $count
EOF
}

# Сброс метрик — запускать отдельно (через параметр reset)
reset_metrics() {
  curl --silent --show-error --fail -X DELETE \
    "$PUSHGATEWAY_URL/metrics/job/$JOB_NAME/instance/$(hostname)"
}

if [[ "$1" == "reset" ]]; then
  echo "Сброс метрик в Pushgateway..."
  reset_metrics
  exit 0
fi

# Функция отслеживания логов для одного сервиса
monitor_service() {
  local SERVICE="$1"
  local CURRENT_SECOND=""
  local ERROR_COUNT=0

  journalctl -u "$SERVICE" -f -o json | while read -r line; do
    _timestamp=$(echo "$line" | jq -r '.__REALTIME_TIMESTAMP' 2>/dev/null)
    if [[ -z "$_timestamp" || "$_timestamp" == "null" ]]; then
      continue
    fi
    timestamp_seconds=$((_timestamp / 1000000))
    simple_time=$(date -d @"$timestamp_seconds" +"%H:%M:%S")

    PRIORITY=$(echo "$line" | jq -r '.PRIORITY' 2>/dev/null)
    MESSAGE=$(echo "$line" | jq -r '.MESSAGE' 2>/dev/null)

    if [[ "$PRIORITY" =~ ^[0-4]$ ]] || echo "$MESSAGE" | grep -qEi "stopped|failed|error|quit"; then
      if [[ "$simple_time" != "$CURRENT_SECOND" ]]; then
        if [[ "$CURRENT_SECOND" != "" ]]; then
          send_metric "$SERVICE" "$CURRENT_SECOND" "$ERROR_COUNT"
        fi
        CURRENT_SECOND="$simple_time"
        ERROR_COUNT=1
      else
        ((ERROR_COUNT++))
      fi
    fi
  done
}

# Мониторинг всех сервисов — чтобы не блокировать друг друга, запускаем для каждого в фоне
for svc in "${SERVICE_NAMES[@]}"; do
  monitor_service "$svc" &
done

# Ждём все фоновые процессы (скрипт будет работать постоянно)
wait
