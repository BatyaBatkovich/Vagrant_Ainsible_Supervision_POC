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
# === Paramètres ===
VM_VERSION="v1.102.1"
VM_USER="victoriametrics"
VM_DIR="/opt/victoriametrics"
VM_PORT=8428

########################################
# Installation de VictoriaMetrics via systemd
########################################

echo "[1/5] Création de l'utilisateur..."
if ! id "$VM_USER" &>/dev/null; then
  sudo useradd --no-create-home --shell /bin/false "$VM_USER"
fi

echo "[2/5] Téléchargement de VictoriaMetrics $VM_VERSION..."
mkdir -p "$VM_DIR"
cd "$VM_DIR"

until wget -c --tries=0 --waitretry=10 --timeout=30 "https://github.com/VictoriaMetrics/VictoriaMetrics/releases/download/${VM_VERSION}/victoria-metrics-linux-amd64-${VM_VERSION}.tar.gz" -O vm.tar.gz; do
  echo "Échec du téléchargement, nouvelle tentative..."
  sleep 3
done

echo "[3/5] Extraction..."
sudo tar -xzf vm.tar.gz
sudo mv victoria-metrics-linux-amd64-${VM_VERSION}/victoria-metrics-prod .
sudo rm -rf victoria-metrics-linux-amd64-${VM_VERSION} vm.tar.gz
sudo chown -R "$VM_USER":"$VM_USER" "$VM_DIR"

echo "[4/5] Création du service systemd..."
sudo bash -c "cat >/etc/systemd/system/victoriametrics.service" <<EOF
[Unit]
Description=VictoriaMetrics base de données de séries temporelles
After=network.target

[Service]
User=$VM_USER
ExecStart=$VM_DIR/victoria-metrics-prod -storageDataPath=$VM_DIR/data -httpListenAddr=:${VM_PORT}
Restart=on-failure

[Install]
WantedBy=multi-user.target
EOF

echo "[5/5] Démarrage du service..."
sudo systemctl daemon-reload
sudo systemctl enable victoriametrics
sudo systemctl start victoriametrics

echo "VictoriaMetrics est installée et fonctionne sur le port ${VM_PORT}"
echo "Interface web disponible : http://<votre_serveur>:${VM_PORT}"
