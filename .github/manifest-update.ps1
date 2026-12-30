# Shared by the PR writer and the independent merge check. Run from a checkout of main.
function Get-BumpPullRequest([string] $App) {
    $owner = $env:GITHUB_REPOSITORY.Split('/')[0]
    $branch = "automated/bump-$App"
    gh api "repos/$env:GITHUB_REPOSITORY/pulls?base=main&head=${owner}:$branch&state=open" --jq '.[0]' |
        ConvertFrom-Json
}

function Test-ManagedBump($Pr, [string] $App) {
    return $Pr.user.login -eq 'github-actions[bot]' -and
        $Pr.head.repo.full_name -eq $env:GITHUB_REPOSITORY -and
        $Pr.head.ref -ceq "automated/bump-$App" -and
        $Pr.base.ref -ceq 'main' -and $Pr.state -eq 'open' -and
        !$Pr.draft -and 'automated-bump' -in $Pr.labels.name
}

function New-ManifestUpdate([string] $App, $Pr) {
    $path = "bucket/$App.json"
    $pendingRow = $null
    if ($Pr) {
        $head = $Pr.head.sha
        $files = @(git diff --name-only "HEAD...$head")
        if ($path -cnotin $files -or ($files | Where-Object { $_ -cnotin @($path, 'APPS.md') })) {
            throw "Unexpected changes in PR #$($Pr.number)"
        }
        # Only read data from the PR. All code and other catalog rows come from main.
        if ('APPS.md' -cin $files) {
            $pendingRow = git show "${head}:APPS.md" | Where-Object { $_.StartsWith("| [$App](") } | Select-Object -First 1
        }
    }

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

    ./bin/checkver.ps1 $App -Update -ThrowError | Out-Host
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

    ./bin/generate-docs.ps1 -PendingRow $pendingRow
    $matchesHead = $Pr -and 'APPS.md' -cin $files -and
        (git rev-parse "${head}:$path") -eq (git hash-object -- $path) -and
        (git rev-parse "${head}:APPS.md") -eq (git hash-object -- APPS.md)
    [pscustomobject]@{
        MatchesHead = $matchesHead
        Version = $new.version
        Title = "$App $($old.version) -> $($new.version)"
        Release = "$($new.homepage)/releases/tag/$tag"
    }
}
