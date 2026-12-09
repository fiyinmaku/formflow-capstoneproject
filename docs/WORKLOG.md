# FormFlow Capstone: Work Log

**Student:** MAKU MOFIYINFOLUWA
**Date started:** 07 December 2026

## Log format
Each entry: time, what I did, command(s) run, result, screenshot ID.

---

## Step 1: Setup
- 12:15 Created GitHub, Docker Hub, and Azure accounts. (S01: GitHub dashboard; Docker Hub and Azure are evidenced in S12 and S13)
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
- I logged this step before creating the files, so ls showed empty folders. Fix: created the files and verified with ls.

---

## Step 4: Dockerfiles
- 13:38 Wrote backend/Dockerfile (node:20-alpine, non-root user, GIT_SHA build arg).
- 13:38 Wrote frontend/Dockerfile and nginx.conf (Nginx proxies /api/ to backend:3000).
- 13:38 Built both images locally tagged with SHA cd68d47. Verified GIT_SHA inside the backend image. (S08)

### Problems hit and how I fixed them
- None in this step.
- (Step 3) Logged the step before creating the files, so `ls` showed empty folders. Fix: created all files with `cat >` blocks, verified with `ls`, then pushed.

---

## Step 5: docker-compose.yml tested locally
- 13:45 Created .env locally (git-ignored) and docker-compose.yml.
- 13:45 Ran docker compose up -d. All three services running. (S09)
- 13:45 Tested /api/version, /api/health, POST and GET /api/submissions. Browser form works and footer shows the version. (S10)
- 13:45 Confirmed only port 80 is published and backend is not reachable from the host.

### Problems hit and how I fixed them
- Step 5 failed first time on a wrong IMAGE_TAG (pull access denied for 88b77a5). See docs/INCIDENT_REPORT.docx.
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
- (Step 7) `az vm list-skus` showed Standard_B2s_v2 as NotAvailableForSubscription in uksouth (Free Trial restriction), and a multi-region scan was too slow. Fix: switched to eastus and checked all B-series sizes with a single query.
- (Step 7) `provision-vm.sh` failed with `AuthorizationFailed` creating the resource group. The CLI account had no permission on the subscription. Investigating subscription, tenant and role assignment.
- (Step 7) Quota check showed Standard Bsv2 Family vCPU limit = 0, so Standard_B2s_v2 cannot be created even though it is not restricted. Fix: pick a VM family with non-zero quota.
- (Step 7) `az vm create` failed with `SkuNotAvailable` for Standard_B2s_v2 in eastus (Capacity Restrictions). The Azure CLI also printed a long traceback ("content already consumed"), which is a CLI bug that hides the real error. Cause: the Bsv2 family vCPU quota on my Free Trial was 0. Fix: list families with non-zero quota and choose a size from one of them.
- (Step 7) `provision-vm.sh` failed with `AuthorizationFailed` creating the resource group. Cause: the CLI session was stale or pointed at the wrong subscription. Fix: ran `az login` again and switched to the correct subscription; the resource group then created successfully.
- (Step 7) `az vm list-usage` returned empty output in the CLI (CLI/quota-service glitch), so I stopped relying on it and tested VM sizes directly with `az vm create`.

---

## Step 7: Provision the Linux VM (completed)
- 12:41 Created a dedicated deploy SSH key (ed25519), stored outside the repo (~/.ssh/formflow_deploy).
- 12:41 Ran scripts/provision-vm.sh. Final VM: Ubuntu 22.04, Standard_D2s_v4, eastus, resource group rg-formflow. Public IP 20.169.169.7. (S13)
- 12:41 Opened port 80 in the network security group. Inbound allowed: 22 and 80 only. (S14)
- 12:41 Logged in over SSH with the deploy key. (S15)

### Problems hit and how I fixed them
- Standard_B2s_v2 and many other sizes returned SkuNotAvailable (Free Trial capacity restrictions). Fix: looped through sizes using the provisioning script until Standard_D2s_v4 succeeded. Evidence in docs/logs/step7-provision.txt.
- The Azure CLI printed a misleading traceback ("content already consumed") that hid the real SkuNotAvailable error.
- (Step 8) Pasted `exit`, `ssh` and Docker checks in one batch, so the checks did not run on the VM. Fix: logged in again and ran the commands one block at a time.
- (Step 8) Ran a `cat >> docs/WORKLOG.md` log command on the VM by mistake ("No such file or directory"). Cause: the repo only exists on my laptop. Fix: run log commands from the laptop prompt.

---

## Step 8: Manual deploy on the VM
- 13:05 Installed Docker on the VM and verified it. (S16)
- 13:05 Created /opt/formflow with docker-compose.yml, database/init.sql and a chmod 600 .env (IMAGE_TAG=9752cee). Password typed on the VM, never committed.
- 13:05 Pulled the 9752cee images and ran docker compose up -d. (S17)
- 13:05 Verified http://20.169.169.7 on port 80, footer shows 9752cee, ports 3000 and 5432 unreachable from outside. (S18, S19)
- 13:05 Started /opt/formflow/deploy-history.log.

