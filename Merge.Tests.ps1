Describe 'Automated manifest merges' {
    BeforeAll {
        . "$PSScriptRoot/.github/merge.ps1"
        New-Item -ItemType Directory -Path "$TestDrive/bucket" | Out-Null
        New-Item -ItemType File -Path "$TestDrive/bucket/demo.json" | Out-Null

        function gh {
            if ($args[0] -eq 'pr' -and $args[1] -eq 'list') { return 'automated/bump-demo' }
            $calls.Add($args -join ' ')
        }
        function git {
            if ($args[0] -eq 'log') { return $commitDate.ToString('o') }
            if ($args[0] -notin 'status', 'restore') { throw "Unexpected git call: $args" }
        }
        function Get-BumpPullRequest { return $candidate }
        function New-ManifestUpdate { return @{ MatchesHead = $verified } }
    }

    BeforeEach {
        Push-Location $TestDrive
        $calls = [Collections.Generic.List[string]]::new()
        $commitDate = [DateTimeOffset]::UtcNow.AddHours(-25)
        $verified = $true
        $candidate = @{
            number = 42
            state = 'open'
            draft = $false
            user = @{ login = 'github-actions[bot]' }
            base = @{ ref = 'main' }
            head = @{ ref = 'automated/bump-demo'; sha = 'verified-head'; repo = @{ full_name = $env:GITHUB_REPOSITORY } }
            labels = @(@{ name = 'automated-bump' })
            created_at = $commitDate
        }
    }

    AfterEach { Pop-Location }

    It 'merges only the verified head after both waiting periods' {
        Merge-AutomatedBumps
        $calls.Count | Should -Be 1
        $calls[0] | Should -Be 'pr merge 42 --match-head-commit verified-head --squash --delete-branch'
    }

    It 'waits for a fresh commit even on an old PR' {
        $commitDate = [DateTimeOffset]::UtcNow.AddMinutes(-15)
        Merge-AutomatedBumps
        $calls.Count | Should -Be 0
    }

    It 'waits for a new PR even if its commit is old' {
        $candidate.created_at = [DateTimeOffset]::UtcNow.AddMinutes(-1439)
        Merge-AutomatedBumps
        $calls.Count | Should -Be 0
    }

    It 'leaves drafts, unlabelled PRs and other authors alone' {
        $candidate.draft = $true
        Merge-AutomatedBumps
        $candidate.draft = $false
        $candidate.user.login = 'dependabot[bot]'
        Merge-AutomatedBumps
        $candidate.user.login = 'github-actions[bot]'
        $candidate.labels = @()
        Merge-AutomatedBumps
        $calls.Count | Should -Be 0
    }

    It 'requests a fresh bump if the catalog or manifest differs' {
        $verified = $false
        Merge-AutomatedBumps
        $calls.Count | Should -Be 1
        $calls[0] | Should -Be 'workflow run bump-manifests.yml --ref main'
    }
}
