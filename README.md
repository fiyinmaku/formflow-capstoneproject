# FormFlow: Dockerized 3-Tier App with CI/CD

**Full documentation:** [docs/DOCUMENTATION.md](docs/DOCUMENTATION.md)

A small form-submission app (Nginx frontend, Node.js API, PostgreSQL) deployed to an Azure Linux VM
with a GitHub Actions pipeline. Every image is tagged with the Git commit SHA, so the live version is always
known and a rollback takes seconds.

**Live app:** http://20.169.169.7 (port 80 only)

## Architecture

```
Internet -> [VM:80] Nginx frontend -> backend:3000 -> db:5432
             (public)                 (internal only)  (internal only)
```


| Tier | Container | Role |
|---|---|---|
| Frontend | formflow-frontend | Nginx serves the page and proxies /api/ to the backend |
| Backend | formflow-backend | Node.js/Express API; /api/version shows the running tag |
| Database | formflow-db | PostgreSQL 16 with a named volume (db_data) |

Only port 80 on the frontend is published. The backend and database are reachable only on the internal Docker network.

## Versioning and rollback

- Images are tagged with the short commit SHA, e.g. `fiyinmaku/formflow-backend:6032d84`. `latest` is never pushed.
- Check what is live: `curl http://20.169.169.7/api/version`
- Deploy history: `/opt/formflow/deploy-history.log` on the VM.
- Roll back: `/opt/formflow/rollback.sh <good-tag> manual-rollback` (copy in `scripts/rollback.sh`). Tested once: 6032d84 to 9752cee in 19 seconds. See `docs/ROLLBACK.md`. Roll forward the same way with a newer tag, or use `scripts/demo.sh rollback|forward` to choose from a menu.

## Secrets

None are in the repo or in any Dockerfile.

| Secret | Where it lives |
|---|---|
| POSTGRES_PASSWORD | `.env` on the VM only (chmod 600) |
| DOCKERHUB_USERNAME, DOCKERHUB_TOKEN | GitHub Actions secrets |
| VM_HOST, VM_USER, VM_SSH_KEY | GitHub Actions secrets (dedicated deploy key) |

`.env.example` lists the variables with placeholder values.

## Run locally

```bash
cp .env.example .env        # then set POSTGRES_PASSWORD and IMAGE_TAG (for example 9752cee)
docker compose up -d
curl http://localhost/api/version
```

## Deploy

Push to `main` (changes under frontend/, backend/ or database/). `.github/workflows/deploy.yml` builds both
images, pushes them tagged with the commit SHA, SSHes into the VM, runs `rollback.sh <tag>`, and checks
the live version over port 80.

## Repo layout

| Path | Contents |
|---|---|
| frontend/, backend/ | Source and Dockerfiles |
| database/ | init.sql |
| docker-compose.yml | The three services |
| .github/workflows/ | CI/CD pipeline |
| scripts/ | provision-vm.sh, rollback.sh, step1-verify.sh |
| docs/ | Design worksheet, rollback, incident report, work log, logs, screenshots |

## Documentation

- [Design worksheet](docs/DESIGN_WORKSHEET.md)
- [Work log](docs/WORKLOG.md)
- [Rollback procedure](docs/ROLLBACK.md)
- [Incident report](docs/INCIDENT_REPORT.md)
- Screenshots: `docs/screenshots/`

## Live demo script

`./scripts/demo.sh all` walks through status, ports, a pipeline deploy, a rollback and a roll-forward.
Single commands: `status`, `ports`, `pipeline`, `rollback [TAG]`, `data`, `forward [TAG]`, `history`.
`rollback` and `forward` show a menu of versions when no TAG is given (Enter picks the default). In the `forward` menu, `n` builds a new version through the pipeline if the older ones are faulty.
It needs the deploy key at `~/.ssh/formflow_deploy` (never in the repo).

The documentation is available as [Markdown](docs/DOCUMENTATION.md) and [Word](docs/DOCUMENTATION.docx). The Word file is generated from the Markdown with `pandoc`.
