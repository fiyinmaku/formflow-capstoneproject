#!/usr/bin/env bash
# Step 1 verification: tool versions, nested-repo check, work log update, push.
LOG="docs/logs/step1-verification.txt"
mkdir -p docs/logs

{
echo "===== Step 1 verification: $(date '+%Y-%m-%d %H:%M:%S') ====="

echo; echo "--- Tool versions (Screenshot S02) ---"
git --version
docker --version
docker compose version
docker run hello-world

echo; echo "--- Nested repo check ---"
if git -C .. rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  echo "WARNING: parent folder is inside a Git repo. Paste the output below to me:"
  git -C .. status | head -n 5
else
  echo "OK: parent folder is not a Git repo."
fi

echo; echo "--- This repo's status ---"
git status --short
git log --oneline | head -n 5

echo; echo "--- Azure CLI (optional) ---"
if command -v az >/dev/null 2>&1; then
  az account show --query "{name:name, state:state}" -o table 2>&1
else
  echo "Azure CLI not installed. Do the Azure check manually in the portal."
fi
} 2>&1 | tee "$LOG"

# Add problem entries to the work log (only once)
if ! grep -q "docker: command not found" docs/WORKLOG.md; then
cat >> docs/WORKLOG.md << 'LOGEOF'

### Problems hit and how I fixed them (added by verify script)
- `docker: command not found` on first check. Cause: Docker Desktop not installed. Fix: installed Docker Desktop, restarted, verified in a new terminal. Docker 29.10.1 and Compose v5.8.1 now work.
- `git push` rejected (fetch first). Cause: GitHub's auto-created README commit was not in my local repo. Fix: `git pull origin main --no-rebase`, saved the merge message in Vim (`Esc`, `:wq`), then pushed successfully.
LOGEOF
echo "Work log updated."
else
  echo "Work log already has these entries, skipping."
fi

git add .
git commit -m "docs: step 1 verification log and work log update"
git push origin main
