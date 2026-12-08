# Architecture

    Internet -> [VM:80] Nginx frontend -> backend:3000 -> db:5432
                (public)                 (internal only)  (internal only)

- **Frontend (formflow-frontend):** Nginx serves the static page and proxies /api/ to the backend. It is the only published port (80).
- **Backend (formflow-backend):** Node.js/Express API. Reads DB settings from environment variables. /api/version returns the GIT_SHA baked in at build time.
- **Database (formflow-db):** PostgreSQL 16 with the named volume db_data. Not exposed outside the Docker network.
- **Network:** one internal Docker network. Azure NSG allows only ports 22 (deploy SSH) and 80.
- **Delivery:** GitHub Actions builds both images, tags them with the short commit SHA, pushes to Docker Hub, SSHes to the VM and runs rollback.sh, then checks /api/version over port 80.
- **Host:** Azure VM, Ubuntu 22.04, Standard_D2s_v4, eastus, static public IP.
