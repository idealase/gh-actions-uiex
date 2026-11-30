# Azure DevOps → GitHub Actions concept map

## Structure

| Azure DevOps | GitHub Actions | Where to see it here |
|---|---|---|
| Pipeline (YAML) / Release definition | Workflow (`.github/workflows/*.yml`) | all workflows |
| Run / Release | Workflow run | Actions tab |
| Release name format | `run-name:` | `release-pipeline.yml` |
| Stage | *No native stage.* A job that calls a reusable workflow gives you the same "box that expands into jobs" | `release-pipeline.yml` → `_deploy-stage.yml` |
| Job | Job | everywhere |
| Task | Step (`run:` or `uses:`) | everywhere |
| Task group | Composite action | `.github/actions/fake-deploy` |
| Stage / job templates | Reusable workflows (`on: workflow_call`) | `_build.yml`, `_deploy-stage.yml` |
| Marketplace tasks | Marketplace actions (`uses: owner/action@vN`) | `actions/checkout`, `actions/upload-artifact` |
| `dependsOn` | `needs` | release pipeline fan-out/fan-in |
| `condition:` | `if:` with `success()`, `failure()`, `always()`, `cancelled()` | `conditions-and-failures.yml` |
| `continueOnError` | `continue-on-error` | `conditions-and-failures.yml` |
| `timeoutInMinutes` | `timeout-minutes` | stage template, conditions |
| Multi-config / matrix | `strategy.matrix` (+ `include`, `fail-fast`, `max-parallel`, `fromJSON`) | test matrix, smoke tests |
| Output variables (`isOutput=true`) | Step outputs → job `outputs` → `needs.<job>.outputs` | `version` flowing from build to every stage |
| Logging commands (`##vso[...]`) | Workflow commands (`::warning::`, `::error::`, `::group::`, `::add-mask::`) | lint, deploy action |
| `system.debug` | Re-run with *Enable debug logging* | runtime parameters |

## Triggers

| Azure DevOps | GitHub Actions | Here |
|---|---|---|
| CI trigger | `on: push` | release pipeline |
| PR trigger / build validation policy | `on: pull_request` + ruleset required checks | `ci.yml` |
| Scheduled trigger | `on: schedule` (cron, optional `timezone`) | `nightly.yml` |
| Pipeline completion / resource trigger | `on: workflow_run` | `after-release.yml` |
| Manual run with parameters | `on: workflow_dispatch` + `inputs` | `runtime-parameters.yml` |
| Path filters | `paths` / `paths-ignore` | release pipeline ignores `*.md`, `docs/**` |

## Deployments, approvals and checks

| Azure DevOps | GitHub Actions | Notes |
|---|---|---|
| Environment | Environment | Created in Settings → Environments, or on first use |
| Pre-deployment approval | Required reviewers on the environment | Up to 6 people or teams. **Any one** approval is enough. There's no "all must approve" option and no approval order. |
| Approver can't approve own run | *Prevent self-review* | |
| Delay before deployment | Wait timer (minutes) | |
| Branch control check | Deployment branches and tags | |
| Exclusive lock | `concurrency:` group | Workflow-level and job-level both used here |
| Gates (Azure Monitor, REST API, work-item query…) | Custom deployment protection rules (GitHub Apps), or a polling job before the deploy job | This repo simulates gates as a job that polls |
| Post-deployment approval | *Not native.* Pattern: a later job that references a second environment (e.g. `prod-signoff`) with reviewers | |
| Manual intervention task | *Not native.* Use an environment approval between jobs | |
| Approval timeout | Fixed: a job waiting for review fails after 30 days | |
| Deployment history / "what's in prod" | Repo → Deployments, per environment | |
| Redeploy a stage | Re-run a single job, or a dispatch workflow that pulls an old artifact | `redeploy.yml` |

## Variables, secrets, connections

| Azure DevOps | GitHub Actions |
|---|---|
| Pipeline variables | `env:` (workflow, job or step level) |
| Variable groups (Library) | Repository, organisation or **environment** variables (`vars.X`) |
| Secret variables | Repository, organisation or environment secrets (`secrets.X`). Environment secrets only unlock after approval. |
| Service connection (Azure RM) | OIDC federated credential + `azure/login`, or secrets |
| Secure files | Base64 secrets or a vault. There's no direct equivalent. |

## Artifacts and results

| Azure DevOps | GitHub Actions |
|---|---|
| Publish / download pipeline artifact | `actions/upload-artifact` / `actions/download-artifact` (same run, or `run-id` for another run) |
| Release artifacts | GitHub Releases (`gh release create`) |
| Tests tab | No built-in test UI. Use job summaries (as here) or a test-reporter action. |
| Release summary / extensions tab | `$GITHUB_STEP_SUMMARY` markdown (tables, mermaid) |

## Agents

| Azure DevOps | GitHub Actions |
|---|---|
| Microsoft-hosted agents | GitHub-hosted runners (`ubuntu-latest`, `windows-latest`, `macos-latest`) |
| Self-hosted agent pools | Self-hosted runners and runner groups, selected by label |
| Deployment groups | No equivalent. The usual pattern is self-hosted runners on the targets. |

## Work items (for completeness)

GitHub links PRs to issues with `Fixes #12` in the PR description. If you keep Azure Boards, the Azure Boards app for GitHub links commits and PRs with `AB#1234`.
