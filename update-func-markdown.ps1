#Requires -Modules Microsoft.PowerShell.PlatyPS

[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
$docsPath = Join-Path $PSScriptRoot 'docs\Functions'
$modulePath = Join-Path $PSScriptRoot 'Posh-ACME\Posh-ACME.psd1'
$stagingPath = Join-Path ([IO.Path]::GetTempPath()) "Posh-ACME-docs-$([guid]::NewGuid().ToString('N'))"

function Remove-HelpDate {
    param([string]$Content)

    $header = [regex]::Match($Content, '\A---\r?\n(?s:.*?)\r?\n---(?=\r?\n|\z)')
    if (-not $header.Success) {
        throw 'Markdown help is missing its metadata header.'
    }
    $withoutDate = $header.Value -replace '(?im)^ms\.date:[^\r\n]*\r?\n', ''
    $withoutDate + $Content.Substring($header.Length)
}

# Discover exported functions from the working tree, including functions without a Markdown file yet.
$module = Import-Module $modulePath -Force -PassThru
$commands = @($module.ExportedFunctions.Values)
if (-not $commands.Count) {
    throw 'No exported Posh-ACME functions were found.'
}

# Do not delete obsolete pages automatically; they may still contain useful authored content.
foreach ($file in Get-ChildItem -LiteralPath $docsPath -Filter '*.md' -File) {
    if ($file.BaseName -notin $commands.Name) {
        Write-Warning "No exported function found for $($file.Name); the file was not updated."
    }
}

$null = New-Item -ItemType Directory -Path $stagingPath
try {
    foreach ($command in $commands) {
        $docPath = Join-Path $docsPath "$($command.Name).md"
        if (Test-Path -LiteralPath $docPath) {
            $original = Import-MarkdownCommandHelp -LiteralPath $docPath
            $errors = @($original.Diagnostics.Messages | Where-Object Severity -eq 'Error')
            if ($errors.Count) {
                throw "Invalid help file ${docPath}: $($errors.Identifier -join ', ')"
            }

            # Update in memory so we can correct PlatyPS's description merging before export.
            $commandHelp = New-CommandHelp -CommandInfo $command
            $sourceHelp = $command.ScriptBlock.Ast.GetHelpContent()
            $updated = Update-CommandHelp -LiteralPath $docPath

            foreach ($parameter in $updated.Parameters) {
                $oldParameter = $original.Parameters | Where-Object Name -eq $parameter.Name
                if (-not $oldParameter) {
                    continue
                }

                # External MAML is derived from these Markdown files and may be stale or reflowed.
                # Keep the authored Markdown unless the function has its own parameter help.
                $hasSourceDescription = $sourceHelp -and -not $sourceHelp.MamlHelpFile -and
                    $parameter.Name -in $sourceHelp.Parameters.Keys
                if (-not $hasSourceDescription) {
                    $parameter.Description = $oldParameter.Description
                    continue
                }

                # PlatyPS can append a source description that is already in the Markdown.
                # Compare normalized text because Get-Help can reflow it or change line endings.
                $cmdParameter = $commandHelp.Parameters | Where-Object Name -eq $parameter.Name
                if (-not $cmdParameter -or -not $oldParameter.Description -or -not $cmdParameter.Description) {
                    continue
                }

                $oldDescription = $oldParameter.Description.Replace("`r", '')
                $cmdDescription = $cmdParameter.Description.Replace("`r", '')
                $newDescription = $parameter.Description.Replace("`r", '')
                $oldComparable = ($oldDescription -replace '\s+', ' ').Trim()
                $cmdComparable = ($cmdDescription -replace '\s+', ' ').Trim()
                $alreadyPresent = [string]::Equals($oldComparable, $cmdComparable, [StringComparison]::OrdinalIgnoreCase) -or
                    $oldComparable.EndsWith(" $cmdComparable", [StringComparison]::OrdinalIgnoreCase)
                # Undo only the duplicate append; retain genuinely new source descriptions.
                if ($alreadyPresent -and
                    [string]::Equals($newDescription, "$oldDescription`n$cmdDescription", [StringComparison]::OrdinalIgnoreCase)) {
                    $parameter.Description = $oldParameter.Description
                }
            }

            $null = Export-MarkdownCommandHelp -CommandHelp $updated -OutputFolder $stagingPath
        } else {
            # New pages need the same external-help and online-help metadata as existing pages.
            $metadata = @{ 'external help file' = 'Posh-ACME-help.xml' }
            $null = New-MarkdownCommandHelp -CommandInfo $command -OutputFolder $stagingPath `
                -Locale en-US -HelpUri "https://poshac.me/docs/v4/Functions/$($command.Name)/" `
                -Metadata $metadata
        }

        # PlatyPS writes into a module-named subdirectory.
        $generatedPath = Join-Path $stagingPath "Posh-ACME\$($command.Name).md"
        if (-not (Test-Path -LiteralPath $generatedPath -PathType Leaf)) {
            throw "PlatyPS did not generate $generatedPath."
        }

        # PlatyPS can mix CRLF and LF in the same file. Normalize both versions before
        # comparing them so line endings alone don't refresh the date.
        $generatedText = [regex]::Replace([IO.File]::ReadAllText($generatedPath), '\r\n|\r|\n', "`r`n")
        if (Test-Path -LiteralPath $docPath) {
            $originalText = [regex]::Replace([IO.File]::ReadAllText($docPath), '\r\n|\r|\n', "`r`n")
            if ((Remove-HelpDate $originalText) -ceq (Remove-HelpDate $generatedText)) {
                $generatedText = $originalText
            }
        }
        [IO.File]::WriteAllText($generatedPath, $generatedText, [Text.UTF8Encoding]::new($false))

        # Validate each normalized staged page before copying.
        $generated = Import-MarkdownCommandHelp -LiteralPath $generatedPath
        $errors = @($generated.Diagnostics.Messages | Where-Object Severity -eq 'Error')
        if ($errors.Count) {
            throw "Invalid generated help for $($command.Name): $($errors.Identifier -join ', ')"
        }
    }

    # Wait until every page has been generated and validated before replacing repository files.
    foreach ($command in $commands) {
        $generatedPath = Join-Path $stagingPath "Posh-ACME\$($command.Name).md"
        Copy-Item -LiteralPath $generatedPath -Destination (Join-Path $docsPath "$($command.Name).md") -Force
    }
} finally {
    if (Test-Path -LiteralPath $stagingPath) {
        $resolvedStagingPath = (Resolve-Path -LiteralPath $stagingPath).ProviderPath
        Remove-Item -LiteralPath $resolvedStagingPath -Recurse -Force
    }
}
