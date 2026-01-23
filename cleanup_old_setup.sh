#!/bin/bash

echo "Starting cleanup of old Frappe/Docker setup..."

# Stop and remove all containers
echo "Stopping all containers..."
docker stop $(docker ps -aq) 2>/dev/null || true

echo "Removing all containers..."
docker rm $(docker rm -f $(docker ps -aq)) 2>/dev/null || true

# Remove all volumes related to frappe/erpnext
echo "Removing volumes..."
docker volume prune -f
docker volume ls | grep -i -E "(frappe|erpnext|mariadb|traefik)" | awk '{print $2}' | xargs -r docker volume rm 2>/dev/null || true

# Remove all networks related to frappe/erpnext
echo "Removing networks..."
docker network ls | grep -i -E "(frappe|erpnext|mariadb|traefik)" | awk '{print $1}' | xargs -r docker network rm 2>/dev/null || true

# Remove all images related to frappe/erpnext
echo "Removing images..."
docker image ls | grep -i -E "(frappe|erpnext|mariadb|traefik)" | awk '{print $3}' | xargs -r docker rmi -f 2>/dev/null || true

# Clean up any remaining system resources
echo "Pruning unused Docker resources..."
docker system prune -f

# Kill any processes that might be using ports 80/443
echo "Killing processes on ports 80 and 443 if any..."
sudo fuser -k 80/tcp 2>/dev/null || true
sudo fuser -k 443/tcp 2>/dev/null || true

# Check for and stop any running web servers
echo "Checking for and stopping Apache/Nginx if running..."
sudo systemctl stop apache2 2>/dev/null || true
sudo systemctl stop nginx 2>/dev/null || true

# Remove gitops directory if it exists (contains old configurations)
echo "Removing old gitops directory if exists..."
rm -rf ~/gitops

echo "Cleanup completed!"