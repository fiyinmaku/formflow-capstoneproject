# FormFlow: Project Documentation

**Student:** Maku Mofiyinfoluwa\
**Project:** Dockerized 3-Tier App with Full CI/CD (individual)\
**Date:** 9 December 2026 (updated 11 December 2026)\
**Live app:** http://20.169.169.7 (port 80 only)\
**Repository:** https://github.com/fiyinmaku/formflow-capstoneproject

This document explains what was built, why, and how it was deployed, with screenshots as evidence. Supporting files: [Design worksheet](https://github.com/fiyinmaku/formflow-capstoneproject/blob/main/docs/DESIGN_WORKSHEET.md), [Architecture](https://github.com/fiyinmaku/formflow-capstoneproject/blob/main/docs/ARCHITECTURE.md), [Rollback](https://github.com/fiyinmaku/formflow-capstoneproject/blob/main/docs/ROLLBACK.md), [Incident report](https://github.com/fiyinmaku/formflow-capstoneproject/blob/main/docs/INCIDENT_REPORT.md), [Work log](https://github.com/fiyinmaku/formflow-capstoneproject/blob/main/docs/WORKLOG.md), [Screenshot index](https://github.com/fiyinmaku/formflow-capstoneproject/blob/main/docs/SCREENSHOTS.md).

---

## 1. Overview and design decisions

**The client problem.** FormFlow needs to ship changes often until an investor demo. The team must always know exactly which version is live, must be able to go back quickly if a deploy breaks, and does not want to pay for a staging environment. These requirements pull against each other: shipping fast is risky without a safety net.

**The answer: versions are the safety net.** Every image is tagged with the short Git commit SHA (for example `fiyinmaku/formflow-backend:6032d84`). The `latest` tag is never pushed.

| Requirement | How the design meets it |
|---|---|
| Ship frequently | GitHub Actions builds, pushes and deploys on every push to `main` |
| Know what is live | `GET /api/version` returns the SHA baked in at build time; the footer shows it; `deploy-history.log` records every deploy |
| Fast, reliable rollback | Old images stay in Docker Hub; `rollback.sh <tag>` redeploys one in about 19 seconds |
| No staging cost | Immutable tags and a tested rollback replace a second environment |

**Why not `latest`.** It moves every time something is pushed, so you cannot tell what is running and cannot return to a specific working version.

Full reasoning is in the [design worksheet](https://github.com/fiyinmaku/formflow-capstoneproject/blob/main/docs/DESIGN_WORKSHEET.md).

![Design worksheet rendered on GitHub](screenshots/S06-design-worksheet.png)

---

## 2. Architecture

```
Internet -> [VM:80] Nginx frontend -> backend:3000 -> db:5432
             (public)                 (internal only)  (internal only)
```

| Tier | Container | What it does | Why separate |
|---|---|---|---|
| Frontend | `formflow-frontend` | Nginx serves the page and proxies `/api/` to the backend | UI changes can be released without touching data logic |
| Backend | `formflow-backend` | Node.js/Express API: validation, DB access, `/api/version` | Only tier holding DB credentials; updates independently |
| Database | `formflow-db` | PostgreSQL 16 with the named volume `db_data` | Stateful; must survive redeploys and rollbacks |

Only port 80 on the frontend is published. The backend and database are reachable only on the internal Docker network. The Azure network security group allows ports 22 (SSH for deploys) and 80 only.

**Host:** Azure VM, Ubuntu 22.04 LTS, `Standard_D2s_v4`, region `eastus`, static public IP `20.169.169.7`.

---

## 3. Configuration

### 3.1 The application

- `database/init.sql` creates the `submissions` table.
- `backend/server.js` exposes `/api/version`, `/api/health`, and `POST`/`GET /api/submissions`. All settings come from environment variables.
- `frontend/index.html` is a form page with a recent-submissions list and a version footer.

![App source files: backend, database and frontend](screenshots/S07-app-files.png)

### 3.2 Dockerfiles

- **Backend:** `node:20-alpine`, dependencies installed before the code is copied (layer caching), `GIT_SHA` passed as a build argument, runs as the non-root `node` user.
- **Frontend:** `nginx:1.27-alpine` with `nginx.conf` proxying `/api/` to `backend:3000`.

`GIT_SHA` is a build argument and not a secret because a commit ID is not sensitive. Real secrets are never baked into images.

![Local image build and GIT_SHA check](screenshots/S08-docker-build.png)

![Image build starting](screenshots/S08a-build-start.png)

### 3.3 Docker Compose

`docker-compose.yml` runs the three services. Image names use `${DOCKERHUB_USERNAME}` and `${IMAGE_TAG}`, so changing one line in `.env` changes the running version. Only the frontend has a `ports:` entry. The database has a health check, and the backend waits for it.

Tested locally before any cloud work:

![Local compose tests: containers, version, health, submissions](screenshots/S09-compose-tests.png)

![Local browser test showing a saved entry and version footer](screenshots/S10-browser-local.png)

### 3.4 Secrets

No secret is hardcoded in a Dockerfile or committed to the repo. `.env` is in `.gitignore`, and `.env.example` holds placeholders only.

| Secret | Where it lives |
|---|---|
| `POSTGRES_PASSWORD` | `.env` on the VM only (`chmod 600`), typed on the VM |
| `DOCKERHUB_USERNAME`, `DOCKERHUB_TOKEN` | GitHub Actions repository secrets (access token, not password) |
| `VM_HOST`, `VM_USER`, `VM_SSH_KEY` | GitHub Actions repository secrets; the key is a dedicated deploy key |

![GitHub repository secrets (names only; values are hidden)](screenshots/S20-github-secrets.png)

---

## 4. Deployment, step by step

### 4.1 Accounts, tools, repository

Created GitHub, Docker Hub and Azure accounts, installed Git and Docker, created the repository and folder structure.

![GitHub account with the project repository](screenshots/S01-github.png)

![Tool versions: git, docker, compose, hello-world](screenshots/S02-tool-versions.png)

![Empty repository on GitHub](screenshots/S03-empty-repo.png)

![Creating the project folder structure in the terminal](screenshots/S04-folder-structure.png)

![Repository on GitHub after the first push](screenshots/S05-repo-pushed.png)

### 4.2 Build and push versioned images to Docker Hub

Built both images from commit `9752cee`, logged in with an access token, and pushed them tagged `9752cee`. No `latest` tag was pushed.

![Build and push output](screenshots/S11-build-and-push.png)

![Docker Hub repositories created by the push](screenshots/S12-dockerhub-tags.png)

### 4.3 Provision the Linux VM on Azure

A dedicated ed25519 deploy key was created outside the repository. `scripts/provision-vm.sh` creates the resource group `rg-formflow` and the VM, and opens port 80.

![VM overview: running, public IP visible](screenshots/S13-vmformflow-overview.png)

![Network rules: only ports 22 and 80](screenshots/S14-vmformflow-networksetting.png)

![SSH login with the deploy key](screenshots/S15-ssh-login.png)

### 4.4 Manual deployment on the VM

Installed Docker on the VM, created `/opt/formflow` with `docker-compose.yml`, `database/init.sql` and a `chmod 600` `.env` (`IMAGE_TAG=9752cee`), pulled the images and started the stack. Doing it by hand first meant the pipeline automated steps I already understood.

![Docker and hello-world on the VM](screenshots/S16-vm-docker-hello.png)

![docker compose ps on the VM: three containers, database healthy](screenshots/S17-vm-compose-ps.png)

![Browser on the public IP showing the 9752cee footer](screenshots/S18-browser-vm-9752cee.png)

![Curl results from my laptop: version, health, ports 3000 and 5432 unreachable](screenshots/S19-curl-results.png)

### 4.5 CI/CD pipeline (GitHub Actions)

`.github/workflows/deploy.yml` runs on every push to `main` that changes `frontend/`, `backend/`, `database/` or the workflow itself.

1. **build-and-push:** computes the short SHA of the commit, builds both images (passing `GIT_SHA`), and pushes them tagged with that SHA.
2. **deploy** (runs only if the build succeeded): sets up the SSH key from a secret, runs `/opt/formflow/rollback.sh <sha> github-actions` on the VM, then checks `/api/version` over port 80 and fails if the new SHA is not live.

No person types a tag, so the wrong tag cannot be deployed by hand. The same `rollback.sh` handles deploys and rollbacks, so there is one tested mechanism.

The first run failed and the second passed (see section 6).

![Run #2 passed: both jobs green](screenshots/S21-pipeline-green.png)

![Workflow run list](screenshots/S21b-run-list.png)

![Deploy on the VM step log](screenshots/S22-deploy-step-log.png)

![Browser showing the new version after the pipeline deploy](screenshots/S23-browser-new-version.png)

![Docker Hub: backend tags 9752cee and 6032d84](screenshots/S24-dockerhub-two-tags.png)

![Docker Hub: frontend tags](screenshots/S24b-dockerhub-frontend-tags.png)

---

## 5. Rollback (performed and tested)

Procedure (see [ROLLBACK.md](https://github.com/fiyinmaku/formflow-capstoneproject/blob/main/docs/ROLLBACK.md)):

1. Read `/opt/formflow/deploy-history.log` on the VM to find the last known-good tag.
2. Run `/opt/formflow/rollback.sh <good-tag> manual-rollback`.
3. The script sets `IMAGE_TAG` in `.env`, runs `docker compose pull` and `docker compose up -d`, and waits until `/api/version` returns that tag. If the tag does not exist, the pull fails first and the running version stays up.
4. Verify with `curl http://20.169.169.7/api/version`.
5. The script appends the action to `deploy-history.log`.

**Interactive version picker (demo helper).** For the live demo, `scripts/demo.sh` wraps the same VM script so the version can be chosen from a menu instead of typed:

- `./scripts/demo.sh rollback` lists every earlier version found in `deploy-history.log` (newest first, excluding the live one). Pick a number or type a tag; pressing Enter selects the most recent earlier version. `./scripts/demo.sh rollback TAG` skips the menu.
- `./scripts/demo.sh forward` is the roll-forward: it lists all other known versions, defaults to the version that was live before the rollback (remembered in `~/.formflow_demo_last`), and accepts a number or a typed tag. `./scripts/demo.sh forward TAG` skips the menu.
- The roll-forward menu also has an **`n` option (build a new version)** for the case where the older versions are faulty. It commits a small change under `frontend/`, pushes it, and the CI/CD pipeline builds and deploys a new commit-tagged image. The script then waits until `/api/version` shows the new tag (about 2-4 minutes).
- Both call `/opt/formflow/rollback.sh <tag> manual-rollback` or `manual-roll-forward`, so the action is recorded in `deploy-history.log`. Tags are validated (`A-Z a-z 0-9 . _ -`) before anything runs.

**Roll-forward.** Rolling forward is the same operation in the other direction: set `IMAGE_TAG` to the newer, already-published tag and let the script pull, start and verify it. No rebuild is needed because every version stays on Docker Hub.

**Test performed:** rolled back `6032d84` to `9752cee`, then rolled forward again.

- Time taken: **19 seconds** (`real 0m19.187s`), with no rebuild.
- Only the backend and frontend containers were recreated. The database container kept running, and the earlier submission was still present afterwards.

**Interactive picker test (11 December):** rolled back `bee52f2` to `0190c66` in 19 seconds using the menu, rolled forward, then chose `n` to build a new version. The pipeline built and deployed `be5741c` in 1 minute 11 seconds.

![Before: live version 6032d84 and deploy history](screenshots/S25-output-beforeproof.png)

![Rollback command: OK line and elapsed time](screenshots/S26-rollback-ok-realtime.png)

![After rollback: version 9752cee and history log](screenshots/S27-after-rollback-history.png)

![Browser showing the old footer after rollback](screenshots/S28-browser-showing-oldfooter.png)

![Interactive rollback menu in demo.sh](screenshots/S31-rollback-menu.png)

![Rollback result: OK line, live version 0190c66 and elapsed time (19 s)](screenshots/S31b-rollback-result.png)

![Interactive roll-forward menu with the new-version option](screenshots/S32-forward-menu.png)

**Roll-forward by building a new version.** Choosing `n` in the roll-forward menu commits a change under `frontend/` and pushes it. The pipeline builds a new commit-tagged image and deploys it.

![Pipeline run triggered by the new-version option, both jobs green](screenshots/S33-new-version-pipeline.png)

![Browser footer and /api/version showing the new tag](screenshots/S34-new-version-live.png)

**Audit trail and final state.** `deploy-history.log` records every deploy, rollback and roll-forward in order. `docker compose ps` confirms three containers running with only port 80 published.

![deploy-history.log: rollbacks, roll-forwards and the new build be5741c deployed by github-actions](screenshots/S35-history-log.png)

![docker compose ps: three containers, only port 80 published](screenshots/S36-compose-ps-final.png)

**Limitation.** Rollback restores code, not data. Database schema changes must stay backward-compatible.

---

## 6. Challenges and solutions

| Where | Problem | Cause | Fix |
|---|---|---|---|
| Setup | `docker: command not found` | Docker Desktop not installed | Installed it, restarted, verified in a new terminal |
| Setup | `git push` rejected | GitHub's auto-created README commit was missing locally | `git pull origin main --no-rebase`, then push |
| Terminals | Repo commands run on the VM or in PowerShell ("No such file", "&& not valid") | Wrong terminal; the repo exists only on my laptop in Git Bash | Check the prompt first and use Git Bash for repo work |
| VM script | `provision-vm.sh: No such file or directory` | The script file had not been created yet | Created it with a `cat >` block, then ran it |
| Work log | Shell script pasted into `WORKLOG.md` | Pasted a `cat >> ... << EOF` block into a file instead of running it | Rewrote the file with `cat >` in the terminal |
| Local compose test | `pull access denied ... 88b77a5` | Tag set with `HEAD~1`, which moved after a new commit | Set the tag explicitly to `cd68d47` (full report below) |
| VM | `SkuNotAvailable` for many sizes | Free Trial capacity restrictions | Tried sizes in a loop until `Standard_D2s_v4` worked in `eastus` |
| VM | `AuthorizationFailed` | Stale CLI session or wrong subscription | `az login` again and set the correct subscription |
| VM | SSH timed out once | Transient network issue | Retried and connected; VM and rules were fine |
| Pipeline | Run #1: "Invalid workflow file" | Shell command and stray `EOF` pasted into the YAML | Overwrote the file by running the `cat` block in the terminal |
| Pipeline | Run #1: `Username required` | Secret named `DOCKERHUB_FIYINMAKU` instead of `DOCKERHUB_USERNAME` | Created the secret with the exact name and re-ran |
| Screenshots | Names with spaces or `#`, a `.docx` saved as a screenshot | Manual saving | Renamed to hyphenated `.png` files |

Evidence for the pipeline failure:

![First pipeline run failed](screenshots/S21a-pipeline-first-failure.png)

---

## 7. Incident summary (wrong IMAGE_TAG in the local compose test)

**Symptom.** `docker compose up -d` failed with `pull access denied for fiyinmaku/formflow-backend, repository does not exist` and `No such image: ...:88b77a5`. No container started, and `curl http://localhost/api/version` could not connect to port 80.

**Investigation.** The error named tag `88b77a5`, but the images I had built were tagged `cd68d47`. `docker images` confirmed only `cd68d47` existed, and Docker Hub had nothing yet. `.env` had been generated with `git rev-parse --short HEAD~1`, which moved after a new commit.

**Root cause.** The tag came from a moving Git reference, so it pointed at an image that was never built or pushed.

**Fix.** Set `IMAGE_TAG=cd68d47` explicitly and re-ran compose. The failure was reproduced afterwards to capture evidence.

**Design reflection.** SHA tagging made the failure loud and easy to catch (`latest` would have hidden it), but the worksheet did not say who sets the tag, so I set it by hand. The pipeline now computes the tag from the commit being built, and `rollback.sh` verifies the live version after every deploy.

![Failure reproduced locally](screenshots/S29-step5-failure.png)

![After the fix: version cd68d47](screenshots/S30-step5-fixed.png)

Full report: [INCIDENT_REPORT.docx](https://github.com/fiyinmaku/formflow-capstoneproject/blob/main/docs/INCIDENT_REPORT.docx).

---

## 8. Repository layout

| Path | Contents |
|---|---|
| `frontend/`, `backend/` | Source code and Dockerfiles |
| `database/` | `init.sql` |
| `docker-compose.yml` | The three services |
| `.github/workflows/deploy.yml` | CI/CD pipeline |
| `scripts/` | `provision-vm.sh`, `rollback.sh`, `demo.sh`, `step1-verify.sh` |
| `docs/` | Documentation, worksheet, logs and screenshots |

A clean clone contains everything except `.env`, which is created from `.env.example` (see the README).

---

## 9. Demo

The source files are in the repository folders listed in section 8. The live demo can be repeated with `./scripts/demo.sh all` (status, ports, a pipeline deploy, a rollback and a roll-forward).

**Evidence without the VM.** The VM is deallocated after grading to save cost, so the full flow is also shown through the numbered screenshots in this document:

| Stage | Screenshots |
|---|---|
| Design and setup | S01-S07 |
| Build and local test | S08-S10 |
| Docker Hub, versioned images | S11, S12, S24, S24b |
| Azure VM, ports and SSH | S13-S17 |
| Running app on the public IP | S18, S19 |
| CI/CD pipeline and secrets | S20-S23 |
| Rollback and roll-forward | S25-S28, S31-S36 (including S31b) |
| Incident (bad tag) | S29, S30 |
