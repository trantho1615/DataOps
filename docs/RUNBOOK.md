# Deployment & Rollback Runbook

## 1. Deployment prerequisites
- The PR has been reviewed and CI (PR validation, Lint, dbt) is green.
- develop → development environment (automatic). main → production (requires approval in Environments).

## 2. Procedure
1. Merge the PR into develop → the Deploy workflow runs with target `dev`.
2. Check the run Summary: dbt tests passed, health check OK, tag `development-last-good` updated.
3. Open a PR develop → main (title `chore: release vX.Y.Z`) and merge it.
4. Approve the production deployment. Check the Summary as in step 2 (target `prod`).

## 3. Reading the result
| Signal | Meaning |
|---|---|
| A pre-deploy step is red | Configuration or SQL compile error; data has not been touched |
| `Deploy - dbt run` is red | SQL error at run time; automatic rollback |
| `Deploy - dbt test` is red | Data violates a test; automatic rollback |
| Health check is red | Gold is empty or incomplete; automatic rollback |
| "Rolled back to ..." in the Summary | The environment is back on the last good version; the job stays failed so the incident is handled |

## 4. Rollback
- **Automatic:** when `Deploy - dbt run`, `Deploy - dbt test` or the health check fails, the step "Roll back to last good deployment" checks out the tag `<env>-last-good`, re-runs `dbt build` and the health check. The tag only moves after a green deployment, so it always points to the latest good version.
- **Manual:**

| Situation | Action |
|---|---|
| Broken code has been merged | `git revert <sha>` → PR → merge → Deploy runs again with the reverted code |
| Need to return to the good version immediately | Actions → Deploy → Run workflow, branch `main` (production only accepts `main`), `environment = production`, `ref = production-last-good` |
| Return to a specific version | Same as above with `ref = <commit SHA>` |

From the command line: `gh workflow run deploy.yml --ref main -f environment=production -f ref=production-last-good`.

- **Drill performed:** a commit that inflated Gold revenue by 1% was deployed to development; `assert_gold_revenue_matches_silver` failed, the rollback step succeeded, and the `development-last-good` tag did not move.

## 5. After an incident
Download the `deploy-<env>-<run>` artifact (`run_results.json`, `dbt.log`), record the root cause in an issue, and add a test so the failure cannot happen again.

## 6. Owners
| Role | Person |
|---|---|
| Production approval | @trantho1615 (self-review is allowed because this is an individual project) |
| Pipeline on-call | @trantho1615 |
