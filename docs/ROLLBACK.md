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
- Rolled back to 9752cee (S26, S27, S28). Time taken: see the real time in S26.
- Data check: earlier submissions still present because the db_data volume is untouched.
- Rolled forward to 6032d84.

## Limitation
Rollback restores code, not data. Database schema changes must stay backward-compatible.
