#!/bin/bash

echo "==================================================================="
echo "Complete Cleanup and Fresh Deployment Script for VPS"
echo "==================================================================="

echo ""
echo "IMPORTANT: This script is designed to run on your VPS server."
echo "Make sure your domain ecombay.online and *.ecombay.online point to your VPS IP."
echo ""

read -p "Do you want to proceed with the cleanup and deployment? (y/N): " -n 1 -r REPLY
echo
if [[ ! $REPLY =~ ^[Yy]$ ]]; then
    echo "Aborting..."
    exit 1
fi

echo ""
echo "Step 1: Stopping and removing any existing Docker containers/services..."
sudo docker stop $(sudo docker ps -aq) 2>/dev/null || true
sudo docker rm $(sudo docker ps -aq) 2>/dev/null || true

echo ""
echo "Step 2: Removing any existing Docker networks, volumes, and images..."
sudo docker network prune -f 2>/dev/null || true
sudo docker volume prune -f 2>/dev/null || true
sudo docker system prune -f 2>/dev/null || true

# Remove specific volumes and networks that might remain
sudo docker volume ls | grep -i -E "(frappe|erpnext|mariadb|traefik)" | awk '{print $2}' | xargs -r sudo docker volume rm 2>/dev/null || true
sudo docker network ls | grep -i -E "(frappe|erpnext|mariadb|traefik)" | awk '{print $1}' | xargs -r sudo docker network rm 2>/dev/null || true

echo ""
echo "Step 3: Stopping any services that might be using ports 80/443..."
sudo systemctl stop apache2 2>/dev/null || true
sudo systemctl stop nginx 2>/dev/null || true
sudo pkill -f apache2 2>/dev/null || true
sudo pkill -f nginx 2>/dev/null || true

echo ""
echo "Step 4: Checking if ports 80/443 are free..."
if sudo lsof -i :80 > /dev/null 2>&1; then
    echo "Port 80 is still in use. Details:"
    sudo lsof -i :80
else
    echo "Port 80 is free."
fi

if sudo lsof -i :443 > /dev/null 2>&1; then
    echo "Port 443 is still in use. Details:"
    sudo lsof -i :443
else
    echo "Port 443 is free."
fi

echo ""
echo "Step 5: Removing old gitops directory..."
rm -rf ~/gitops

echo ""
echo "Step 6: Installing/updating Docker if needed..."
if ! command -v docker &> /dev/null; then
    echo "Installing Docker..."
    curl -fsSL https://get.docker.com -o get-docker.sh
    sudo sh get-docker.sh
    sudo usermod -aG docker $USER
else
    echo "Docker is already installed."
    sudo docker --version
fi

echo ""
echo "Step 7: Installing Docker Compose if needed..."
if ! command -v docker-compose &> /dev/null; then
    echo "Installing Docker Compose..."
    sudo apt-get update
    sudo apt-get install -y docker-compose-plugin
fi

echo ""
echo "Step 8: Starting Docker service..."
sudo systemctl start docker 2>/dev/null || true
sudo systemctl enable docker 2>/dev/null || true

echo ""
echo "Waiting for Docker to be ready..."
sleep 10

# Verify Docker is running
if sudo docker info > /dev/null 2>&1; then
    echo "Docker is running successfully."
else
    echo "Docker is not running. Attempting to start..."
    sudo dockerd > /dev/null 2>&1 &
    sleep 10
    if sudo docker info > /dev/null 2>&1; then
        echo "Docker started successfully."
    else
        echo "ERROR: Could not start Docker. Please check your system."
        exit 1
    fi
fi

echo ""
echo "Step 9: Creating fresh gitops directory..."
mkdir -p ~/gitops
cd ~/gitops

echo ""
echo "Step 10: Downloading fresh Frappe production deployment files..."
if [ ! -f docker-compose.yml ]; then
    curl -O https://raw.githubusercontent.com/frappe/frappe_docker/main/playbooks/production/images/custom_app_image/docker-compose.yml
else
    echo "docker-compose.yml already exists."
fi

if [ ! -f .env ]; then
    curl -O https://raw.githubusercontent.com/frappe/frappe_docker/main/playbooks/production/images/custom_app_image/.env
else
    echo ".env file already exists."
fi

echo ""
echo "Step 11: Creating custom overrides for your domain..."
cat > docker-compose.override.yml << 'EOF'
version: '3.7'

