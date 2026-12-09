# github-config

Shared GitHub setup for my repos. Most use a `staging` → `main` release flow; a few have only `main` (see [Repos with only `main`](#repos-with-only-main)).

- **Terraform** manages each repo's settings: the default branch, branch protection and the Copilot review rules.
- **A reusable workflow** keeps `staging` in sync with `main` after every release, in repos that have `staging`.

## How it works

Every onboarded repo has two long-lived branches:

| Branch | Role |
|---|---|
| `staging` | Default branch. Feature PRs merge here. Deploys to the staging environment. |
| `main` | Production. Deploys to the production environment (Netlify, Heroku, …). |

```mermaid
flowchart LR
    F["feature branch"] -- "PR, CI must pass" --> S["staging<br/>(default branch)"]
    S -- "release PR<br/>merge commit only" --> M["main<br/>(production)"]
    S --> SD["deploy to staging"]
    M --> D["deploy to production"]
    M -- "automatic backmerge" --> S
```

1. Branch off `staging`, open a PR into `staging`, and merge it once CI passes. The PR must also be up to date with `staging`: if another PR merged first, use **Update branch** (or merge `staging` in) and wait for CI to pass again. That way, CI always tests a PR together with everything already on `staging` before it deploys.
2. To release, open a PR from `staging` into `main` and merge it **with a merge commit**. Squash and rebase are blocked on `main`: they create commits `staging` doesn't have, and the two branches would drift apart.
3. Every push to `main` runs the backmerge, which brings `staging` up to date. Nobody does this by hand.

## The backmerge

```mermaid
flowchart TD
    A["push to main"] --> B{"Does staging already<br/>contain main?"}
    B -- yes --> N["Nothing to do"]
    B -- no --> C{"Is staging behind main<br/>with nothing new of its own?"}
    C -- "yes (normal release)" --> FF["Fast-forward staging to main<br/>(no new commit)"]
    C -- "no (e.g. a hotfix went into main)" --> MG{"Do main and staging<br/>merge cleanly?"}
    MG -- yes --> MC["Push a merge commit to staging"]
    MG -- no --> I["Push nothing.<br/>Open an issue in the repo."]
    FF --> CI["CI runs on staging"]
    MC --> CI
```

After a normal release, `staging` and `main` point to the same commit.

The backmerge runs as the **`canikwe-gitflow` GitHub App**, for two reasons:
- **It can push to `staging` without a PR.** It's the only bypass actor on that branch's ruleset.
- **Its pushes trigger CI.** Pushes made with the default `GITHUB_TOKEN` don't trigger other workflows.

## Components

| Component | Where | What it does |
|---|---|---|
| Terraform code | `terraform/` in this repo | Manages each repo's settings. |
| Terraform state | `terraform/terraform.tfstate`, local only, gitignored | Terraform's record of what it manages. **Back it up.** If it's lost, every resource has to be re-imported. |
| Terraform token | Your shell's `GITHUB_TOKEN` only, never in a file | A fine-grained token with Administration and Contents set to read and write, limited to onboarded repos. |
| Reusable workflow | `.github/workflows/backmerge.yml` in this repo, tagged `v1` | The backmerge logic, shared by every repo. |
| Caller workflow | `.github/workflows/backmerge.yml` in each repo | About 10 lines. Runs on push to `main` and calls the reusable workflow. |
| GitHub App | `canikwe-gitflow` | Pushes the backmerge. Permission: Contents read and write, nothing else. Installed on selected repos only. |
| App key | Secret `GITFLOW_APP_PRIVATE_KEY` in each repo | Lets the workflow act as the App. Set by hand with `gh secret set`, never by Terraform, so it never enters state. |
| Rulesets | Each repo, managed by Terraform | **Protect staging:** PR and CI required; the App may bypass.<br/>**Protect main:** PR and CI required, merge commits only, no bypass. In repos with only `main`: PR required, any merge method, no CI, no bypass.<br/>**Copilot code review:** automatic on PRs into the default branch: `staging`, or `main` in repos with only `main`. |
| Shared PR template and CONTRIBUTING | The `canikwe/.github` repo | GitHub applies them to every repo that doesn't have its own. |

```
github-config/
├── .github/workflows/backmerge.yml   reusable workflow
└── terraform/
    ├── modules/gitflow-repo/         everything one staging → main repo needs
    ├── modules/main-only-repo/       everything one main-only repo needs
    └── repos.tf                      the list of onboarded repos
```

Terraform manages **settings only**. Adding a file to a repo takes a commit, and the rulesets block direct commits to `staging` and `main`. So files reach each repo through the onboarding PR below.

## Onboarding a repo

You do this once per repo.

1. **Give the Terraform token and the App access to the repo.**
   - Add the repo to the Terraform token's repository list: GitHub → Settings → Developer settings → Fine-grained tokens → the token → Edit. Without this, step 2 can't change the repo.
   - Install `canikwe-gitflow` on the repo: GitHub → Settings → Applications → Installed GitHub Apps → canikwe-gitflow → Configure, then add the repo under "Only select repositories".
2. **Add the repo to Terraform.** Add an entry in `terraform/repos.tf` with the repo name and the names of its required CI checks. Then, from `terraform/`:
   ```bash
   terraform plan    # read it: it should only add things for this repo
   terraform apply
   ```
3. **Set the App key.** Copy the key from your password manager, then:
   ```bash
   pbpaste | gh secret set GITFLOW_APP_PRIVATE_KEY --repo canikwe/<repo>
   ```
   Copy the whole key, including the `-----BEGIN` and `-----END` lines, and run this straight after: if the clipboard holds anything else, the secret is set anyway and the first backmerge fails. The key goes straight from the clipboard to GitHub and is never saved to a file. Clear the clipboard afterwards.
4. **Open the onboarding PR into `staging`.** It should contain:
   - `.github/workflows/backmerge.yml`:
     ```yaml
     name: Backmerge main into staging
     on:
       push:
         branches: [main]
       workflow_dispatch:
     jobs:
       backmerge:
         permissions:
           contents: read
           issues: write
         uses: canikwe/github-config/.github/workflows/backmerge.yml@v1
         secrets:
           app-private-key: ${{ secrets.GITFLOW_APP_PRIVATE_KEY }}
     ```
   - In the repo's CI workflow, if they aren't there already, `staging` in the push trigger and a read-only token (CodeQL flags workflows without one):
     ```yaml
     on:
       push:
         branches: [main, staging]
       pull_request:

     permissions:
       contents: read
     ```
5. **Merge it, then ship a release** (`staging` → `main`). The backmerge starts with this release. A workflow triggered by a push to `main` runs from the copy of the file on `main`, so the caller has to reach `main` first.

## Repos with only `main`

Some repos, like `claude-skills`, have no `staging`, no deploy and no CI. Terraform still protects their `main`: every change goes through a PR, and Copilot reviews it. They don't use the backmerge, the App or its key.

To onboard one:

1. Add the repo to the Terraform token's repository list (see step 1 above).
2. Add its name to `main_only_repos` in `terraform/repos.tf`, then run `terraform plan` and `terraform apply` from `terraform/`.

## Changing the backmerge

Every repo calls `backmerge.yml@v1`, so a change here reaches all of them without touching any repo.

- **Compatible change:** merge it, then move the `v1` tag to the new commit:
  ```bash
  git tag -fa v1 -m "Backmerge workflow v1" && git push -f origin v1
  ```
  Each repo uses it on its next release.
- **Breaking change** (for example, a new required input): tag `v2`, then update each repo's caller in a one-line PR.

## When a backmerge fails

The run opens an issue in that repo titled **"Backmerge of main into staging failed"**, with a link to the run. Common causes:

| Cause | Fix |
|---|---|
| Merge conflict | Resolve it by hand (see below). |
| App not installed, or key missing, wrong or expired (for example `Invalid keyData` in the "Create a GitHub App token" step) | Redo steps 1 and 3 of onboarding, then re-run the workflow from the Actions tab. |
| `staging` kept moving during the run (3 push attempts failed) | Re-run the workflow from the Actions tab. |
| A hotfix into `main` changed a file in `.github/workflows/` | The App can't push workflow changes; it only has Contents permission, on purpose. Resolve it by hand, the same way as a conflict (see below). |

To resolve a conflict, use the number of the issue the failed run opened (here, 57):

```bash
git fetch origin
git switch -c issue-57-backmerge-conflict origin/staging
git merge origin/main        # fix the conflicts, then commit
git push -u origin issue-57-backmerge-conflict
gh pr create --base staging --title "Backmerge main into staging" --body "Closes #57"
```

Merge that PR **with a merge commit, not a squash**. A squash drops `main`'s history from `staging`, and the next backmerge would hit the same conflict.

## Running Terraform

```bash
cd terraform
printf 'Paste token, then press Enter: ' && read -rs GITHUB_TOKEN && export GITHUB_TOKEN && echo   # not echoed or saved
terraform init      # first time, or after changing providers
terraform plan      # always read this before applying
terraform apply
```

State is in `terraform/terraform.tfstate`. It's gitignored, so copy it somewhere safe after each `apply`.

## Contributing

These repos share the workflow above. The full guide is the shared [CONTRIBUTING.md](https://github.com/canikwe/.github/blob/main/CONTRIBUTING.md) in `canikwe/.github`. In short:
- Branch off `staging`, naming the branch after its ticket, like `issue-42-backmerge-flow`.
- Open your PR into `staging`.
- Never push to `staging` or `main` directly.

Work on this setup is tracked in the [Gitflow setup project](https://github.com/users/canikwe/projects/3).
