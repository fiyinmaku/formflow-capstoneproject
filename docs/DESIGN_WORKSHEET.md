# Phase 0: Design Worksheet

**Student:** Maku Mofiyinfoluwa  |  **Date:** 07 December 2026

## 2.1 Tier boundaries

```
Internet -> [VM:80] Nginx frontend -> backend:3000 -> db:5432
             (public)                 (internal only)  (internal only)
```

| Tier | Container | Holds | Why its own container |
|---|---|---|---|
| Frontend | formflow-frontend | Static HTML/JS served by Nginx; proxies /api/ to the backend | I can redeploy the UI without restarting the API or touching the database. |
| Backend | formflow-backend | Node.js/Express API: validation, business logic, DB access, /api/version | It is the only tier that holds the DB credentials, and it can be updated or rolled back on its own. |
| Database | formflow-db | PostgreSQL 16 with a named volume | It holds the data, so it must outlive app deploys and rollbacks, and it is never exposed publicly. |

**Network rule:** only port 80 on the frontend is published. Backend and DB are reachable only on the internal Docker network. Fewer open ports means fewer ways in, and the database cannot be attacked directly.

## 2.2 Versioning and tagging strategy

**Tag format:** short Git commit SHA, e.g. `fiyinmaku/formflow-backend:a1b2c3d`. Release milestones may also get `v1.0.0`. Bare `latest` is never pushed.

**Why not `latest`:** latest changes every time something is pushed, so I cannot tell what version is running or roll back to a specific working one. A commit SHA is fixed and traceable.

**How we know what is live:**
1. `.env` on the VM holds `IMAGE_TAG=<sha>`, and compose uses `${IMAGE_TAG}`.
2. The pipeline passes the SHA as a build arg (`GIT_SHA`), and `GET /api/version` returns it.
3. `docker ps --format '{{.Names}} {{.Image}}'` shows the running tags.
4. Every deploy appends timestamp, tag and actor to `/opt/formflow/deploy-history.log`.

**Rollback procedure:**
1. SSH to the VM; run `cat /opt/formflow/deploy-history.log` to find the last known-good tag.
2. Run `/opt/formflow/rollback.sh <good-tag>`.
3. The script updates `IMAGE_TAG` in `.env`, runs `docker compose pull`, then `docker compose up -d`.
4. Verify: `curl http://<VM-IP>/api/version` returns the good tag.
5. The script logs the rollback in `deploy-history.log`.

**Why this fits the brief:** old tags stay in Docker Hub, so rollback takes seconds with no staging environment. **Limitation:** rollback restores code, not data, so database schema changes must stay backward-compatible.

## 2.3 Secrets handling plan

| Secret | Where it lives |
|---|---|
| POSTGRES_PASSWORD | `.env` on the VM only, `chmod 600`, created by hand once |
| DOCKERHUB_USERNAME, DOCKERHUB_TOKEN | GitHub Actions repository secrets (access token, not my password) |
| VM_HOST, VM_USER, VM_SSH_KEY | GitHub Actions repository secrets; the key is a dedicated deploy key |

None of these are hardcoded in a Dockerfile or committed to the repo. `.env` is in `.gitignore`, and `.env.example` has placeholders only.

## Deviations from this worksheet
- The VM is Standard_D2s_v4 in eastus, not a B-series size, because the Free Trial subscription restricted the smaller sizes.
- The pipeline reuses rollback.sh to deploy, so deploy and rollback share one tested mechanism.
- Only the DB password lives on the VM; the deploy key and Docker Hub token are GitHub secrets, as planned.
- In Step 5 I set IMAGE_TAG by hand with HEAD~1, which caused the incident in docs/INCIDENT_REPORT.docx. The pipeline now computes the tag from the commit being built, which is what the worksheet intended.
