# Agent instructions

This repository is the `mihalych-pro` [Scoop](https://scoop.sh) bucket for Windows.
Keep active manifests in `bucket/<name>.json`, retired manifests in `deprecated/`
and installation helpers in `scripts/`. Maintenance commands live in `bin/`.
Ship upstream binaries. Keep downloads and build outputs out of Git.

[APPS.md](APPS.md) is generated. Never edit its rows by hand. Commit it with
the manifest that changes it. Link to it from the README instead of maintaining
a second list.

## Local setup

Run PowerShell from the checkout root. The wrappers in `bin/` use
`$env:SCOOP_HOME` if set, otherwise they resolve the installed Scoop core with
`scoop prefix scoop`. To test against a separate Scoop checkout, point
`SCOOP_HOME` at its root. Keep that checkout outside this repository.

```powershell
Install-Module -Name Pester, BuildHelpers -Scope CurrentUser -Force
```

The catalog generator only needs PowerShell 5.1 or later. It also runs under
`pwsh` on macOS and Linux. Use Windows for installation and launch checks.

## Entry points

```powershell
.\bin\checkver.ps1                         # report available releases
.\bin\checkver.ps1 kubesmith -Update       # update one manifest
.\bin\checkver.ps1 -Update                 # update all outdated manifests
.\bin\checkhashes.ps1 kubesmith            # compare downloads with manifest hashes
.\bin\formatjson.ps1 kubesmith             # apply Scoop formatting
.\bin\generate-docs.ps1                    # refresh APPS.md
.\bin\generate-docs.ps1 -Check             # fail on drift without writing
.\bin\test.ps1                             # run the Scoop and bucket tests
```

Run the catalog check and tests after formatting. Inspect the diff, including
both URLs and hashes for each changed architecture. Use `actionlint` after
editing workflows. Keep text UTF-8 without a BOM, with CRLF line endings
and a final newline. Use four spaces for JSON and PowerShell, two for YAML.

## Adding or updating a package

1. Check the upstream project, license, latest stable release and actual
   Windows assets. Choose a lower-case manifest name and check for command
   and shortcut collisions. Use `mihalych-pro/<name>` in installation examples.
2. Set `homepage` to the GitHub repository and `version` to the release version
   without the leading `v`. The current updater expects tags like `v1.2.3`.
   Adapt the updater before introducing another release scheme.
3. Give each published build its own `architecture` entry with a versioned
   HTTPS URL and SHA-256. Map amd64 to `64bit`, ARM64 to `arm64` and x86 to
   `32bit`. Omit missing builds. Never reuse another architecture's hash or
   publish a source archive as a fallback.
4. Inspect the archive and point `bin` and `shortcuts` at the paths after
   extraction. If the directory includes a version, mirror `extract_dir` in
   `autoupdate` with `$version` as in `dmt.json`. For a standalone executable,
   a fragment such as `#/onion-gen.exe` gives the download a stable local name.
   Document external prerequisites in `notes`. Keep the TUI and GUI of Kubesmith
   independently installable with distinct shims. The GUI has a Start menu shortcut.
5. Use `"checkver": "github"` for these projects. A tag can exist before
   release assets are ready. Mirror the architecture URLs in `autoupdate`
   with `$version`. Match the upstream checksum format. The mihalych-pro
   projects use `$url.sha256`, Deckhouse CLI uses `$url.sha256sum`, and DMT
   lists all files in `$baseurl/dmt-$version-checksums.txt`.
   If a release is incomplete, retry later. Never skip hash verification.
6. Verify that Scoop can regenerate the URLs and hashes. In a disposable
   checkout, start from an older version, run `checkver.ps1 <name> -Update`
   and compare each result with the release. A schema check alone cannot
   detect a missing executable, an incorrect archive path or a wrong hash.
7. Regenerate the catalog. Review the manifest and its row together. Keep
   unrelated updates in separate commits.

## Installation checks

On a disposable Windows profile, install the local JSON files directly to
test uncommitted changes. Disable the download cache for this check.

```powershell
scoop install --no-cache .\bucket\kubesmith.json
scoop install --no-cache .\bucket\kubesmith-gui.json
Get-Command kubesmith, kubesmith-gui
```

Exercise a real operation with a disposable kubeconfig. Check the GUI shortcut
and verify that uninstalling one editor leaves the other usable. Never use
live cluster credentials as test data. For a CLI, check a representative operation beyond printing its version.

## Catalog and automation

- The generator reads `bucket/*.json`. A new package or changed version gets
  today's UTC date. The same package and version retain their date across
  description changes, fresh clones and repeated runs. Preserve the existing
  table when regenerating it.
- `ci.yml` verifies the catalog and runs Pester under Windows PowerShell and
  PowerShell Core. Pin actions to explicit release tags such as
  `actions/checkout@v7.0.1`. The Scoop source checkout has its own `ref`.
- `bump-manifests.yml` checks releases every six hours. Manual runs accept a
  space-separated `packages` input. Each job verifies the schema and every
  download before publishing an `automated-bump` PR with commit subject
  `<name> <version>`. Keep PR creation in `.github/bump.ps1`. Run the catalog
  generator before committing the manifest.
- `merge-automated-prs.yml` runs separately at minute 33 of the same hours.
  Only `.github/merge.ps1` may merge a bump. Both workflows use
  `.github/manifest-update.ps1` to rebuild and verify the proposed files.
- `update-apps.yml` runs on demand and proposes a catalog-only repair when
  needed. Keep this PR outside the automatic merge process.
- Allow only `bucket/<name>.json` and `APPS.md` in a bump. Rebuild both from
  trusted code on `main`. Reuse the pending date only for the same package
  and version. Never run PR code in the job with write access.
- Adjacent table rows can conflict. Process packages sequentially from the
  latest `main`. After a merge, dispatch `bump-manifests.yml` if branches
  remain. Refresh stale branches with `--force-with-lease`. A new commit
  restarts the 24-hour wait. Merge only the verified head SHA. Removing
  the label or marking the PR as a draft pauses automatic handling.

## Reference

- [Scoop bucket template](https://github.com/ScoopInstaller/BucketTemplate)
- [App manifests](https://github.com/ScoopInstaller/Scoop/wiki/App-Manifests)
- [Manifest autoupdate](https://github.com/ScoopInstaller/Scoop/wiki/App-Manifest-Autoupdate)
- [Manifest schema](https://github.com/ScoopInstaller/Scoop/blob/master/schema.json)
