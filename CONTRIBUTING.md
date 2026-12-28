# Contributing

When contributing to this repository, please first discuss the change you wish to make via issue preferably a GitHub Issue, email, or any other method with the owners of this repository before making a change.

## Table of Contents

- [Prerequisites](#prerequisites)
  - [Setup Pre-Commit Hooks](#setup-pre-commit-hooks)
- [Development Workflow](#development-workflow)
  - [1. Create Feature Branch](#1-create-feature-branch)
  - [2. Make Changes](#2-make-changes)
  - [3. Commit with Conventional Commits](#3-commit-with-conventional-commits)
  - [4. Push and Create Pull Request](#4-push-and-create-pull-request)
  - [5. Integration Testing](#5-integration-testing)
  - [6. Promote to Production](#6-promote-to-production)
  - [Hotfix Workflow](#hotfix-workflow)
- [GitHub Workflows](#github-workflows)
  - [1. PR Validation](#1-pr-validation-githubworkflowspr-validationyml)
  - [2. Terraform Docs Automation](#2-terraform-docs-automation-githubworkflowstf-docsyml)
  - [3. Release Automation](#3-release-automation-githubworkflowsreleaseyml)
  - [4. Automated Template Updates](#4-automated-template-updates-githubworkflowsreleaseyml)
  - [5. Automated Backmerge](#5-automated-backmerge-githubworkflowsreleaseyml)
  - [Setting Up Required Secrets](#setting-up-required-secrets)
- [Branching Strategy](#branching-strategy)
  - [Branch Purposes](#branch-purposes)
  - [Branch Protection Rules](#branch-protection-rules)
  - [Branch Naming Convention](#branch-naming-convention)
- [Commit Conventions](#commit-conventions)
  - [Format](#format)
  - [Types](#types)
  - [Breaking Changes](#breaking-changes)
  - [Scopes (Optional)](#scopes-optional)
  - [Examples](#examples)
- [Pull Request Process](#pull-request-process)
  - [Creating a Pull Request](#creating-a-pull-request)
  - [PR Checklist](#pr-checklist)
- [Module Versioning](#module-versioning)
  - [Using Modules in Templates Repository](#using-modules-in-templates-repository)
- [Testing](#testing)
  - [Local Testing](#local-testing)
  - [Debug Mode](#debug-mode)
  - [Terraform Commands](#terraform-commands)
- [Versioning and Changelog](#versioning-and-changelog)
  - [Automated Process](#automated-process)
  - [Manual Override (Emergency Only)](#manual-override-emergency-only)

## Prerequisites

**Required:**
* [Terraform >= 1.9.0](https://developer.hashicorp.com/terraform/downloads?product_intent=terraform)
* [PowerShell 7+](https://github.com/PowerShell/PowerShell) (not Windows PowerShell 5.1)
* [Akamai PowerShell v2+](https://techdocs.akamai.com/powershell/docs/overview) - For testing with `deploy.ps1`
* [`pre-commit`](https://pre-commit.com/) - Pre-commit hook framework
* [`terraform-docs`](https://terraform-docs.io/) - Auto-generates module documentation
* [`tflint`](https://github.com/terraform-linters/tflint) - Terraform linting
* [`trivy`](https://github.com/aquasecurity/trivy) - Security scanning

### Setup Pre-Commit Hooks

**You must install pre-commit hooks** to ensure code quality before committing:

```bash
pre-commit install
```

This installs hooks for both `pre-commit` and `commit-msg` stages:
- **Pre-commit stage**: Formats code, generates docs, runs linting
- **Commit-msg stage**: Validates conventional commit message format

To manually run all checks:

```bash
pre-commit run --all-files   
```

**Why required?** The hooks enforce:
- Code formatting (`terraform fmt`)
- Up-to-date documentation (`terraform-docs`)
- Linting best practices (`tflint`)
- Security scanning (`trivy`)
- **Conventional commit message format** - Validates at commit time before you push
- The PR validation workflow will **fail** if any of the above checks are caught

Pre-commit hooks catch these issues locally before the PR validation workflow runs. 

## Development Workflow

### 1. Create Feature Branch

Always branch from `integration`, not `main`. See [Branch Naming Convention](#branch-naming-convention) for required format.

```bash
git checkout integration
git pull origin integration
git checkout -b feat/add-custom-rate-policies
```

### 2. Make Changes

- Follow Terraform best practices
- Update documentation (`main.tf` comments)
- Test locally using `deploy.ps1` from the [terraform-templates](https://github.com/akamai/terraform-templates) repository
- Pre-commit hooks will auto-run on `git commit` (formats code, updates `README.md`)
- Or run manually: `pre-commit run --all-files`

### 3. Commit with Conventional Commits

See [Commit Conventions](#commit-conventions) below for required format.

```bash
git add .
git commit -m "feat(aap): add support for custom rate policies"
```

### 4. Push and Create Pull Request

```bash
git push origin feat/add-custom-rate-policies
```

Open PR against **`integration`** branch (not `main`). This triggers the **PR Validation workflow**. See [Pull Request Process](#pull-request-process) below.

### 5. Integration Testing

After PR is merged to `integration`:
- **Terraform Docs workflow auto-runs** - Updates template `README.md` files automatically
- Test the integrated changes thoroughly
- Verify multiple templates work together
- Confirm template release version compatibility
- Template `README.md` files should now reflect latest changes (auto-committed by workflow)

### 6. Promote to Production

When ready for release, create PR from `integration` to `main`. Once merged, this triggers the **Release Automation workflow** which:
- Analyzes commits and determines version bump
- Updates `VERSION` file and `CHANGELOG.md`
- Creates Git tag and GitHub release
- Creates a pull request for the [terraform-templates](https://github.com/akamai/terraform-templates) repository to update the module references to the newest version/tag.

### Hotfix Workflow

Use this workflow when a **critical bug in production** needs to be fixed immediately, without waiting for changes currently in `integration` to be ready.

```
hotfix/* branch → main (release automation) → integration (automated backmerge PR)
```

**Steps:**

1. **Cut the hotfix branch from `main`** (not `integration`):
   ```bash
   git checkout main
   git pull origin main
   git checkout -b hotfix/fix-critical-issue
   ```

2. **Apply the fix and commit** using a `fix:` conventional commit:
   ```bash
   git commit -am "fix: resolve critical issue in rate policy"
   git push origin hotfix/fix-critical-issue
   ```

3. **Open a PR from `hotfix/*` → `main`**:
   - The `main-branch-protection` workflow validates the source is `hotfix/*` ✓
   - PR validation and tf-docs do **not** run (they only trigger on PRs/pushes to `integration`)
   - Once approved, merge the PR
   - This triggers the **Release Automation workflow** (patch version bump) ✓

4. **Merge the automated backmerge PR** (`main` → `integration`):
   - After the push to `main`, the release workflow opens a PR titled `chore: backmerge main (<tag>) into integration` (see [5. Automated Backmerge](#5-automated-backmerge-githubworkflowsreleaseyml)). Admin rights are **not** required; it only needs the normal `integration` approval.
   - Merge it with **Create a merge commit**. Do **not** squash or rebase, or `main` and `integration` will drift apart.
   - `pr-validation` is skipped (source branch is `main`), and `tf-docs` is skipped on merge (the commit message matches the backmerge pattern).

5. **If the backmerge PR has conflicts**, do **not** use GitHub's "Resolve conflicts" editor. It would commit the resolution onto `main`. Resolve them on a `backmerge/*` branch instead:
   ```bash
   git fetch origin
   git checkout -b backmerge/fix-critical-issue origin/integration
   git merge origin/main
   # resolve conflicts, then:
   git commit
   git push origin backmerge/fix-critical-issue
   ```
   Open a PR from `backmerge/fix-critical-issue` → `integration` (merge commit, not squash), then close the automated backmerge PR. Because the source is not `main`, `pr-validation` runs on this PR; `tf-docs` is still skipped on merge.

   > **Admins:** pushing the backmerge directly (`git checkout integration && git merge origin/main && git push origin integration`) still works; `tf-docs` skips `Merge branch 'main'` and `Merge remote-tracking branch 'origin/main'` commits. The automated PR then closes itself once `integration` contains `main`.

## GitHub Workflows

This repository uses **three automated workflows** that execute in sequence:

### 1. PR Validation (`.github/workflows/pr-validation.yml`)

**Trigger:** Pull requests to `integration` branch

**Purpose:** Validate code quality and security before merging

**Note:** This workflow is **automatically skipped** when the source branch is `main` (i.e., during a hotfix backmerge PR). The code already passed production standards via the hotfix PR to `main`.

**Runs:**
1. **Terraform Format Check** - Ensures consistent formatting
2. **Terraform Validate** - Tests all templates (AAP, AAP+ASM, Property, etc)
3. **TFLint** - Static analysis for best practices
4. **Trivy Security Scan** - Identifies vulnerabilities (uploads to GitHub Security tab)

**Note:** This workflow does NOT modify code. All checks are read-only validation.

### 2. Terraform Docs Automation (`.github/workflows/tf-docs.yml`)

**Trigger:** Pushes to `integration` branch (i.e., when PRs are merged)

**Purpose:** Auto-generate and commit updated `README.md` files for all templates

**Runs (example):**
1. **Generate terraform-docs for AAP Configuration** - Updates `new-aap-configuration/README.md`
2. **Generate terraform-docs for AAP/ASM Configuration** - Updates `new-aapasm-configuration/README.md`
3. **Generate terraform-docs for Property** - Updates `new-property/README.md`
4. **Auto-commit** - Pushes updated `README.md` files back to `integration` branch

**Note:** This workflow runs AFTER merge to `integration`, ensuring documentation stays in sync with code changes. It is **automatically skipped** when the push is a backmerge from `main`, preventing unnecessary doc regeneration. Recognized merge message formats:
- `Merge branch 'main'` (from `git merge main`)
- `Merge remote-tracking branch 'origin/main'` (from `git merge origin/main`)
- `Merge pull request #N from <owner>/main` (the automated backmerge PR)
- `Merge pull request #N from <owner>/backmerge/<name>` (a backmerge PR used to resolve conflicts)

### 3. Release Automation (`.github/workflows/release.yml`)

**Trigger:** Merges to `main` or `master` branch

**Purpose:** Create versioned releases with changelog and tags

**Runs:**
1. Analyzes conventional commits since last tag
2. Determines version bump (major/minor/patch)
3. Updates `VERSION` file
4. Generates/updates `CHANGELOG.md`
5. Commits changes with `[skip ci]` to prevent loops
6. Creates Git tag (e.g. `v1.2.3`)
7. Publishes GitHub release with extracted release notes

**Version Bump Logic:**
- Commits with `BREAKING CHANGE:` footer → **Major** (1.0.0 → 2.0.0)
- `feat:` → **Minor** (1.0.0 → 1.1.0)
- `fix:` → **Patch** (1.0.0 → 1.0.1)

### 4. Automated Template Updates (`.github/workflows/release.yml`)

**Trigger:** Successful completion of Release Automation workflow

**Purpose:** Automatically propagate module version updates to the `terraform-templates` repository

**Runs:**
1. **Checkout Templates Repository** - Clones `terraform-templates` on the `integration` branch using PAT authentication
2. **Create Update Branch** - Creates a feature branch named `chore/update-modules-<version>` (e.g., `chore/update-modules-v1.2.3`)
3. **Update Module References** - Uses `sed` to find and replace all module source references in `main.tf` files with the new version tag
4. **Commit and Push** - Commits changes with message `chore: update terraform-templates-modules to <version>` and pushes to remote
5. **Create Pull Request** - Opens a PR against the `integration` branch in `terraform-templates` with:
   - Description of changes
   - Link to the release changelog
   - List of updated module references

**What This Means:**
- Whenever a new release is tagged in `terraform-templates-modules`, an automated PR is created in `terraform-templates`
- The PR updates all module version references from the old version to the new release tag
- This ensures templates are kept in sync with module updates automatically
- The PR targets the `integration` branch for validation before promoting to production
- Reviewers can verify changes and test before merging

**Note:** This step only runs if the release workflow successfully creates a new version. If no semantic commits are found (release skipped), this step is also skipped.

### 5. Automated Backmerge (`.github/workflows/release.yml`)

**Trigger:** Every push to `main` (runs after the Create Release job, whether or not a release was created)

**Purpose:** Keep `integration` in sync with `main` (hotfixes and the `chore(release)` VERSION/CHANGELOG commit) without requiring admin rights to bypass the `integration` ruleset

**Runs:**
1. Compares `integration...main`. If `main` has no file changes missing from `integration` (for example, only the empty `Merge pull request ... from integration` commit of a normal promotion), it does nothing.
2. If a `main` → `integration` PR is already open, it does nothing. The open PR picks up the new commits automatically.
3. Otherwise opens a PR `main` → `integration` using the `TEMPLATES_TOKEN` PAT, so the PR status checks run (PRs opened with `GITHUB_TOKEN` do not trigger workflows)

See [Hotfix Workflow](#hotfix-workflow) steps 4-5 for how to merge it and how to handle conflicts.

### Setting Up Required Secrets

#### PAT_TOKEN for Accessing the `terraform-templates` Repository`

The Release Automation workflow requires a **Personal Access Token (PAT)** to create automated pull requests in the `terraform-templates` repository whenever a new module version is released.

**Creating a Fine-Grained Personal Access Token:**

1. **Navigate to GitHub Settings:**
   - Click your profile picture → **Settings**
   - Scroll down to **Developer settings** (bottom left)
   - Click **Personal access tokens** → **Fine-grained tokens**
   - Click **Generate new token**

2. **Configure Token Details:**
   - **Token name:** `MODULES_TO_TEMPLATES_AUTOMATION` (or similar descriptive name)
   - **Expiration:** Recommend 90 days or 1 year (set a calendar reminder to rotate)
   - **Description:** `Automated PR creation for module version updates in terraform-templates`
   - **Resource owner:** Select your organization or personal account
   - **Repository access:** Select **Only select repositories**
     - Choose: `terraform-templates` (the repository receiving the automated PRs)

3. **Configure Repository Permissions:**
   
   Under "Repository permissions," set these specific permissions:
   
   | Permission | Access Level | Purpose |
   |------------|--------------|---------|
   | **Contents** | **Read and write** | Required to clone repository, create branches, and push commits |
   | **Pull requests** | **Read and write** | Required to create pull requests via GitHub CLI |
   | **Metadata** | **Read-only** | Always enabled by default, allows repository discovery |

   **Important:** Do NOT grant broader permissions than necessary. The token should only have access to `terraform-templates` and only the permissions listed above.

4. **Generate and Copy Token:**
   - Click **Generate token**
   - **Immediately copy the token** - you won't see it again!
   - Store it securely (consider using a password manager)

5. **Add Token to Repository Secrets:**
   - Navigate to the **`terraform-templates-modules`** repository (the modules repo, not templates)
   - Go to **Settings** → **Secrets and variables** → **Actions**
   - Click **New repository secret**
   - **Name:** `TEMPLATES_TOKEN` (must match exactly as referenced in workflow)
   - **Value:** Paste the token you just copied
   - Click **Add secret**

   **Token Rotation:** Set a reminder to rotate the token before expiration

## Branching Strategy

This repository uses a **three-stage branching model** with automated CI/CD:

```
feature branch → integration (PR validation + auto-docs) → main (release automation)
                                                               ↑
                             hotfix/* branch ─────────────────┘
                             (then backmerged to integration via automated PR)
```

### Branch Purposes

| Branch | Purpose | Triggers |
|--------|---------|----------|
| **Feature branches** | Active development work | Nothing |
| **`integration`** | Pre-release testing and validation | **PR validation workflow** (on PR) + **Terraform Docs workflow** (on merge) |
| **`hotfix/*`** | Critical production fixes bypassing `integration` | **Main branch protection** (PR to `main`) + **Release automation** (on merge to `main`) |
| **`backmerge/*`** | Resolving conflicts when backmerging `main` into `integration` | **PR validation workflow** (on PR); tf-docs skipped on merge |
| **`main`/`master`** | Production-ready code | **Release automation workflow** + **automated backmerge PR** to `integration` |

### Branch Protection Rules

**Required for `integration` branch:**
- Require pull request reviews before merging
- Require status checks to pass (PR validation workflow)
- Require branches to be up to date before merging

**Required for `main` branch:**
- All of the above, plus:
- Restrict push access (only allow merges from `integration`)
- Require linear history (squash or rebase merges)

### Branch Naming Convention

Use descriptive branch names that match [commit types](#commit-conventions) for consistency:

**Format:** `<type>/<short-description>` or `<type>/<issue>-<short-description>`

**Examples:**
```bash
# New features
feat/custom-rate-policies
feat/DOHRMY-126-botman-integration

# Bug fixes
fix/rate-policy-import
fix/DOHRMY-456-state-file-conflict

# Hotfixes (critical production fixes - branched from main)
hotfix/fix-rate-policy-conflict
hotfix/DOHRMY-789-critical-security-patch

# Backmerges (only when the automated main → integration PR has conflicts)
backmerge/fix-rate-policy-conflict

# Documentation
docs/update-readme-examples

# Refactoring
refactor/module-structure

# Chores
chore/new-release-version
```

**Guidelines:**
- Use lowercase with hyphens (kebab-case)
- Be descriptive but concise (3-5 words max)
- Include issue/ticket number when applicable
- Match the commit type you'll use later
- Avoid special characters except hyphens and forward slashes

## Commit Conventions

This repository follows [Conventional Commits](https://www.conventionalcommits.org/) for automated changelog generation.

### Format

```
<type>(<scope>): <subject>
```

### Types

| Type | Purpose | Version Bump | Example |
|------|---------|--------------|---------|
| `feat:` | New features | Minor (1.0.0→1.1.0) | `feat(aap): add custom rate policies` |
| `fix:` | Bug fixes | Patch (1.0.0→1.0.1) | `fix(asm): correct match target config` |
| `docs:` | Documentation | None | `docs: update README examples` |
| `refactor:` | Code restructuring | None | `refactor: simplify module calls` |
| `chore:` | Maintenance | None (skipped) | `chore: update dependencies` |
| `test:` | Add or Update Tests | None | `test: deployment script` |

### Breaking Changes

To trigger a **major version bump**, include `BREAKING CHANGE:` in the commit body:

```bash
# Breaking change with body footer (triggers major bump)
git commit -m "feat: upgrade Akamai provider

BREAKING CHANGE: Provider v9.0 requires Terraform >= 1.9.0"

# Alternative multi-line format
git commit -m "feat: require PowerShell 7+" -m "BREAKING CHANGE: PowerShell 5.1 no longer supported"
```

**Note:** The `feat!:` syntax is NOT supported by the changelog action. Always use the `BREAKING CHANGE:` footer.

### Scopes (Optional)

Use scopes to indicate which template is affected:
- `(aap)` - App & API Protector template
- `(aapasm)` - AAP+ASM template  
- `(pm)` - Property Manager template
- `(deploy)` - deploy.ps1 script
- `(ci)` - CI/CD workflows
- `(docs)`: Documentation

### Examples

```bash
# Feature (minor bump)
git commit -m "feat(aap): add support for custom rate policies"

# Bug fix (patch bump)
git commit -m "fix(asm): correct match target configuration"

# Breaking change (major bump) - requires BREAKING CHANGE footer
git commit -m "feat: upgrade to Terraform 1.9" -m "BREAKING CHANGE: Terraform 1.8 no longer supported"

# Documentation (no version bump)
git commit -m "docs: update README with new examples"

# Chore (no version bump, excluded from changelog)
git commit -m "chore: update dependencies"
```

## Pull Request Process

### Creating a Pull Request

1. **Fork the project** (for external contributors) or create branch (for team members)

2. **Create feature branch from `integration`**:
   ```bash
   git checkout -b feat/your-feature-name integration
   ```

3. **Make your changes**:
   - Update code/templates
   - Update documentation (`main.tf`, `.tfvars.dist`)
   - Test with: `pwsh deploy.ps1 <template> -Env dev -Save -Dry`
   - Pre-commit hooks will run on commit (or manually: `pre-commit run --all-files`)

4. **Commit with conventional format**:
   ```bash
   git commit -m "feat(aap): add new feature"
   ```

5. **Push to remote**:
   ```bash
   git push origin feat/your-feature-name
   ```

6. **Create PR against `integration`**:
   ```bash
   # Option 1: Open repo in browser - GitHub will show "Compare & pull request" banner
   open https://github.com/akamai/terraform-templates/pulls
   
   # Option 2: Use GitHub CLI (requires 'gh' installed)
   gh pr create --base integration --title "feat(aap): add new feature" --body "Description of changes"
   ```

7. **Wait for PR validation to pass** - All checks must be green

8. **Address review feedback** if requested

8. **Merge to integration** - Test thoroughly

9. **Create PR from `integration` to `main`** when ready for release

### PR Checklist

Before submitting, ensure:

- [ ] Pre-commit hooks installed and run successfully
- [ ] Conventional commit format used (at least one semantic commit)
- [ ] Documentation updated (`main.tf`, inline comments, `.tfvars.dist`)
- [ ] Tested with `deploy.ps1` for affected templates
- [ ] Module version references are pinned (never use `ref=main`)
- [ ] PR validation workflow passes (all checks green)

**Note:** Template `README.md` files are auto-generated by the Terraform Docs workflow after merge to `integration`, so you don't need to update them manually.

**Note:** If PR validation fails on formatting/docs, run `pre-commit run --all-files` locally and push the fixes.

## Module Versioning

Each merge to `main` will trigger the release workflow, which will tag the module with a version based on the `conventional-changelog-action` GitHub action.

### Using Modules in Templates Repository

Always pin modules to specific versions using Git tags:

```hcl
module "security" {
  source = "git::ssh://git@github.com/akamai/terraform-templates-modules.git//aap/security?ref=v1.1.1"
  # ...
}
```

**Never use:** `ref=main` or `ref=master` in production templates.

## Testing

### Local Testing
- Test the modules by calling them from the Templates code (i.e. running the `deploy.ps1` script). 
- Update your `main.tf` module references in your Templates code with the new tag (e.g. `ref=v1.2.3`).

Before submitting PR, test your changes:

```bash
pwsh deploy.ps1 <template> -Env dev -Save

# or

# Dry-run (plan only, no changes)
pwsh deploy.ps1 <template> -Env dev -Save -Dry

# Examples:
pwsh deploy.ps1 aap -Env dev -Save -Dry
pwsh deploy.ps1 aapasm -Env qa -Save -Dry
pwsh deploy.ps1 pm -Env dev -Save -Dry
```

### Debug Mode

Enable detailed logging for troubleshooting:

```bash
pwsh deploy.ps1 aap -Env dev -Save -Debug
# Logs saved to: ./new-aap-configuration/environments/dev/dev-akamai_tf.log
```

### Terraform Commands

While `deploy.ps1` is the primary interface, you can run Terraform directly for debugging:

```bash
cd new-aap-configuration
terraform init -backend-config="./environments/dev/config.backend"
terraform plan -var-file="./environments/dev/dev.tfvars"
```

**Note:** Direct Terraform usage bypasses state isolation and retry logic.

## Versioning and Changelog

### Automated Process

With the release workflow, versioning is **fully automated**:
- ✅ Commits analyzed for semantic prefixes
- ✅ `VERSION` file auto-updated on `main` branch
- ✅ `CHANGELOG.md` auto-generated with categorized entries
- ✅ Git tags created automatically
- ✅ GitHub releases published

**No manual changelog or version updates needed!**

**Note:** `VERSION` and `CHANGELOG.md` files in the `integration` branch may be outdated. The `main` branch is the single source of truth for releases. Always check the latest tag or `main` branch to see the current version.

### Manual Override (Emergency Only)

If automation fails, manually update:

1. **VERSION file** - Single line with semantic version
2. **CHANGELOG.md** - Add entry following existing format
3. **Git tag** - Create and push tag matching VERSION

## Questions or Issues?

- Open an issue: [GitHub Issues](https://github.com/akamai/terraform-templates/issues)

---

Thank you for contributing to the Terraform Templates!
