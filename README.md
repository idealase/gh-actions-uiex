# GitHub Actions showcase for Azure DevOps people

A demo repo to explore the **GitHub Actions UI** if you know **Azure DevOps pipelines**. Nothing is really deployed. Every "deployment" is simulated, so it runs free on a public repo with no cloud accounts.

The centrepiece is a multi-stage **Release Pipeline**. It has stages that expand into jobs, and jobs that expand into steps. It also has parallel stages, pre-deployment gates, approvals, a wait timer, environment-scoped variables and secrets, deployment history and a GitHub Release at the end.

```
                          ┌──▶ Stage 3a · QA  ──┐
  Build ──▶ Dev ──────────┤                     ├──▶ Production ──▶ Release summary
                          └──▶ Stage 3b · UAT ──┘
                                (approval)            (approval + 1-min wait timer)

  each stage = [ Pre-deployment gates ] → [ Deploy (environment) ] → [ Smoke tests × N ]
```

## Quick start

```bash
gh auth login          # once, if you haven't already
./setup.sh             # or: ./setup.sh my-repo-name
```

The script creates a **public** repo on your account. It sets up the `dev`, `qa`, `uat` and `prod` environments, with you as the required reviewer on UAT and Prod. Then it pushes the code. The push starts the first Release Pipeline run. That run goes through Dev and QA by itself and then **waits for your approval** at UAT and Prod.

> **Why public?** On GitHub Free, Pro and Team plans, required reviewers and wait timers only work on public repos. Private repos need GitHub Enterprise for them.

Then follow **[docs/TOUR.md](docs/TOUR.md)**. It walks you through where to click and what each screen corresponds to in Azure DevOps.

## What's in here

| File | Shows | Azure DevOps equivalent |
|---|---|---|
| `.github/workflows/release-pipeline.yml` | Multi-stage release, fan-out/fan-in, approvals, run-name, concurrency, GitHub Release | Multi-stage YAML pipeline / classic Release |
| `.github/workflows/_deploy-stage.yml` | Reusable "stage" with gates → deploy → matrix smoke tests | Stage template |
| `.github/workflows/_build.yml` | Reusable build: version stamping, lint annotations, test matrix, artifacts | Build pipeline / job template |
| `.github/actions/fake-deploy/` | Composite action: several steps called as one | Task group |
| `.github/workflows/ci.yml` | PR validation, cancel-superseded runs | Branch policy build validation |
| `.github/workflows/runtime-parameters.yml` | Every `workflow_dispatch` input type, masking, debug logs | Runtime parameters / queue-time variables |
| `.github/workflows/conditions-and-failures.yml` | `failure()`, `always()`, `cancelled()`, continue-on-error, timeouts, re-run failed jobs | `condition:`, `continueOnError`, `timeoutInMinutes` |
| `.github/workflows/redeploy.yml` | Redeploy one stage from an old build | "Redeploy" on a release stage |
| `.github/workflows/after-release.yml` | One workflow triggering another | Pipeline completion trigger |
| `.github/workflows/nightly.yml` | Cron schedule with a time zone, deployments API | Scheduled trigger |
| `src/`, `tests/` | A tiny Python "app" so there's something real to build and test | — |

See **[docs/ADO-TO-GHA.md](docs/ADO-TO-GHA.md)** for the full concept map, including what GitHub *doesn't* have.
