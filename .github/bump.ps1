#Requires -Version 7.4
param([Parameter(Mandatory)][string] $App)

$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $true

$path = "bucket/$App.json"
$old = Get-Content -Raw $path | ConvertFrom-Json
$upstream = $old.homepage -replace '^https://github.com/', ''
# checkver can report a failed lookup without throwing. Check the release independently.
$tag = gh api "repos/$upstream/releases/latest" --jq .tag_name
if ($tag -ceq "v$($old.version)") {
    Write-Host "$App is current ($tag)"
    return
}
if ($tag -cnotmatch '^v(\d+\.\d+\.\d+)$' -or [version]$Matches[1] -le [version]$old.version) {
    throw "Unexpected release $tag for $App $($old.version)"
}

./bin/checkver.ps1 $App -Update -ThrowError
$json = Get-Content -Raw $path
if (!(Test-Json -Json $json -SchemaFile "$env:SCOOP_HOME/schema.json")) {
    throw "Invalid manifest: $path"
}
$new = $json | ConvertFrom-Json
if ("v$($new.version)" -cne $tag) { throw "Expected $tag after checkver" }

foreach ($arch in $old.architecture.PSObject.Properties.Name) {
    $asset = $new.architecture.$arch
    $url = $asset.url.Split('#')[0]
    $file = New-TemporaryFile
    try {
        Invoke-WebRequest -Uri $url -OutFile $file.FullName
        if ((Get-FileHash $file.FullName -Algorithm SHA256).Hash -ne $asset.hash) {
            throw "SHA-256 mismatch for $url"
        }
    } finally {
        Remove-Item $file.FullName
    }
}

$branch = "automated/bump-$App"
$label = 'automated-bump'
$title = "$App $($old.version) -> $($new.version)"
$body = "Verified the Scoop schema and SHA-256 of both Windows downloads. [Release]($($new.homepage)/releases/tag/$tag)"
$owner = $env:GITHUB_REPOSITORY.Split('/')[0]
$pr = gh api "repos/$env:GITHUB_REPOSITORY/pulls?base=main&head=${owner}:$branch&state=open" --jq '.[0]' |
    ConvertFrom-Json

$pendingRow = $null
if ($pr) {
    if ($pr.user.login -ne 'github-actions[bot]' -or $pr.head.repo.full_name -ne $env:GITHUB_REPOSITORY -or
        $pr.draft -or $label -notin $pr.labels.name) {
        Write-Host "Leaving PR #$($pr.number) for manual review"
        return
    }

    # Compare the PR with the freshly generated file. Never run code from the PR.
    $head = $pr.head.sha
    $files = @(git diff --name-only "HEAD...$head")
    if ($path -cnotin $files -or ($files | Where-Object { $_ -cnotin @($path, 'APPS.md') })) {
        throw "Unexpected changes in PR #$($pr.number)"
    }

    # Keep only this app's pending date. Other rows must come from the current main.
    if ('APPS.md' -cin $files) {
        $pendingRow = git show "${head}:APPS.md" | Where-Object { $_.StartsWith("| [$App](") } | Select-Object -First 1
    }
}

./bin/generate-docs.ps1 -PendingRow $pendingRow
git add -- $path APPS.md
if ($pr -and 'APPS.md' -cin $files -and
    (git rev-parse "${head}:$path") -eq (git rev-parse ":$path") -and
    (git rev-parse "${head}:APPS.md") -eq (git rev-parse ':APPS.md')) {
    $cutoff = [DateTimeOffset]::UtcNow.AddHours(-24)
    $committed = [DateTimeOffset]::Parse((git log -1 --format=%cI $head))
    if ([DateTimeOffset]$pr.created_at -le $cutoff -and $committed -le $cutoff) {
        gh pr merge $pr.number --match-head-commit $head --squash --delete-branch
    }
    return
}

git config user.name 'github-actions[bot]'
git config user.email '41898282+github-actions[bot]@users.noreply.github.com'
git commit -m "$App $($new.version)"
git push --force-with-lease origin "HEAD:refs/heads/$branch"

if ($pr) {
    gh pr edit $pr.number --title $title --body $body
} else {
    gh label create $label --force --color ededed --description 'Automatic Scoop manifest update'
    gh pr create --base main --head $branch --label $label --title $title --body $body
}
