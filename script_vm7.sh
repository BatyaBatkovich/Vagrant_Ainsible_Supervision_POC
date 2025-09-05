#!/bin/bash
#set -e # Arrêt du script en cas d'erreur

########################################
# UPDATE SYSTEME
########################################

echo "I am vm 7"
sudo apt-get update -y

sudo apt-get install -y ca-certificates curl gnupg lsb-release

sudo mkdir -p /etc/apt/keyrings
curl -fsSL https://download.docker.com/linux/ubuntu/gpg | sudo gpg --dearmor -o /etc/apt/keyrings/docker.gpg

echo \
  "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.gpg] https://download.docker.com/linux/ubuntu \
  $(lsb_release -cs) stable" | sudo tee /etc/apt/sources.list.d/docker.list >/dev/null

sudo apt-get update
sudo apt-get install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin

docker --version

########################################
# Installation de Web server
########################################

mkdir -p my-frontend
cd my-frontend || exit

cat >index.html <<EOF
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <title>My page</title>
    <style>
        body { font-family: Arial, sans-serif; text-align: center; margin-top: 50px; }
    </style>
</head>
<body>
    <h1>Hello</h1>
    <p>Meow</p>
</body>
</html>
EOF

cat >default.conf <<EOF
server {
    listen 80;
    server_name localhost;

    location / {
        root /usr/share/nginx/html;
        index index.html;
    }

    # stub_status для Prometheus
    location /stub_status {
        stub_status;
        allow 127.0.0.1;  
        deny all;
    }
}
EOF

cat >Dockerfile <<EOF
FROM nginx:alpine

COPY index.html /usr/share/nginx/html/index.html
COPY default.conf /etc/nginx/conf.d/default.conf

EXPOSE 80
CMD ["nginx", "-g", "daemon off;"]
EOF

sudo docker build -t my-frontend .

sudo docker run -d --name my-frontend -p 8080:80 my-frontend

echo "Фронтенд запущен на http://localhost:8080"

########################################
# download nginx-prometheus-exporter
########################################

sudo docker run -d --name nginx-exporter -p 9113:9113 \
  --link my-frontend:nginx \
  nginx/nginx-prometheus-exporter:latest \
  -nginx.scrape-uri http://nginx:80/stub_status

echo "Nginx exporter запущен на http://localhost:9113/metrics"
