# Frappe Docker Deployment for ecombay.online

This repository contains everything needed to deploy a production-ready Frappe/ERPNext instance on your VPS with the domain `ecombay.online`.

## Files Included

- `deploy_ecombay.sh` - Main deployment script that automates the entire setup process
- `DEPLOYMENT_INSTRUCTIONS.md` - Detailed step-by-step deployment guide
- `DEPLOYMENT_CHECKLIST.md` - Pre-flight checklist to ensure successful deployment

## What Will Be Deployed

The deployment will set up a complete production environment including:

1. **Traefik** - Modern reverse proxy with automatic SSL certificate generation via Let's Encrypt
2. **MariaDB** - Database server for storing all ERPNext data
3. **Redis** - Caching and background job queue management
4. **ERPNext** - Complete business management suite with all required services:
   - Backend (Gunicorn servers)
   - Frontend (Nginx)
   - Websocket server
   - Background workers (short, long)
   - Scheduler

## System Requirements

- Ubuntu 20.04+ VPS
- At least 4GB RAM (8GB+ recommended for production)
- 20GB+ free disk space
- Ports 80 and 443 accessible
- Domain `ecombay.online` pointing to your VPS IP

## Quick Deployment

1. Ensure your domain `ecombay.online` is pointing to your VPS IP address
2. SSH to your VPS
3. Clone this repository
4. Run the deployment script: `./deploy_ecombay.sh`
5. Wait for the installation to complete (~10-15 minutes)
6. Visit https://ecombay.online to access your ERPNext instance

## Post-Deployment Security Steps

1. Change all default passwords immediately:
   - ERPNext admin password (login with Administrator/admin)
   - Traefik dashboard password (`~/gitops/traefik.env`)
   - MariaDB passwords (`~/gitops/mariadb.env` and `~/gitops/ecombay.env`)

2. Update the email addresses in the configuration files

3. Set up regular backups

## Support

For issues with the deployment, refer to:
- `DEPLOYMENT_INSTRUCTIONS.md` for troubleshooting steps
- `DEPLOYMENT_CHECKLIST.md` for verification steps
- The official Frappe documentation at https://frappeframework.com/docs