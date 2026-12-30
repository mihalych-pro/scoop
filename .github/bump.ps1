#Requires -Version 7.4
param([Parameter(Mandatory)][string] $App)

$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $true
. "$PSScriptRoot/manifest-update.ps1"

$pr = Get-BumpPullRequest $App
if ($pr -and !(Test-ManagedBump $pr $App)) {
    Write-Host "Leaving PR #$($pr.number) for manual review"
    return
}

$update = New-ManifestUpdate $App $pr
if (!$update -or $update.MatchesHead) { return }

$branch = "automated/bump-$App"
$body = "Verified the Scoop schema and SHA-256 of the Windows downloads. [Release]($($update.Release))"
git config user.name 'github-actions[bot]'
git config user.email '41898282+github-actions[bot]@users.noreply.github.com'
git add -- "bucket/$App.json" APPS.md
git commit -m "$App $($update.Version)"
git push --force-with-lease origin "HEAD:refs/heads/$branch"

if ($pr) {
    gh pr edit $pr.number --title $update.Title --body $body
} else {
    gh label create automated-bump --force --color ededed --description 'Automatic Scoop manifest update'
    gh pr create --base main --head $branch --label automated-bump --title $update.Title --body $body
}
