# Guided tour

Roughly in the order you'll meet things after running `setup.sh`.

## 1. The run graph  (≈ the release pipeline view)

**Actions → Release Pipeline →** the newest run.

- The top of the page is the **graph**. Each stage (`Stage 1 · Build`, `Stage 2 · Dev`, …) is a box. Click the expand control on a box to see its jobs. In a stage you'll see *Pre-deployment gates → Deploy → Smoke · api/ui/…*.
- QA and UAT sit side by side after Dev. That's `needs: [build, dev]` on both, the same as two ADO stages with the same `dependsOn`.
- The **left sidebar** lists every job as `Stage / Job`. Click one to open its log.
- The run title comes from `run-name:`. It's the equivalent of an ADO release name format.

## 2. Job logs  (≈ task logs)

Click any job, e.g. `Stage 2 · Dev / Deploy → dev`.

- Each **step** is a collapsible row, the equivalent of an ADO task.
- Inside the composite action you'll see further collapsible groups such as *Package contents* and *Instance 1 of 1*. Those come from `::group::`.
- In the **⚙ menu** at the top right of the log, you can turn on timestamps and download the logs. Use the search box to search the logs.
- The *Show environment-scoped variables & secrets* step prints `DEMO_API_KEY` as `***`. Secrets are masked automatically.

## 3. Approvals  (≈ Approvals and checks)

The run pauses at **UAT** with a yellow banner: *"Waiting for review: uat needs approval to start deploying changes."*

1. Click **Review deployments**.
2. Tick the environment, add a comment and click **Approve and deploy** (or Reject).
3. **Prod** asks for approval too. Once you approve, it shows a **1-minute wait timer** countdown before it starts.
4. As the repo admin, you'll also see an option to **bypass** the protection rules and start the job anyway. You can switch that off per environment ("Allow administrators to bypass configured protection rules").

The approval rules live in **Settings → Environments → uat / prod**, not in the YAML. That's the same as ADO, where checks live on the environment. While you're there, look at:
- **Required reviewers** (up to 6, and *any one* of them can approve)
- **Prevent self-review**
- **Wait timer**
- **Deployment branches and tags** (restricted to `main` here)
- **Environment secrets / variables** (≈ variable groups scoped to a stage)

Note that the gates job runs *before* the approval prompt, because the approval is attached to the job that references the environment. In ADO the order is the other way round: approval first, then gates.

## 4. Run summary page  (≈ release summary / Tests tab / Artifacts)

Scroll down on the run page:
- **Annotations**: the ⚠️ *TODO left in code* warnings (with file and line), the `Deployed …` notices and the smoke-test notices.
- **Job summaries**: markdown written by each job to `$GITHUB_STEP_SUMMARY`. You'll see the version stamp, a test result table per matrix leg, a deployment table per stage and a **mermaid diagram** of the whole release, coloured by result.
- **Artifacts**: `drop`, the build output that every stage deploys, plus a test log per matrix leg.

## 5. Deployment history  (≈ Environments → deployments)

- On the **repo home page**, the right sidebar has **Deployments** and **Releases**.
- **Deployments** shows the history per environment, which commit is live where, and a link back to the run.
- **Releases** gets a `v1.0.N` entry with a zip attached after every successful prod deploy.
- In the graph, each deploy box shows a link: that's the `environment.url`.

## 6. Queue-time parameters

**Actions → Runtime parameters (queue-time form) → Run workflow.** The form has a dropdown of your environments, free text, a choice list, a number and a checkbox. Untick *dry_run* to see a conditional job appear. Pick `debug` to see a conditional step.

## 7. Conditions and failures

**Actions → Conditions & failure handling → Run workflow**, then pick what to break:
- `tests` → Deploy is skipped, Rollback runs (`failure()`), Cleanup runs (`always()`).
- `deploy` → same idea, one stage later.
- `nothing`, then hit **Cancel** while Build is running → *Notify (if cancelled)* runs.
- On a failed run, try **Re-run jobs → Re-run failed jobs**. Jobs that passed keep their results, like ADO's *Rerun failed jobs*.
- **Re-run jobs → Enable debug logging** turns on `::debug::` output. That's GitHub's version of `system.debug: true`.

## 8. Redeploy a single stage

**Actions → Redeploy a stage → Run workflow → prod.** It finds the last successful Release Pipeline run, pulls *that* run's `drop`, and runs the same stage template. The approval and the wait timer still apply.

## 9. Pull requests  (≈ build validation)

1. Create a branch, change something in `src/status_page.py` and open a PR.
2. **CI (build validation)** runs and appears in the PR's checks box.
3. On **Files changed**, lint annotations show inline on the relevant lines.
4. To make the check *required*, go to **Settings → Rules → Rulesets → New branch ruleset**, target `main`, and add *Require status checks to pass*. Add the `Build / Package drop` check.
5. Push again to the same PR. The previous run is cancelled automatically (`cancel-in-progress: true`).

Dependabot (`.github/dependabot.yml`) will also open PRs when the actions get new versions. Each one is a free example of PR checks.

## 10. Other triggers

- **After release (triggered by another pipeline)** starts automatically whenever a Release Pipeline run finishes. It shows up as a separate run and links back upstream.
- **Nightly health report** runs at 06:30 Perth time on weekdays and lists the latest deployment per environment. You can also run it by hand.

## 11. Concurrency  (≈ exclusive lock)

Push two commits to `main` in quick succession. The second Release Pipeline run sits in **Pending** until the first finishes, because of the workflow-level `concurrency:` group. Inside the stage template, the deploy job also takes a per-environment lock (`deploy-<env>`). That way a redeploy and a release can't hit the same environment at once.
