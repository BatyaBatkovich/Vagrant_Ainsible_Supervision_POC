#!/bin/bash

########################################
# UPDATE SYSTEME
########################################

echo "I am vm 3"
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

sudo apt-get update
sudo apt-get install -y apt-transport-https software-properties-common wget
sudo mkdir -p /etc/apt/keyrings/
wget -q -O - https://apt.grafana.com/gpg.key | gpg --dearmor | sudo tee /etc/apt/keyrings/grafana.gpg >/dev/null
echo "deb [signed-by=/etc/apt/keyrings/grafana.gpg] https://apt.grafana.com stable main" | sudo tee -a /etc/apt/sources.list.d/grafana.list
# Installs the latest OSS release:
sudo apt-get update

########################################
# Installation de Grafana
########################################

sudo apt-get install -y grafana

sudo sed -i 's/^;enabled = false/enabled = true/' /etc/grafana/grafana.ini

# Create datasource configuration for Prometheus and VictoriaMetrics
cat <<EOF | sudo tee /etc/grafana/provisioning/datasources/datasources.yaml
apiVersion: 1
datasources:
  - name: Prometheus
    type: prometheus
    url: http://192.168.33.12:9090
    access: proxy
    isDefault: true
    editable: true
  - name: VictoriaMetrics
    type: prometheus
    url: http://192.168.33.13:8428
    access: proxy
    editable: true
  - name: VictoriaLogs
    type: loki
    url: http://192.168.33.14:9428
    access: proxy
    editable: true
    jsonData:
      maxLines: 1000
      timeout: 60s
EOF

# Set correct permissions for Grafana files
sudo chown -R grafana:grafana /etc/grafana/provisioning
sudo chmod -R 644 /etc/grafana/provisioning/datasources/*.yaml

# Start and enable Grafana service
sudo systemctl start grafana-server
sudo systemctl enable grafana-server

# Verify Grafana is running
if sudo systemctl is-active --quiet grafana-server; then
  echo "Grafana is running successfully!"
else
  echo "Error: Grafana failed to start. Check logs with 'sudo journalctl -u grafana-server'"
  exit 1
fi
