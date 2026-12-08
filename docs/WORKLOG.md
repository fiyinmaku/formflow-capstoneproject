# FormFlow Capstone: Work Log

**Student:** MAKU MOFIYINFOLUWA
**Date started:** 07 December 2026

## Log format
Each entry: time, what I did, command(s) run, result, screenshot ID.

---

## Step 1: Setup
- 12:15 Created GitHub, Docker Hub, and Azure accounts. (S01)
- 12:35 Installed and verified Git, Docker, Docker Compose. (S02)
- 12:45 Created repo `formflow-capstoneproject` and cloned it. (S03)
- 12:49 Created folder structure and pushed first commit. (S04, S05)
- 13:05 Ran scripts/step1-verify.sh. Azure Free Trial subscription is Enabled.

### Problems hit and how I fixed them
- `docker: command not found` on first check. Cause: Docker Desktop was not installed. Fix: installed Docker Desktop, restarted, verified in a new terminal. Docker 29.10.1 and Compose v5.8.1 now work.
- `git push` rejected (fetch first). Cause: GitHub's auto-created README commit was not in my local repo. Fix: `git pull origin main --no-rebase`, saved the merge message in Vim (`Esc`, `:wq`), then pushed successfully.

---

## Step 2: Phase 0 Design Worksheet
- 13:30 Decided tier boundaries: Nginx frontend, Node.js backend, PostgreSQL database, each in its own container. Only port 80 is public. (S06)
- 13:35 Chose tagging strategy: short Git commit SHA on every image, no bare `latest`.
- 13:40 Defined how to tell what is live: `IMAGE_TAG` in `.env`, `/api/version` endpoint, `docker ps`, and `deploy-history.log`.
- 13:45 Wrote the rollback procedure (5 steps, using `rollback.sh`).
- 13:50 Wrote the secrets plan: DB password in `.env` on the VM only; Docker Hub and SSH credentials in GitHub Actions secrets.
- 14:00 Updated `.env.example` with placeholder values only and pushed `docs/DESIGN_WORKSHEET.md`.

### Decisions and reasoning
- I chose the commit SHA for tags instead of latest because latest changes every time something is pushed, but a SHA is fixed. That means I can always say exactly which version is running and roll back to a specific working one, which is what the client asked for.
- The backend and database are not exposed publicly because only Nginx needs to be reachable from the internet. Keeping port 5432 closed means nobody can attack the database directly, and the app still works because the containers talk to each other over the internal Docker network.

### Problems hit and how I fixed them
- First draft of the worksheet had tables pasted as tab-separated text, so they would not render on GitHub. Fix: rewrote them with `|` pipes and wrapped the diagram in a code block.
- First draft was too close to the template wording and missed a deviations section and a database rollback caveat. Fix: rewrote the reasoning in my own words and added both.
- My first answer on why `latest` is not enough was too short. Fix: added the consequence for the client (cannot tell what is live, cannot roll back to a specific version).
- Pasted a shell script into WORKLOG.md instead of running it in the terminal, so the file had raw commands and `@WS@` placeholders. Fix: rewrote the whole log file with `cat >`.

---

## Step 3: Build the FormFlow app
- 13:29 Wrote database/init.sql (submissions table).
- 13:29 Wrote backend (Express + pg) with /api/version, /api/health, /api/submissions.
- 13:29 Wrote frontend/index.html (form, recent list, version footer).
- 13:29 Updated .env.example with the variables the code reads.

### Problems hit and how I fixed them
- none yet

---

## Step 4: Dockerfiles
- 13:38 Wrote backend/Dockerfile (node:20-alpine, non-root user, GIT_SHA build arg).
- 13:38 Wrote frontend/Dockerfile and nginx.conf (Nginx proxies /api/ to backend:3000).
- 13:38 Built both images locally tagged with SHA cd68d47. Verified GIT_SHA inside the backend image. (S08)

### Problems hit and how I fixed them
- none yet
- (Step 3) Logged the step before creating the files, so `ls` showed empty folders. Fix: created all files with `cat >` blocks, verified with `ls`, then pushed.

---

## Step 5: docker-compose.yml tested locally
- 13:45 Created .env locally (git-ignored) and docker-compose.yml.
- 13:45 Ran docker compose up -d. All three services running. (S09)
- 13:45 Tested /api/version, /api/health, POST and GET /api/submissions. Browser form works and footer shows the version. (S10)
- 13:45 Confirmed only port 80 is published and backend is not reachable from the host.

### Problems hit and how I fixed them
- none yet
- (Step 5) First `docker compose up` failed with `pull access denied for formflow-backend:88b77a5`. Cause: I built `.env` using `git rev-parse --short HEAD~1` after pushing a new commit, so IMAGE_TAG pointed at a tag that did not exist. I also logged the step as successful before running the tests. Fix: set IMAGE_TAG=cd68d47 explicitly, re-ran compose, and all tests passed (S09, S10). Lesson: never derive the tag from a moving reference like HEAD~1, and verify before logging.

---

## Step 6: Push versioned images to Docker Hub
- 16:41 Created a Docker Hub access token (Read & Write) and logged in with it.
- 16:41 Built both images from commit 9752cee and pushed them tagged 9752cee. No latest tag pushed. (S11, S12)

### Problems hit and how I fixed them
- Screenshot S02 was saved as a .docx and all screenshots had the same filename. Fix: re-saved as real PNGs and renamed them to describe their contents.
- Screenshot filenames contained spaces. Fix: renamed with hyphens.

---

## Day 2: 08 December 2026
- 10:30 Resumed. Steps 1 to 6 complete. Release tag on Docker Hub is 9752cee. Starting Step 7 (Azure VM).

---

## Demo Q&A (my own words)
- Why GIT_SHA is an ARG, not a secret: it is just the commit ID, which is not private. Build args are visible in `docker history`, so real secrets like the DB password are only injected at runtime from `.env` on the VM.
- Why package.json is copied before server.js: Docker caches each layer. If package.json has not changed, it skips the slow `npm install`. Code changes often, so copying it last avoids reinstalling dependencies on every edit.
- Verified `.env` is not tracked by Git: `git ls-files | grep -x ".env"` returned nothing.
