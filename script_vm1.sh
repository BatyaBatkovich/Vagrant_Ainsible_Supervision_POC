#!/bin/bash
#set -e # Arrêt du script en cas d'erreur

########################################
# UPDATE SYSTEME
########################################

echo "I am vm 1"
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

########################################
# Installation de Node Exporter
########################################

# Aller dans /opt
#cd /opt

# Télécharger la dernière version de Node Exporter
#wget https://github.com/prometheus/node_exporter/releases/download/v1.9.1/node_exporter-1.9.1.linux-amd64.tar.gz
# Extraire l’archive
#tar xvf node_exporter-*.linux-amd64.tar.gz
#mv node_exporter-*.linux-amd64 node_exporter

# Créer un utilisateur système sans accès shell
#useradd --no-create-home --shell /bin/false node_exporter

# Déplacer le binaire
#cp node_exporter/node_exporter /usr/local/bin/
#chown node_exporter:node_exporter /usr/local/bin/node_exporter

# Créer le service systemd pour Node Exporter
#cat <<EOF >/etc/systemd/system/node_exporter.service
#[Unit]
#Description=Node Exporter
#After=network.target

#[Service]
#User=node_exporter
#ExecStart=/usr/local/bin/node_exporter

#[Install]
#WantedBy=default.target
#EOF

# Activer et démarrer Node Exporter
#systemctl daemon-reload
#systemctl enable --now node_exporter

########################################
# Installation de SUPABASE via Docker
########################################

sudo git clone --depth=1 https://github.com/supabase/supabase.git /opt/supabase
cd /opt/supabase/docker
sudo cp .env.example .env
sudo docker compose up -d

#fichier csv
wget https://www.data.gouv.fr/api/1/datasets/r/1ac42ff4-1336-44f8-a221-832039dbc142
mv 1ac42ff4-1336-44f8-a221-832039dbc142 test.csv
sudo mv test.csv /root/test.csv
# on fait la table
head -1 ~/test.csv |
  tr ';' ',' |
  sed 's/ /_/g' |
  awk -F',' '{
      printf "CREATE TABLE mytable (";
      for (i=1; i<=NF; i++) {
          gsub(/"/, "", $i);
          printf "\"%s\" text", $i;
          if (i<NF) printf ", ";
      }
      print ");"
  }' |
  docker exec -i supabase-db psql -U postgres -d postgres

# on copie dans supabase
sudo cat /root/test.csv | docker exec -i supabase-db psql -U postgres -d postgres -c "\COPY mytable FROM STDIN DELIMITER ';' CSV HEADER;"

########################################
# Installation de Push via docker
########################################

sudo docker run -d \
  --name pushgateway \
  -p 9091:9091 \
  prom/pushgateway

docker run -d \
  --name=postgres_exporter \
  -p 9187:9187 \
  -e DATA_SOURCE_NAME="postgresql://postgres:your-super-secret-and-long-postgres-password@192.168.33.11:5432/postgres?sslmode=disable" \
  quay.io/prometheuscommunity/postgres-exporter
