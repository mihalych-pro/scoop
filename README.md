# mihalych-pro Scoop bucket

**English** · [Русский](README.ru.md)

Windows packages for [Scoop](https://scoop.sh).

**[APPS.md](APPS.md)** lists the applications available in this bucket,
their supported architectures, current versions and update dates.

## Install

Add the bucket once from PowerShell, then install a package from the
[catalog](APPS.md). This example installs and launches the terminal editor.

```powershell
scoop bucket add mihalych-pro https://github.com/mihalych-pro/scoop
scoop install mihalych-pro/kubesmith
kubesmith
```

The `deckhouse-cli` package installs the `d8` command. Run `d8 k version --client`
to check the bundled kubectl version without connecting to a cluster.
Use `dmt lint .\my-module` to check a local Deckhouse module.

Run `onion-gen --help` for generator options. Launch the desktop editor
with `kubesmith-gui` or select **Kubesmith** in the Start menu.

Both Kubesmith packages can be installed together. The desktop app needs
Windows 10 version 1803 or later and the [WebView2 Runtime](https://developer.microsoft.com/microsoft-edge/webview2/).

To refresh the bucket and update an installed package, run these commands.

```powershell
scoop update
scoop update kubesmith
```

## Automatic updates

[Update manifests](https://github.com/mihalych-pro/scoop/actions/workflows/bump-manifests.yml)
runs every six hours at minute 17 UTC. It checks stable releases, validates the
schema and verifies the SHA-256 of every Windows download. Each package gets
one PR containing its manifest and the regenerated `APPS.md`. A manual run on
`main` accepts space-separated package names or a blank input for all packages.

[Merge automated bumps](https://github.com/mihalych-pro/scoop/actions/workflows/merge-automated-prs.yml)
runs every six hours at minute 33 UTC. Both the PR and its latest commit
must be at least 24 hours old, even on a manual run. The job rebuilds the
manifest and catalog from `main` and squash-merges only the verified commit.
A merge changes the shared catalog, so the job requests a refresh of any
remaining branches. A new commit restarts the waiting period.

[Refresh application catalog](https://github.com/mihalych-pro/scoop/actions/workflows/update-apps.yml)
is a manual repair command. It opens a PR for review only if `APPS.md` differs
from the current manifests. Merge catalog-only PRs manually.

To pause a bump, remove the `automated-bump` label or mark the PR as a draft.
The workflows use the built-in `GITHUB_TOKEN`. Enable **Allow GitHub Actions to
create and approve pull requests** and **Allow squash merging** in the repository
settings.

## Local checks

The layout follows [Scoop's bucket template](https://github.com/ScoopInstaller/BucketTemplate).
Active [manifests](https://github.com/ScoopInstaller/Scoop/wiki/App-Manifests)
live in `bucket/`. Use the PowerShell helpers from the repository root with Scoop installed.

```powershell
.\bin\checkver.ps1
.\bin\checkver.ps1 kubesmith -Update
.\bin\checkhashes.ps1 kubesmith
.\bin\formatjson.ps1 kubesmith
.\bin\generate-docs.ps1
```

Run the same schema and formatting tests as CI with Pester and BuildHelpers.

```powershell
Install-Module -Name Pester, BuildHelpers -Scope CurrentUser -Force
.\bin\generate-docs.ps1 -Check
.\bin\test.ps1
```

See [AGENTS.md](AGENTS.md) for the package maintenance workflow.
