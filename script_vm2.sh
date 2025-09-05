#!/bin/bash
#set -e # Arrêt du script en cas d'erreur

########################################
# UPDATE SYSTEME
########################################

echo "I am VM2"
sudo apt-get update -y

sudo apt-get install -y ca-certificates curl gnupg lsb-release

# add GPG key Docker
sudo mkdir -p /etc/apt/keyrings
curl -fsSL https://download.docker.com/linux/ubuntu/gpg | sudo gpg --dearmor -o /etc/apt/keyrings/docker.gpg

# add repo Docker
echo \
  "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.gpg] https://download.docker.com/linux/ubuntu \
  $(lsb_release -cs) stable" | sudo tee /etc/apt/sources.list.d/docker.list >/dev/null

# update
sudo apt-get update
sudo apt-get install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin

# check version
docker --version
echo "DOCKER INSTALLATION DONE"

CONFIG_DIR="./prometheus-config"
DATA_DIR="./prometheus-data"
TARGET_IP="192.168.33.11"
TARGET_IP1="192.168.33.12"
TARGET_IP2="192.168.33.13"
TARGET_IP3="192.168.33.14"
TARGET_IP4="192.168.33.15"
TARGET_IP5="192.168.33.16"
TARGET_IP6="192.168.33.17"
VICTORIA_METRICS_IP="192.168.33.13"
VICTORIA_LOGS_IP="192.168.33.16"
GRAFANA_IP="192.168.33.14"
NGINX_IP="192.168.33.17"

########################################
# Installation de Prometheus
########################################

# Creation de la directory
mkdir -p $CONFIG_DIR $DATA_DIR

# Creation du config
cat >$CONFIG_DIR/prometheus.yml <<EOF
global:
  scrape_interval: 15s
remote_write:
  - url: "http://192.168.33.13:8428/api/v1/write" 
scrape_configs:
  - job_name: 'remote_node_exporter'
    static_configs:
      - targets:
          - '192.168.33.11:9100'
          - '192.168.33.12:9100'
          - '192.168.33.13:9100'
          - '192.168.33.14:9100'
          - '192.168.33.15:9100'
          - '192.168.33.16:9100'
          - '192.168.33.17:9100'
  - job_name: 'pushgateway'
    static_configs:
      - targets: ['$TARGET_IP:9091'] 
  - job_name: "supabase_postgres"
    static_configs:
      - targets: ['$TARGET_IP:9187']
  - job_name: "victoria_metrics"
    static_configs:
      - targets: ['$VICTORIA_METRICS_IP:8428']
  - job_name: "victoria_logs"
    static_configs:
      - targets: ['$VICTORIA_LOGS_IP:9428']
  - job_name: "grafana"
    static_configs:
      - targets: ['$GRAFANA_IP:3000']
  - job_name: 'nginx'
    static_configs:
      - targets: ['$NGINX_IP:9113']

EOF

echo "RUN PROMETHEUS WITH DOCKER"
sudo chown -R 1000:1000 ./prometheus-data

sudo docker run -d \
  --name prometheus \
  -p 9090:9090 \
  -v $(pwd)/$CONFIG_DIR/prometheus.yml:/etc/prometheus/prometheus.yml:ro \
  -v $(pwd)/$DATA_DIR:/prometheus \
  --user 1000:1000 \
  prom/prometheus

echo "YOU CAN ACCES Prometheus IN http://localhost:9090"
