#!/usr/bin/env bash
# ─────────────────────────────────────────────────────────────────────────────
# One-shot setup: creates the GitHub repo, configures environments with
# approvals (≈ ADO "Approvals and checks"), variables (≈ variable groups) and a
# demo secret, THEN pushes the code so the first Release Pipeline run already
# hits the approval gates.
#
# Needs: git, GitHub CLI (gh) logged in  →  gh auth login
# Works in macOS/Linux terminals, WSL, or Git Bash on Windows.
#
# Usage:  ./setup.sh [repo-name]          (default: gha-showcase)
# ─────────────────────────────────────────────────────────────────────────────
set -euo pipefail

REPO_NAME="${1:-gha-showcase}"
cd "$(dirname "$0")"

command -v gh  >/dev/null || { echo "Install the GitHub CLI first: https://cli.github.com"; exit 1; }
command -v git >/dev/null || { echo "git is required"; exit 1; }
gh auth status >/dev/null 2>&1 || { echo "Run 'gh auth login' first"; exit 1; }

OWNER=$(gh api user -q .login)
USER_ID=$(gh api user -q .id)
REPO="$OWNER/$REPO_NAME"
echo "▶ Setting up $REPO (reviewer for UAT/Prod: @$OWNER)"

# 1. Create an EMPTY public repo first.
#    Public matters: on Free/Pro/Team plans, required reviewers and wait timers
#    only work on public repos (private needs GitHub Enterprise).
if gh repo view "$REPO" >/dev/null 2>&1; then
  echo "  repo already exists, reusing it"
  if [ "$(gh repo view "$REPO" --json visibility -q .visibility)" != "PUBLIC" ]; then
    gh repo edit "$REPO" --visibility public --accept-visibility-change-consequences
    echo "  ✓ made public (needed for approvals / wait timers on non-Enterprise plans)"
  fi
else
  gh repo create "$REPO" --public \
    --description "Showcase of GitHub Actions UI features, mapped to Azure DevOps pipeline concepts"
  echo "  ✓ created https://github.com/$REPO"
fi

# 2. Environments  (Settings → Environments)
put_env() {  # name, json-body
  gh api -X PUT "repos/$REPO/environments/$1" --input - <<<"$2" >/dev/null
  echo "  ✓ environment $1"
}
main_only() {  # restrict an environment to deployments from main
  gh api -X POST "repos/$REPO/environments/$1/deployment-branch-policies" \
    -f name=main -f type=branch >/dev/null 2>&1 || true
}

put_env dev '{}'
put_env qa  '{}'
put_env uat "{
  \"reviewers\": [{\"type\": \"User\", \"id\": $USER_ID}],
  \"prevent_self_review\": false,
  \"deployment_branch_policy\": {\"protected_branches\": false, \"custom_branch_policies\": true}
}"
main_only uat
put_env prod "{
  \"wait_timer\": 1,
  \"reviewers\": [{\"type\": \"User\", \"id\": $USER_ID}],
  \"prevent_self_review\": false,
  \"deployment_branch_policy\": {\"protected_branches\": false, \"custom_branch_policies\": true}
}"
main_only prod

# 3. Variables & secrets
gh variable set PRODUCT_NAME --body "Contoso Widgets" -R "$REPO"
set_env_vars() {  # env, region, instances
  gh variable set DEPLOY_REGION  --env "$1" --body "$2" -R "$REPO"
  gh variable set INSTANCE_COUNT --env "$1" --body "$3" -R "$REPO"
}
set_env_vars dev  australiaeast      1
set_env_vars qa   australiaeast      1
set_env_vars uat  australiasoutheast 2
set_env_vars prod australiaeast      3
for env in uat prod; do
  gh secret set DEMO_API_KEY --env "$env" --body "demo-$env-$(date +%s)-not-a-real-key" -R "$REPO"
done
echo "  ✓ variables and secrets"

# 4. Push the code (a new push to main triggers the Release Pipeline)
if [ ! -d .git ]; then git init -q -b main; fi
git add -A
git diff --cached --quiet || git commit -q -m "Initial commit: GitHub Actions showcase for Azure DevOps users"
git branch -M main
git remote get-url origin >/dev/null 2>&1 || git remote add origin "https://github.com/$REPO.git"
gh auth setup-git >/dev/null 2>&1 || true
before=$(git ls-remote origin refs/heads/main | cut -f1)
git push -u origin main
after=$(git ls-remote origin refs/heads/main | cut -f1)

# If the code was already on GitHub (nothing new pushed), start the first run by hand.
if [ "$before" = "$after" ]; then
  gh workflow run release-pipeline.yml -R "$REPO" -f release_note="First run after setup"
  echo "  ✓ started the Release Pipeline"
fi

cat <<EOF

✅ Done. The Release Pipeline is running now and will pause for your approval at UAT.

   Runs:          https://github.com/$REPO/actions
   Environments:  https://github.com/$REPO/settings/environments
   Deployments:   https://github.com/$REPO/deployments

Follow docs/TOUR.md for what to click.
EOF
