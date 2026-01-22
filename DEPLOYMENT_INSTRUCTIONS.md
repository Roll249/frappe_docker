# Deployment Instructions for ecombay.online

This document provides detailed instructions for deploying the Frappe Docker setup on your VPS with the domain `ecombay.online`.

## Prerequisites

Before proceeding with the deployment, ensure you have:

1. A VPS running Ubuntu (recommended Ubuntu 20.04 LTS or higher)
2. Domain `ecombay.online` pointing to your VPS IP address
3. SSH access to your VPS
4. Sudo privileges on the VPS

## DNS Configuration

Make sure the following DNS records are set up for your domain `ecombay.online`:

```
A Record: ecombay.online -> [YOUR_VPS_IP]
A Record: *.ecombay.online -> [YOUR_VPS_IP] (wildcard for subdomains)
```

## Deployment Steps

### 1. Clone the Repository

On your VPS, clone this repository:

```bash
git clone https://github.com/frappe/frappe_docker.git
cd frappe_docker
```

### 2. Run the Deployment Script

Execute the deployment script (it will install Docker and Docker Compose if not present):

```bash
./deploy_ecombay.sh
```

The script will:
- Install Docker and Docker Compose if not present
- Deploy Traefik as a reverse proxy with SSL support
- Deploy MariaDB as the database server
- Deploy ERPNext services
- Create the main site `ecombay.online`

### 3. Security Configuration

After successful deployment, you must update the default passwords:

1. **Update Traefik credentials**:
   - Change the password in `~/gitops/traefik.env`
   - Update the hashed password using: `openssl passwd -apr1 your_new_password`
   - Restart Traefik: `docker compose --project-name traefik -f overrides/compose.traefik.yaml -f overrides/compose.traefik-ssl.yaml up -d`

2. **Update Database Passwords**:
   - Change passwords in `~/gitops/mariadb.env`
   - Update the corresponding password in `~/gitops/ecombay.env`
   - Restart the services

3. **Update ERPNext Admin Password**:
   - Access the site at https://ecombay.online
   - Log in with username `Administrator` and password `admin`
   - Change the password immediately

## Services Information

After deployment, the following services will be available:

- **Main Site**: https://ecombay.online
- **Traefik Dashboard**: https://traefik.ecombay.online
  - Username: `admin`
  - Password: `changeit` (change this immediately!)

## Maintenance Commands

### View Logs
```bash
# View all ERPNext logs
docker compose --project-name ecombay -f ~/gitops/ecombay.yaml logs -f

# View specific service logs
docker compose --project-name ecombay -f ~/gitops/ecombay.yaml logs -f backend
```

### Backup
```bash
# Execute backup inside the backend container
docker compose --project-name ecombay exec backend bench --site ecombay.online backup
```

### Update ERPNext Version
Edit the `~/gitops/ecombay.env` file to change the `ERPNEXT_VERSION`, then:
```bash
docker compose --project-name ecombay -f ~/gitops/ecombay.yaml down
docker compose --project-name ecombay -f ~/gitops/ecombay.yaml pull
docker compose --project-name ecombay -f ~/gitops/ecombay.yaml up -d
```

## Troubleshooting

### If the site doesn't load
1. Check if all containers are running:
   ```bash
   docker ps
   ```
2. Check container logs:
   ```bash
   docker compose --project-name ecombay -f ~/gitops/ecombay.yaml logs
   ```

### If SSL certificates don't generate
1. Check Traefik logs:
   ```bash
   docker compose --project-name traefik --env-file ~/gitops/traefik.env -f overrides/compose.traefik.yaml -f overrides/compose.traefik-ssl.yaml logs
   ```
2. Verify DNS records are properly configured and propagated

### Reset the Installation
To remove all containers and start fresh:
```bash
docker compose --project-name ecombay -f ~/gitops/ecombay.yaml down
docker compose --project-name traefik --env-file ~/gitops/traefik.env -f overrides/compose.traefik.yaml -f overrides/compose.traefik-ssl.yaml down
docker compose --project-name mariadb --env-file ~/gitops/mariadb.env -f overrides/compose.mariadb-shared.yaml down
```

## Important Notes

1. **Security**: Change all default passwords immediately after installation
2. **Backups**: Set up regular backups for your production system
3. **Monitoring**: Consider implementing monitoring for your production system
4. **Updates**: Regularly update ERPNext to the latest stable version