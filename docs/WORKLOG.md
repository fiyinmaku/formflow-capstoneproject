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
