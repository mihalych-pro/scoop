Describe 'Application catalog' {
    BeforeAll {
        $generator = "$TestDrive/bin/generate-docs.ps1"
        $catalog = "$TestDrive/APPS.md"
        New-Item -ItemType Directory -Path "$TestDrive/bin", "$TestDrive/bucket" | Out-Null
        Copy-Item "$PSScriptRoot/bin/generate-docs.ps1" $generator
    }

    BeforeEach {
        $app = "$TestDrive/bucket/demo.json"
        $json = '{"version":"1.0.0","description":"Example","architecture":{"arm64":{"url":"demo.zip"}}}'
        [IO.File]::WriteAllText($app, $json)
        [IO.File]::WriteAllText($catalog, '| [demo](bucket/demo.json) | Example | ARM64 | install | 1.0.0 | 2024-01-02 |')
    }

    It 'preserves the date when only the description changes and escapes Markdown pipes' {
        [IO.File]::WriteAllText($app, $json.Replace('Example', 'First | second\nline'))
        & $generator
        [IO.File]::ReadAllText($catalog) | Should -Match 'First \\\| second line \| ARM64 \| .* \| 1\.0\.0 \| 2024-01-02'
        & $generator -Check
    }

    It 'detects drift without writing and dates a new version in UTC' {
        [IO.File]::WriteAllText($app, $json.Replace('1.0.0', '1.1.0'))
        $before = [IO.File]::ReadAllText($catalog)
        { & $generator -Check } | Should -Throw '*APPS.md is out of date*'
        [IO.File]::ReadAllText($catalog) | Should -BeExactly $before
        & $generator
        $date = [DateTime]::UtcNow.ToString('yyyy-MM-dd')
        [IO.File]::ReadAllText($catalog) | Should -Match "1\.1\.0 \| $date \|"
    }

    It 'retains a pending version date across midnight and removes retired apps' {
        [IO.File]::WriteAllText($app, $json.Replace('1.0.0', '1.1.0'))
        & $generator -PendingRow '| [demo](bucket/demo.json) | Example | ARM64 | install | 1.1.0 | 2024-01-03 |'
        [IO.File]::ReadAllText($catalog) | Should -Match '1\.1\.0 \| 2024-01-03'
        Remove-Item -LiteralPath $app
        & $generator
        [IO.File]::ReadAllText($catalog) | Should -Not -Match 'demo'
    }
}
