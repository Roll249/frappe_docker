#!/bin/bash
# Deployment script for Frappe Docker on ecombay.online VPS

set -e  # Exit on any error

echo "Starting deployment of Frappe Docker on ecombay.online..."

# Create gitops directory for configuration files
mkdir -p ~/gitops

# 1. Install Docker if not present
if ! command -v docker &> /dev/null; then
    echo "Installing Docker..."
    apt update
    curl -fsSL https://get.docker.com | bash
    systemctl enable docker
    systemctl start docker
    usermod -aG docker $USER
fi

# 2. Install Docker Compose V2 if not present
if ! command -v docker compose &> /dev/null; then
    echo "Installing Docker Compose V2..."
    DOCKER_CONFIG=${DOCKER_CONFIG:-$HOME/.docker}
    mkdir -p $DOCKER_CONFIG/cli-plugins
    curl -SL https://github.com/docker/compose/releases/latest/download/docker-compose-linux-x86_64 -o $DOCKER_CONFIG/cli-plugins/docker-compose
    chmod +x $DOCKER_CONFIG/cli-plugins/docker-compose
fi

# 3. Create Traefik configuration
echo "Creating Traefik configuration..."
cat > ~/gitops/traefik.env << EOF
TRAEFIK_DOMAIN=traefik.ecombay.online
EMAIL=your-email-here@example.com
HASHED_PASSWORD='$(openssl passwd -apr1 changeit)'
EOF

echo "Deploying Traefik reverse proxy..."
docker compose --project-name traefik \
  --env-file ~/gitops/traefik.env \
  -f overrides/compose.traefik.yaml \
  -f overrides/compose.traefik-ssl.yaml up -d

echo "Waiting for Traefik to start..."
sleep 15

# 4. Create MariaDB configuration
echo "Creating MariaDB configuration..."
cat > ~/gitops/mariadb.env << EOF
DB_ROOT_PASSWORD=secure_mariadb_root_password_change_me
DB_PASSWORD=secure_mariadb_user_password_change_me
EOF

echo "Deploying MariaDB..."
docker compose --project-name mariadb --env-file ~/gitops/mariadb.env -f overrides/compose.mariadb-shared.yaml up -d

echo "Waiting for MariaDB to start..."
sleep 45

# 5. Create Frappe/ERPNext configuration for ecombay.online
echo "Creating ERPNext configuration for ecombay.online..."
cp example.env ~/gitops/ecombay.env
sed -i 's/DB_PASSWORD=123/DB_PASSWORD=secure_mariadb_user_password_change_me/g' ~/gitops/ecombay.env
sed -i 's/DB_HOST=/DB_HOST=mariadb-database/g' ~/gitops/ecombay.env
sed -i 's/DB_PORT=/DB_PORT=3306/g' ~/gitops/ecombay.env
sed -i 's/LETSENCRYPT_EMAIL=mail@example.com/LETSENCRYPT_EMAIL=your-email-here@example.com/g' ~/gitops/ecombay.env
sed -i 's/SITES=`erp.example.com`/SITES=`ecombay.online`/g' ~/gitops/ecombay.env
echo 'ROUTER=ecombay' >> ~/gitops/ecombay.env
echo "BENCH_NETWORK=ecombay" >> ~/gitops/ecombay.env

# Generate the final compose file
docker compose --project-name ecombay \
  --env-file ~/gitops/ecombay.env \
  -f compose.yaml \
  -f overrides/compose.redis.yaml \
  -f overrides/compose.multi-bench.yaml \
  -f overrides/compose.multi-bench-ssl.yaml config > ~/gitops/ecombay.yaml

echo "Deploying ERPNext services..."
docker compose --project-name ecombay -f ~/gitops/ecombay.yaml up -d

echo "Waiting for ERPNext services to start..."
sleep 90

# 6. Create the main site
echo "Creating ecombay.online site..."
# Wait a bit more to ensure all services are ready
sleep 120

# Retry the site creation in case of failure
max_attempts=5
attempt=1
while [ $attempt -le $max_attempts ]; do
  echo "Attempting to create site (attempt $attempt/$max_attempts)..."
  if docker compose --project-name ecombay exec backend sh -c "bench new-site --mariadb-root-password secure_mariadb_root_password_change_me --admin-password admin ecombay.online"; then
    echo "Site created successfully!"
    break
  else
    echo "Site creation failed, waiting before retry..."
    sleep 30
    attempt=$((attempt+1))
  fi
done

if [ $attempt -gt $max_attempts ]; then
  echo "Failed to create site after $max_attempts attempts."
  echo "Check the logs with: docker compose --project-name ecombay -f ~/gitops/ecombay.yaml logs"
  echo "You can also try manually creating the site later with:"
  echo "docker compose --project-name ecombay exec backend bench new-site --mariadb-root-password secure_mariadb_root_password_change_me --admin-password admin ecombay.online"
  exit 1
fi

echo "Installation completed!"
echo ""
echo "Your ERPNext instance is now running:"
echo "- Main site: https://ecombay.online"
echo "- Traefik dashboard: https://traefik.ecombay.online (login: admin/changeit)"
echo ""
echo "Important security notes:"
echo "- Change the default passwords in the environment files located in ~/gitops/"
echo "- Update the admin password for the ERPNext site immediately after first login"
echo "- Replace 'changeit' with a strong password in the traefik configuration"
echo "- Update the email addresses in the configuration files"
echo ""
echo "To complete the setup, please:"
echo "1. Visit https://ecombay.online and log in with Administrator/admin"
echo "2. Change the administrator password immediately"
echo "3. Visit https://traefik.ecombay.online and change the traefik password"
echo "4. Update passwords in ~/gitops/ files with strong passwords"