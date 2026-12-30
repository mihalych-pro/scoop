. "$PSScriptRoot/manifest-update.ps1"

function Merge-AutomatedBumps {
    $ErrorActionPreference = 'Stop'
    $PSNativeCommandUseErrorActionPreference = $true

    $branches = @(gh pr list --base main --state open --label automated-bump --limit 100 --json headRefName --jq '.[].headRefName')
    $apps = @((Get-ChildItem bucket/*.json).BaseName | Where-Object { "automated/bump-$_" -cin $branches })
    if (!$apps) {
        Write-Host 'No open manifest updates'
        return
    }

    $refresh = $false
    foreach ($app in $apps) {
        $pr = Get-BumpPullRequest $app
        if (!$pr -or !(Test-ManagedBump $pr $app)) { continue }

        $head = $pr.head.sha
        $cutoff = [DateTimeOffset]::UtcNow.AddHours(-24)
        $committed = [DateTimeOffset]::Parse((git log -1 --format=%cI $head))
        if ([DateTimeOffset]$pr.created_at -gt $cutoff -or $committed -gt $cutoff) {
            Write-Host "Waiting for PR #$($pr.number) and its latest commit to reach 24 hours"
            continue
        }

        if (git status --porcelain -- "bucket/$app.json" APPS.md) {
            throw 'Merge verification requires a clean checkout'
        }
        try {
            $update = New-ManifestUpdate $app $pr
            if (!$update) { continue }
            if (!$update.MatchesHead) {
                Write-Host "PR #$($pr.number) needs a refresh"
                $refresh = $true
                continue
            }
            gh pr merge $pr.number --match-head-commit $head --squash --delete-branch
            # A merge changes APPS.md. Rebuild the remaining branches from the new main.
            $refresh = $apps.Count -gt 1
            break
        } finally {
            git restore --worktree -- "bucket/$app.json" APPS.md
        }
    }

    if ($refresh) {
        gh workflow run bump-manifests.yml --ref main
    }
}
