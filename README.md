# mihalych-pro Scoop bucket

Windows packages for [Scoop](https://scoop.sh).

Browse **[APPS.md](APPS.md)** for install commands, supported architectures,
current versions and the date each version first appeared in this bucket.

## Install

Add the bucket once from PowerShell, then install a package from the
[catalog](APPS.md). This example installs and launches the terminal editor.

```powershell
scoop bucket add mihalych-pro https://github.com/mihalych-pro/scoop
scoop install mihalych-pro/kubesmith
kubesmith
```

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

[Update manifests](https://github.com/mihalych-pro/scoop/actions/workflows/bump-manifests.yml) checks the latest
stable GitHub releases every six hours. To run it manually, select **Run workflow**
on `main`. Leave `packages` blank for all packages or enter names separated by
spaces, such as `kubesmith kubesmith-gui`.

For each new version, Scoop updates the URLs and SHA-256 hashes using the
release's `.sha256` files. The workflow validates the manifest against the Scoop
schema and checks both Windows downloads before opening or refreshing a pull
request. Each PR includes its manifest and the updated catalog. After 24 hours,
the workflow can squash-merge the PR if both files still match. If another
package changed the catalog, the workflow refreshes the branch from `main`.
A new commit restarts the waiting period.

To pause a bump, remove the `automated-bump` label or mark the PR as a draft.
The workflow uses the built-in `GITHUB_TOKEN`. Enable **Allow GitHub Actions to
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
