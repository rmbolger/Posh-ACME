BeforeDiscovery {
    $hasPlatyPS = [bool](Get-Module -ListAvailable Microsoft.PowerShell.PlatyPS)
}

Describe 'Documentation workflow' -Skip:(-not $hasPlatyPS) {
    BeforeAll {
        $ProgressPreference = 'SilentlyContinue'
        Import-Module Microsoft.PowerShell.PlatyPS -ErrorAction Stop
        $repoRoot = Split-Path $PSScriptRoot -Parent
        $oldConfigRoot = $env:POSHACME_HOME
        $env:POSHACME_HOME = $TestDrive
    }

    AfterAll {
        $loaded = Get-Module Posh-ACME
        if ($loaded.Path -eq (Join-Path $TestDrive 'update\Posh-ACME\Posh-ACME.psm1')) {
            Remove-Module Posh-ACME
        }
        $env:POSHACME_HOME = $oldConfigRoot
    }

    Context 'Updating Markdown' {
        BeforeAll {
            $work = Join-Path $TestDrive 'update'
            $null = New-Item -ItemType Directory -Path "$work\docs\Functions",
                "$work\Posh-ACME\Public", "$work\Posh-ACME\en-US" -Force
            Copy-Item "$repoRoot\docs\Functions\Publish-DnsPersistChallenge.md" "$work\docs\Functions"
            Copy-Item "$repoRoot\Posh-ACME\en-US\Posh-ACME-help.xml" "$work\Posh-ACME\en-US"
            Copy-Item "$repoRoot\update-func-markdown.ps1" $work

            $manifestPath = "$work\Posh-ACME\Posh-ACME.psd1"
            New-ModuleManifest -Path $manifestPath -RootModule 'Posh-ACME.psm1' -FunctionsToExport @(
                'Publish-DnsPersistChallenge', 'Test-DocPlaceholder', 'Test-DocComment'
            )
            Set-Content "$work\Posh-ACME\Posh-ACME.psm1" @'
foreach ($file in Get-ChildItem "$PSScriptRoot\Public\*.ps1") { . $file.FullName }
'@ -Encoding utf8
            Set-Content "$work\Posh-ACME\Public\Publish-DnsPersistChallenge.ps1" @'
function Publish-DnsPersistChallenge {
    [CmdletBinding()]
    param([string]$AccountDigest)
}
'@ -Encoding utf8
            Set-Content "$work\Posh-ACME\Public\Test-DocPlaceholder.ps1" @'
function Test-DocPlaceholder {
    [CmdletBinding()]
    param([string]$First)
}
'@ -Encoding utf8
            Set-Content "$work\Posh-ACME\Public\Test-DocComment.ps1" @'
function Test-DocComment {
    <#
    .SYNOPSIS
    Tests documentation updates.
    .PARAMETER First
    This is the first sentence. This is the second sentence.
    #>
    [CmdletBinding()]
    param([string]$First)
}
'@ -Encoding utf8

            $existingPath = "$work\docs\Functions\Publish-DnsPersistChallenge.md"
            $existingBefore = (Import-MarkdownCommandHelp $existingPath).Parameters |
                Where-Object Name -eq AccountDigest | Select-Object -ExpandProperty Description
            & "$work\update-func-markdown.ps1"
        }

        It 'creates a new function page with placeholder text and the correct help metadata' {
            $page = Import-MarkdownCommandHelp "$work\docs\Functions\Test-DocPlaceholder.md"
            $page.Synopsis | Should -Match 'Fill in'
            ($page.Parameters | Where-Object Name -eq First).Description | Should -Match 'Fill'
            $page.ExternalHelpFile | Should -Be 'Posh-ACME-help.xml'
            $page.OnlineVersionUrl | Should -Be 'https://poshac.me/docs/v4/Functions/Test-DocPlaceholder/'
            [IO.File]::ReadAllText((Join-Path $work 'docs\Functions\Test-DocPlaceholder.md')) |
                Should -Not -Match '(?<!\r)\n|\r(?!\n)'
        }

        It 'preserves existing descriptions and does not duplicate comment-based descriptions on repeat runs' {
            $commentPath = "$work\docs\Functions\Test-DocComment.md"
            $commentBefore = (Import-MarkdownCommandHelp $commentPath).Parameters |
                Where-Object Name -eq First | Select-Object -ExpandProperty Description

            & "$work\update-func-markdown.ps1"
            & "$work\update-func-markdown.ps1"

            $existingAfter = (Import-MarkdownCommandHelp $existingPath).Parameters |
                Where-Object Name -eq AccountDigest | Select-Object -ExpandProperty Description
            $commentAfter = (Import-MarkdownCommandHelp $commentPath).Parameters |
                Where-Object Name -eq First | Select-Object -ExpandProperty Description
            $existingAfter | Should -BeExactly $existingBefore
            $commentAfter | Should -BeExactly $commentBefore
        }

        It 'preserves the original date and file contents when nothing else changed' {
            $path = Join-Path $work 'docs\Functions\Test-DocPlaceholder.md'
            $text = (Get-Content $path -Raw) -replace '(?m)^ms\.date:[^\r\n]*', 'ms.date: 01/01/2000'
            [IO.File]::WriteAllText($path, $text)
            $hash = (Get-FileHash $path).Hash

            & "$work\update-func-markdown.ps1"

            (Get-FileHash $path).Hash | Should -Be $hash
        }

        It 'normalizes existing line endings without refreshing the date' {
            $path = Join-Path $work 'docs\Functions\Test-DocComment.md'
            $text = [IO.File]::ReadAllText($path) -replace '(?m)^ms\.date:[^\r\n]*', 'ms.date: 01/01/2000'
            $expected = [regex]::Replace($text, '\r\n|\r|\n', "`r`n")
            $lf = $expected.Replace("`r`n", "`n")
            $mixed = [regex]::new("`n").Replace($lf, "`r`n", 1)

            foreach ($inputText in @($expected, $lf, $mixed)) {
                [IO.File]::WriteAllText($path, $inputText)
                & "$work\update-func-markdown.ps1"
                [IO.File]::ReadAllText($path) | Should -BeExactly $expected
            }
        }

        It 'adds a placeholder for a newly added parameter without replacing existing text' {
            $path = Join-Path $work 'docs\Functions\Test-DocPlaceholder.md'
            $source = "$work\Posh-ACME\Public\Test-DocPlaceholder.ps1"
            (Get-Content $source -Raw).Replace('param([string]$First)', 'param([string]$First, [int]$Second)') |
                Set-Content $source -Encoding utf8
            & "$work\update-func-markdown.ps1"
            $page = Import-MarkdownCommandHelp "$work\docs\Functions\Test-DocPlaceholder.md"
            ($page.Parameters | Where-Object Name -eq First).Description | Should -Match 'Fill'
            ($page.Parameters | Where-Object Name -eq Second).Description | Should -Match 'Fill'
            (Get-Content $path -Raw) |
                Should -Match "(?m)^ms\.date: $((Get-Date).ToString('MM/dd/yyyy'))\r?$"
            [IO.File]::ReadAllText($path) | Should -Not -Match '(?<!\r)\n|\r(?!\n)'
        }

        It 'retains genuinely changed comment-based descriptions without appending them repeatedly' {
            $source = "$work\Posh-ACME\Public\Test-DocComment.ps1"
            (Get-Content $source -Raw).Replace(
                'This is the first sentence. This is the second sentence.',
                'This is a different description.'
            ) | Set-Content $source -Encoding utf8
            & "$work\update-func-markdown.ps1"
            $path = "$work\docs\Functions\Test-DocComment.md"
            $first = (Import-MarkdownCommandHelp $path).Parameters |
                Where-Object Name -eq First | Select-Object -ExpandProperty Description
            & "$work\update-func-markdown.ps1"
            $second = (Import-MarkdownCommandHelp $path).Parameters |
                Where-Object Name -eq First | Select-Object -ExpandProperty Description
            $first | Should -Match 'This is a different description'
            $second | Should -BeExactly $first
        }
    }

    Context 'Generating MAML' {
        BeforeAll {
            $work = Join-Path $TestDrive 'maml'
            $null = New-Item -ItemType Directory -Path "$work\docs\Functions", "$work\Posh-ACME\en-US" -Force
            Copy-Item "$repoRoot\docs\Functions\*.md" "$work\docs\Functions"
            Copy-Item "$repoRoot\gen-maml.ps1" $work
            $mamlPath = "$work\Posh-ACME\en-US\Posh-ACME-help.xml"
            & "$work\gen-maml.ps1"
        }

        It 'places example commands and descriptions in the native MAML fields' {
            $xml = [xml](Get-Content $mamlPath -Raw)
            $examples = $xml.SelectNodes('//*[local-name()="example"]')
            $examples.Count | Should -BeGreaterThan 0
            @($examples | Where-Object {
                -not $_.SelectSingleNode('./*[local-name()="code"]').InnerText.Trim()
            }).Count | Should -Be 0
            $example = $examples | Where-Object {
                $_.SelectSingleNode('./*[local-name()="code"]').InnerText -eq 'Get-PACertificate'
            } | Select-Object -First 1
            $example.SelectSingleNode('./*[local-name()="remarks"]').InnerText |
                Should -Match 'Get cached ACME order details'
            $example.InnerText | Should -Not -Match '```'
        }

        It 'rejects unsupported examples without replacing the existing MAML file' {
            $hash = (Get-FileHash $mamlPath).Hash
            $path = "$work\docs\Functions\Get-PACertificate.md"
            $text = Get-Content $path -Raw
            $text = [regex]::new('(?m)^```powershell\s*$').Replace($text, 'not a code fence', 1)
            Set-Content $path $text -Encoding utf8
            { & "$work\gen-maml.ps1" } | Should -Throw '*Unsupported example layout*'
            (Get-FileHash $mamlPath).Hash | Should -Be $hash
        }
    }
}
