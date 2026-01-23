# VPS Deployment Instructions for ecombay.online

This document provides step-by-step instructions for deploying your Frappe/ERPNext application on your Ubuntu VPS with the domain ecombay.online.

## Prerequisites

1. **VPS Requirements:**
   - Ubuntu 20.04 LTS or later
   - At least 4GB RAM (8GB recommended)
   - At least 2 CPU cores
   - 50GB+ free disk space
   - Root or sudo access

2. **Domain Configuration:**
   - Point `ecombay.online` to your VPS IP address
   - Point `*.ecombay.online` (wildcard) to your VPS IP address
   - Allow propagation (may take up to 48 hours, but usually much faster)

3. **Ports:**
   - Port 80 (HTTP) must be open
   - Port 443 (HTTPS) must be open

## Pre-deployment Checklist

- [ ] Domain ecombay.online resolves to your VPS IP
- [ ] Wildcard *.ecombay.online resolves to your VPS IP  
- [ ] Ports 80 and 443 are accessible from the internet
- [ ] You have root or sudo access to your VPS
- [ ] Your VPS has adequate resources (RAM, CPU, disk space)

## Deployment Steps

### Step 1: Connect to your VPS

```bash
ssh username@your_vps_ip
```

### Step 2: Update your system

```bash
sudo apt update && sudo apt upgrade -y
```

### Step 3: Install Git

```bash
sudo apt install -y git
```

### Step 4: Clone this repository or copy the deployment script

Either clone the repository that contains the deployment script:

```bash
git clone https://github.com/your-repo/ecombay-deployment.git
cd ecombay-deployment
```

Or manually create the script by copying its content:

```bash
nano vps_cleanup_and_deploy.sh
```

Then paste the content of the script and save the file.

### Step 5: Make the script executable

```bash
chmod +x vps_cleanup_and_deploy.sh
```

### Step 6: Run the cleanup and deployment script

```bash
./vps_cleanup_and_deploy.sh
```

Follow the prompts in the script. The script will:

1. Clean up any existing Docker containers, networks, and volumes
2. Stop any services using ports 80/443 (Apache, Nginx)
3. Install/verify Docker and Docker Compose
4. Create the necessary directory structure
5. Download the official Frappe Docker production files
6. Configure the deployment for your domain (ecombay.online)
7. Start the services

### Step 7: Monitor the deployment

Monitor the progress with:

```bash
cd ~/gitops && sudo docker compose logs -f
```

Look for healthy services, especially:
- `erpnext-nginx`
- `erpnext-python`
- `erpnext-schedule`
- `erpnext-worker-*`
- `mariadb`
- `traefik`

### Step 8: Check service status

```bash
cd ~/gitops && sudo docker compose ps
```

All services should eventually show "healthy" status.

## Post-Deployment Tasks

### 1. Initial Login
- Visit: https://ecombay.online
- Login with:
  - Email: admin@ecombay.online (or administrator)
  - Password: admin

### 2. Change Default Passwords (CRITICAL)
- Change the administrator password immediately
- Go to: Admin → Users → Administrator → Reset Password
- Also change the password for admin@ecombay.online if it exists

### 3. Update Environment Variables
Edit the environment variables to use secure passwords:

```bash
cd ~/gitops
sudo nano .env
```

Update `MYSQL_ROOT_PASSWORD` to a strong password.

### 4. Update Docker Compose Override File
Update passwords in the override file:

```bash
sudo nano docker-compose.override.yml
```

Change all instances of `your_mariadb_root_password_here` to your new secure password.

Then restart the services:

```bash
sudo docker compose down && sudo docker compose up -d
```

## Security Hardening

### 1. Firewall Configuration
Configure UFW firewall to only allow necessary ports:

```bash
sudo ufw allow ssh
sudo ufw allow http
sudo ufw allow https
sudo ufw enable
```

### 2. Secure MariaDB
Run the security script for MariaDB:

```bash
sudo docker exec -it gitops-mariadb-1 mysql_secure_installation
```

### 3. Regular Backups
Set up regular backups of your data:

```bash
# Backup database
sudo docker exec gitops-mariadb-1 mysqldump -u root -p'your_password' erpnext_ecombay_online > backup_$(date +%Y%m%d_%H%M%S).sql

# Backup sites directory
sudo tar -czf sites_backup_$(date +%Y%m%d_%H%M%S).tar.gz -C ~/gitops/sites .
```

## Maintenance Commands

### View Logs
```bash
# View all logs
cd ~/gitops && sudo docker compose logs

# View specific service logs
sudo docker compose logs erpnext-nginx
sudo docker compose logs erpnext-python
sudo docker compose logs mariadb
```

### Restart Services
```bash
cd ~/gitops
sudo docker compose restart
```

### Update ERPNext
```bash
cd ~/gitops
sudo docker compose pull
sudo docker compose up -d
```

### Check Disk Usage
```bash
df -h
sudo docker system df
```

## Troubleshooting

### Common Issues

#### 1. Certificate Issues
If Let's Encrypt certificates don't generate:
- Verify your domain points to your VPS IP
- Check that ports 80 and 443 are accessible
- Look for errors in the traefik logs:
  ```bash
  sudo docker compose logs traefik
  ```

#### 2. Database Connection Issues
Check if MariaDB is running:
```bash
sudo docker compose ps
```

View MariaDB logs:
```bash
sudo docker compose logs mariadb
```

#### 3. Site Not Created Automatically
Manually create the site:
```bash
sudo docker compose exec erpnext-python bench new-site ecombay.online --db-root-password 'your_password' --admin-password 'admin'
```

#### 4. Service Not Healthy
Check specific service logs:
```bash
sudo docker compose logs <service_name>
```

#### 5. Ports Already in Use
Check what's using ports 80/443:
```bash
sudo lsof -i :80
sudo lsof -i :443
```

Stop conflicting services:
```bash
sudo systemctl stop apache2 nginx
sudo pkill -f apache2
sudo pkill -f nginx
```

## Performance Tuning

### Optimize MariaDB
Add these settings to the mariadb service in your docker-compose.override.yml:

```yaml
mariadb:
  # ... existing config ...
  command: [
    "mysqld",
    "--character-set-server=utf8mb4",
    "--collation-server=utf8mb4_unicode_ci",
    "--max-connections=1000",
    "--max-allowed-packet=64M",
    "--innodb-buffer-pool-size=1G",  # Adjust based on your RAM
    "--query-cache-type=1",
    "--query-cache-size=64M",
    "--tmp-table-size=64M",
    "--max-heap-table-size=64M"
  ]
```

## Monitoring

Monitor your system resources:

```bash
# Check system resources
htop

# Check Docker stats
sudo docker stats

# Check disk usage
df -h
```

## Rollback Plan

If issues occur, you can stop and remove the deployment:

```bash
cd ~/gitops
sudo docker compose down
rm -rf ~/gitops  # Removes all data!
```

## Support

If you encounter issues during deployment:

1. Check the logs first: `sudo docker compose logs <service_name>`
2. Verify your domain points to the correct IP
3. Confirm ports 80/443 are accessible
4. Check firewall settings
5. Review the prerequisites checklist