### Problems hit and how I fixed them
- SSH timed out once on port 22, then connected on retry. Cause: transient network issue. VM and NSG rules were fine.
- Pasted exit, ssh and Docker checks in one batch, so they did not run on the VM. Fix: ran them one block at a time.
- Ran repo commands on the VM and in PowerShell by mistake ("No such file or directory", "&& not valid"). Cause: wrong terminal. Fix: check the prompt first; use Git Bash for repo work.
- (Step 9) Pipeline failed at docker/login-action with "Username required". Cause: the secret was named DOCKERHUB_FIYINMAKU instead of DOCKERHUB_USERNAME, so the workflow got an empty value. Fix: deleted it, created DOCKERHUB_USERNAME=fiyinmaku, and re-ran the jobs. Lesson: the secret name must match the workflow exactly; the username goes in the value, not the name.

---

## Step 9: GitHub Actions CI/CD pipeline
- 13:48 Made the VM public IP static and wrote /opt/formflow/rollback.sh on the VM.
- 13:48 Created a dedicated Docker Hub token and added 5 GitHub secrets. (S20)
- 13:48 Wrote .github/workflows/deploy.yml: build, push (SHA tag), SSH deploy, verify over port 80.
- 13:48 Run #2 (commit 6032d84) passed in 1m 13s. Live version confirmed over port 80. (S21 to S24)

### Problems hit and how I fixed them
- Run #1 failed with "Invalid workflow file, error on line 73". Cause: the terminal command cat > deploy.yml << 'EOF' and a stray EOF were pasted into the YAML, and the file was incomplete. Fix: overwrote it by running the cat block in Git Bash. Lesson: run cat blocks in the terminal, never paste them into an editor.
- Pipeline failed at docker/login-action with "Username required". Cause: the secret was named DOCKERHUB_FIYINMAKU instead of DOCKERHUB_USERNAME, and an earlier one was named FIYINMAKU. The username goes in the value, not the name. Fix: created DOCKERHUB_USERNAME=fiyinmaku and re-ran.

## Demo Q&A (Step 9)
- Why the pipeline computes the tag from the commit: people make typos and forget to bump versions, but the commit ID is automatic and unique. Every image maps to exactly one commit, so I know what code is running and can roll back to any earlier one.
- Why the deploy key is in GitHub Secrets: anyone who can see the repo can see its whole history, so a committed key is effectively public. Secrets keeps it hidden and gives it only to the pipeline when it runs.

---

## Step 10: Rollback test
- 13:59 Rolled back 6032d84 to 9752cee with rollback.sh. Verified over port 80. (S25 to S28)
- 13:59 Confirmed submissions persisted. Rolled forward to 6032d84.

### Problems hit and how I fixed them
- None in this step.
- Rollback took 19 seconds end to end (real 0m19.187s). No problems hit in this step.

## Demo Q&A (Step 10)
- Why rollback took seconds with no rebuild: every version was already built and stored in Docker Hub under its SHA tag, so rollback only changed IMAGE_TAG and restarted the containers.
- Why submissions survived: they live in the db_data volume, separate from the app containers. Rollback only recreated the backend and frontend; the db container stayed Running.
- Rollback took 19 seconds end to end (real 0m19.187s). No problems hit in this step.

## Demo Q&A (Step 10)
- Why rollback took seconds with no rebuild: every version was already built and stored in Docker Hub under its SHA tag, so rollback only changed IMAGE_TAG and restarted the containers.
- Why submissions survived: they live in the db_data volume, separate from the app containers. Rollback only recreated the backend and frontend; the db container stayed Running.

---

## Step 11: Incident report
- 22:15 Chose the Step 5 wrong IMAGE_TAG failure (pull access denied for 88b77a5). Reproduced it to capture S29 and confirmed the fix in S30.
- 22:15 Wrote docs/INCIDENT_REPORT.docx with symptom, investigation trail, root cause, fix and design reflection.

### Problems hit and how I fixed them
- Original failure screenshot was not saved. Fix: reproduced the failure locally and said so in the report.

---

## Step 12: Final documentation
- 22:24 Verified a clean clone (compose file valid; .env absent as designed).
- 22:24 Wrote README.md, docs/ARCHITECTURE.md, docs/SCREENSHOTS.md and the worksheet deviations.

### Problems hit and how I fixed them
- README diagram was lost because nested code fences broke the heredoc. Fix: restored it with printf and sed.
- Screenshot filenames with "#" broke image links. Fix: renamed them and regenerated the index.

---

## Demo script
- 08:41 Added scripts/demo.sh (status, ports, pipeline, rollback, forward, history). Tested from a fresh clone.
