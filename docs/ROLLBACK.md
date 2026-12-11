# Rollback procedure (tested)

## When to use it
A deploy broke something and we need the last known-good version fast.

## Steps
1. Find the last known-good tag: `ssh azureuser@VM "cat /opt/formflow/deploy-history.log"`
2. Run: `/opt/formflow/rollback.sh <good-tag> manual-rollback`
3. The script sets IMAGE_TAG in .env, pulls that image, restarts the containers, and waits until /api/version returns that tag.
4. Verify: `curl http://20.169.169.7/api/version`
5. The script appends the rollback to deploy-history.log.

## Test performed
- Before: live version 6032d84 (S25)
- Rolled back to 9752cee (S26, S27, S28). Time taken: 19 seconds.
- Data check: earlier submissions still present because the db_data volume is untouched.
- Rolled forward to 6032d84.

## Choosing the version interactively (demo helper)
`scripts/demo.sh` wraps the same VM script so the version can be picked from a menu.

```bash
./scripts/demo.sh rollback          # menu of earlier versions; Enter = newest earlier one
./scripts/demo.sh rollback 6032d84  # skip the menu
./scripts/demo.sh forward           # menu of other versions; Enter = version live before the rollback
./scripts/demo.sh forward bee52f2   # skip the menu
```

Both commands run `/opt/formflow/rollback.sh <tag> manual-rollback` or `manual-roll-forward` on the VM, verify `/api/version`, and append to `deploy-history.log`. Tags are validated before anything runs. Evidence: S31 to S36.

## Roll-forward
Same procedure as rollback with a newer tag: `/opt/formflow/rollback.sh <newer-tag> manual-roll-forward`. No rebuild is needed because every tag stays on Docker Hub.

### Building a new version instead
If the older versions are faulty, choose `n` in the `demo.sh forward` menu. It commits a change under `frontend/`, the pipeline builds and deploys a new commit-tagged image, and the script waits until `/api/version` shows the new tag (about 2-4 minutes).

## Limitation
Rollback restores code, not data. Database schema changes must stay backward-compatible.
