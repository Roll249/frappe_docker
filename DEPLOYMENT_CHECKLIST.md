# Deployment Checklist for ecombay.online

## Pre-Deployment Tasks
- [ ] Verify domain `ecombay.online` points to your VPS IP address
- [ ] Verify wildcard subdomain `*.ecombay.online` points to your VPS IP address
- [ ] Ensure ports 80 and 443 are open on your firewall
- [ ] SSH access to VPS confirmed
- [ ] Sudo privileges confirmed
- [ ] Minimum 4GB RAM and 20GB disk space available

## Deployment Process
- [ ] Clone this repository on your VPS
- [ ] Run the deployment script: `./deploy_ecombay.sh`
- [ ] Wait for all services to start (approximately 5-10 minutes)
- [ ] Verify all containers are running: `docker ps`
- [ ] Check service status: `docker compose --project-name ecombay -f ~/gitops/ecombay.yaml ps`

## Post-Deployment Tasks
- [ ] Update Traefik password in `~/gitops/traefik.env`
- [ ] Update MariaDB passwords in `~/gitops/mariadb.env` and `~/gitops/ecombay.env`
- [ ] Access https://ecombay.online and change the admin password
- [ ] Access https://traefik.ecombay.online and change the admin password
- [ ] Verify SSL certificates are properly issued
- [ ] Test site functionality

## Security Hardening
- [ ] Configure firewall to only allow necessary ports (22, 80, 443)
- [ ] Set up automatic updates for the OS
- [ ] Configure regular backups
- [ ] Set up monitoring (optional)

## Verification Steps
- [ ] Main site accessible at https://ecombay.online
- [ ] SSL certificate valid and trusted
- [ ] Site loads without errors
- [ ] All services are healthy in `docker ps`
- [ ] Traefik dashboard accessible at https://traefik.ecombay.online
- [ ] Database connectivity verified

## Rollback Plan
If issues occur during deployment:
1. Stop all services: `docker compose --project-name ecombay -f ~/gitops/ecombay.yaml down`
2. Remove containers and volumes if needed
3. Review configuration files
4. Re-run deployment script