services:
  traefik:
    command:
      - --providers.docker=true
      - --providers.docker.exposedbydefault=false
      - --entrypoints.web.address=:80
      - --entrypoints.websecure.address=:443
      - --certificatesresolvers.myresolver.acme.httpchallenge=true
      - --certificatesresolvers.myresolver.acme.httpchallenge.entrypoint=web
      - --certificatesresolvers.myresolver.acme.email=admin@ecombay.online
      - --certificatesresolvers.myresolver.acme.storage=/letsencrypt/acme.json
      - --accesslog=true
      - --log.level=DEBUG
    labels:
      - "traefik.enable=true"
    ports:
      - target: 80
        published: 80
        protocol: tcp
        mode: host
      - target: 443
        published: 443
        protocol: tcp
        mode: host
    volumes:
      - /var/run/docker.sock:/var/run/docker.sock:ro
      - letsencrypt:/letsencrypt

  # Site service - for the main site
  erpnext-site-creator:
    environment:
      - SITE_NAME=ecombay.online
      - DB_ROOT_USER=root
      - MYSQL_ROOT_PASSWORD=your_mariadb_root_password_here
      - ADMIN_PASSWORD=admin
      - INSTALL_APPS=erpnext
      - FORCE=1

  erpnext-nginx:
    labels:
      - "traefik.enable=true"
      - "traefik.http.routers.ecombay.rule=Host(\`ecombay.online\`)"
      - "traefik.http.routers.ecombay.tls=true"
      - "traefik.http.routers.ecombay.tls.certresolver=myresolver"
      - "traefik.http.services.ecombay.loadbalancer.server.port=80"

  erpnext-python:
    environment:
      - SITE_NAME=ecombay.online
      - DB_ROOT_USER=root
      - MYSQL_ROOT_PASSWORD=your_mariadb_root_password_here

  erpnext-schedule:
    environment:
      - SITE_NAME=ecombay.online
      - DB_ROOT_USER=root
      - MYSQL_ROOT_PASSWORD=your_mariadb_root_password_here

  erpnext-worker-default:
    environment:
      - WORKER_TYPE=default
      - SITE_NAME=ecombay.online
      - DB_ROOT_USER=root
      - MYSQL_ROOT_PASSWORD=your_mariadb_root_password_here

  erpnext-worker-long:
    environment:
      - WORKER_TYPE=long
      - SITE_NAME=ecombay.online
      - DB_ROOT_USER=root
      - MYSQL_ROOT_PASSWORD=your_mariadb_root_password_here

  erpnext-worker-short:
    environment:
      - WORKER_TYPE=short
      - SITE_NAME=ecombay.online
      - DB_ROOT_USER=root
      - MYSQL_ROOT_PASSWORD=your_mariadb_root_password_here

  erpnext-backend-migrate:
    environment:
      - DB_ROOT_USER=root
      - MYSQL_ROOT_PASSWORD=your_mariadb_root_password_here
      - SITE_NAME=ecombay.online

  mariadb:
    environment:
      - MYSQL_ROOT_PASSWORD=your_mariadb_root_password_here
    volumes:
      - db_data:/var/lib/mysql
    command: [
      "mysqld",
      "--character-set-server=utf8mb4",
      "--collation-server=utf8mb4_unicode_ci",
      "--max-connections=1000",
      "--max-allowed-packet=64M"
    ]

volumes:
  letsencrypt:
  db_data:
EOF

echo ""
echo "Step 12: Updating .env file with your domain settings..."
if [ -f .env ]; then
    sed -i 's/FRAPPE_SITE_NAME=.*/FRAPPE_SITE_NAME=ecombay.online/' .env
    sed -i 's/MARIADB_HOST=.*/MARIADB_HOST=mariadb/' .env
    sed -i 's/REDIS_CACHE=.*/REDIS_CACHE=redis-cache:6379/' .env
    sed -i 's/REDIS_QUEUE=.*/REDIS_QUEUE=redis-queue:6379/' .env
    sed -i 's/REDIS_SOCKETIO=.*/REDIS_SOCKETIO=redis-socketio:6379/' .env
    
    # Set passwords - these should be changed after initial deployment
    sed -i 's/MYSQL_ROOT_PASSWORD=.*/MYSQL_ROOT_PASSWORD=your_mariadb_root_password_here/' .env
    sed -i 's/FRAPPE_ADMIN_PASSWORD=.*/FRAPPE_ADMIN_PASSWORD=admin/' .env
else
    echo "Warning: .env file not found. Creating basic one..."
    cat > .env << 'EOF'
FRAPPE_SITE_NAME=ecombay.online
MARIADB_HOST=mariadb
MYSQL_ROOT_PASSWORD=your_mariadb_root_password_here
FRAPPE_ADMIN_PASSWORD=admin
REDIS_CACHE=redis-cache:6379
REDIS_QUEUE=redis-queue:6379
REDIS_SOCKETIO=redis-socketio:6379
SITES=""
LETSENCRYPT_EMAIL="admin@ecombay.online"
EOF
fi

echo ""
echo "Step 13: Creating directory structure and setting permissions..."
mkdir -p ~/gitops/letsencrypt
sudo chown -R 1000:1000 ~/gitops || true
sudo chmod -R 777 ~/gitops/letsencrypt || true

echo ""
echo "Step 14: Starting the fresh deployment..."
echo "This may take 10-15 minutes for the initial setup..."
sudo docker compose up -d

echo ""
echo "==================================================================="
echo "Deployment initiated successfully!"
echo "==================================================================="
echo ""
echo "Your ERPNext instance is now starting with the following configuration:"
echo "- Domain: ecombay.online"
echo "- Site name: ecombay.online"
echo "- Administrator password: admin (CHANGE THIS IMMEDIATELY AFTER FIRST LOGIN)"
echo ""
echo "To monitor the deployment progress:"
echo "  cd ~/gitops && sudo docker compose logs -f"
echo ""
echo "To check the status of services:"
echo "  cd ~/gitops && sudo docker compose ps"
echo ""
echo "Once all services show 'healthy', visit: https://ecombay.online"
echo ""
echo "IMPORTANT POST-DEPLOYMENT STEPS:"
echo "1. Change the default passwords immediately"
echo "2. Update the MySQL root password in ~/gitops/.env"
echo "3. Update the Frappe admin password through the web interface"
echo ""
echo "For troubleshooting, check logs with: sudo docker compose logs <service-name>"
echo ""