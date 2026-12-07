# FormFlow Capstone: Work Log

**Student:** MAKU MOFIYINFOLUWA
**Date started:** 07 December 2026

## Log format
Each entry: time, what I did, command(s) run, result, screenshot ID.

---

## Step 1: Setup
- [time] Created GitHub, Docker Hub, and cloud accounts. (S01)
- [time] Installed and verified Git, Docker, Docker Compose. (S02)
- [time] Created repo `formflow-capstoneproject` and cloned it. (S03)
- [time] Created folder structure. (S04)

### Problems hit and how I fixed them
- (none yet)
### Problems hit and how I fixed them (added by verify script)
- `docker: command not found` on first check. Cause: Docker Desktop not installed. Fix: installed Docker Desktop, restarted, verified in a new terminal. Docker 29.10.1 and Compose v5.8.1 now work.
- `git push` rejected (fetch first). Cause: GitHub's auto-created README commit was not in my local repo. Fix: `git pull origin main --no-rebase`, saved the merge message in Vim (`Esc`, `:wq`), then pushed successfully.

WS_TIME=$(date -r docs/DESIGN_WORKSHEET.md '+%H:%M')
NOW_TIME=$(date '+%H:%M')

cat >> docs/WORKLOG.md << 'EOF'

---

## Step 2: Phase 0 Design Worksheet
- @WS@ Decided tier boundaries: Nginx frontend, Node.js backend, PostgreSQL database, each in its own container. Only port 80 is public. (S06)
- @WS@ Chose tagging strategy: short Git commit SHA on every image, no bare `latest`.
- @WS@ Defined how to tell what is live: `IMAGE_TAG` in `.env`, `/api/version` endpoint, `docker ps`, and `deploy-history.log`.
- @WS@ Wrote the rollback procedure (5 steps, using `rollback.sh`).
- @WS@ Wrote the secrets plan: DB password in `.env` on the VM only; Docker Hub and SSH credentials in GitHub Actions secrets.
- @NOW@ Updated `.env.example` with placeholder values only.
- @NOW@ Committed and pushed `docs/DESIGN_WORKSHEET.md`.

### Decisions and reasoning
- [In your words: why you chose the commit SHA for tags instead of `latest`.]
- [In your words: why the backend and database are not exposed publicly.]

### Problems hit and how I fixed them
- [Anything that went wrong in this step, or write "none".]
EOF

sed -i "s/@WS@/$WS_TIME/g; s/@NOW@/$NOW_TIME/g" docs/WORKLOG.md
tail -n 25 docs/WORKLOG.md