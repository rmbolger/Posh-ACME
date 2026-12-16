#Requires -Modules Microsoft.PowerShell.PlatyPS

[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
$docsPath = Join-Path $PSScriptRoot 'docs\Functions'
$mamlPath = Join-Path $PSScriptRoot 'Posh-ACME\en-US\Posh-ACME-help.xml'
$stagingPath = Join-Path ([IO.Path]::GetTempPath()) "Posh-ACME-maml-$([guid]::NewGuid().ToString('N'))"
$helpFiles = @(Get-ChildItem -LiteralPath $docsPath -Filter '*.md' -File)
if (-not $helpFiles.Count) {
    throw "No Markdown help files found in $docsPath."
}

# Validate the Markdown before generating or replacing the existing help file.
$help = @($helpFiles | Import-MarkdownCommandHelp -LiteralPath { $_.FullName })
foreach ($item in $help) {
    $errors = @($item.Diagnostics.Messages | Where-Object Severity -eq 'Error')
    if ($errors.Count) {
        throw "Invalid help for $($item.Title): $($errors.Identifier -join ', ')"
    }
}

$null = New-Item -ItemType Directory -Path $stagingPath
try {
    $null = $help | Export-MamlCommandHelp -OutputFolder $stagingPath
    # PlatyPS writes the help file into a module-named subdirectory.
    $generatedPath = Join-Path $stagingPath 'Posh-ACME\Posh-ACME-help.xml'
    if (-not (Test-Path -LiteralPath $generatedPath -PathType Leaf)) {
        throw "PlatyPS did not generate $generatedPath."
    }

    $xml = [xml](Get-Content -LiteralPath $generatedPath -Raw)
    $ns = [Xml.XmlNamespaceManager]::new($xml.NameTable)
    $ns.AddNamespace('command', 'http://schemas.microsoft.com/maml/dev/command/2004/10')
    $ns.AddNamespace('maml', 'http://schemas.microsoft.com/maml/2004/10')
    $ns.AddNamespace('dev', 'http://schemas.microsoft.com/maml/dev/2004/10')
    $commands = @{}
    foreach ($node in $xml.DocumentElement.SelectNodes('command:command', $ns)) {
        $name = $node.SelectSingleNode('command:details/command:name', $ns).InnerText
        $commands[$name] = $node
    }

    # PlatyPS puts example Markdown in the MAML introduction and leaves the code field
    # empty. Move the code and description into native fields for Get-Help consumers.
    # See https://github.com/PowerShell/platyPS/issues/799 and
    # https://github.com/PowerShell/platyPS/issues/792.
    foreach ($item in $help) {
        if (-not $commands.ContainsKey($item.Title)) {
            throw "No MAML command found for $($item.Title)."
        }
        $examples = @($commands[$item.Title].SelectNodes('command:examples/command:example', $ns))
        if ($examples.Count -ne $item.Examples.Count) {
            throw "Example count mismatch for $($item.Title)."
        }

        for ($i = 0; $i -lt $examples.Count; $i++) {
            $text = $item.Examples[$i].Remarks
            # Our supported layout is one leading fenced code block and optional prose.
            # Reject other layouts rather than silently losing or misrepresenting content.
            $pattern = '(?s)\A\s*```[^\r\n]*\r?\n(?<code>.*?)\r?\n```[ \t]*(?:\r?\n|\z)(?<remarks>.*)\z'
            $match = [regex]::Match($text, $pattern)
            if (-not $match.Success -or $match.Groups['remarks'].Value -match '(?m)^\s*```') {
                throw "Unsupported example layout in $($item.Title), example $($i + 1). Expected one leading fenced code block."
            }

            $example = $examples[$i]
            $introduction = $example.SelectSingleNode('maml:introduction', $ns)
            if ($introduction) {
                $null = $example.RemoveChild($introduction)
            }
            $code = $example.SelectSingleNode('dev:code', $ns)
            $remarks = $example.SelectSingleNode('dev:remarks', $ns)
            if (-not $code -or -not $remarks) {
                throw "Missing MAML example elements for $($item.Title), example $($i + 1)."
            }
            $code.InnerText = $match.Groups['code'].Value
            $remarks.RemoveAll()
            $description = $match.Groups['remarks'].Value.Trim()
            if ($description) {
                foreach ($paragraph in ($description -split '\r?\n[ \t]*\r?\n')) {
                    # Preserve the blank line between examples in formatted Get-Help output.
                    $para = $xml.CreateElement('maml', 'para', $ns.LookupNamespace('maml'))
                    $para.InnerText = $paragraph
                    $null = $remarks.AppendChild($para)
                }
            }
            $para = $xml.CreateElement('maml', 'para', $ns.LookupNamespace('maml'))
            $null = $remarks.AppendChild($para)
        }
    }

    # Finish processing in the staging directory so errors leave the existing MAML intact.
    $settings = [Xml.XmlWriterSettings]::new()
    $settings.Indent = $true
    $settings.Encoding = [Text.UTF8Encoding]::new($false)
    $writer = [Xml.XmlWriter]::Create($generatedPath, $settings)
    try { $xml.Save($writer) } finally { $writer.Dispose() }
    Copy-Item -LiteralPath $generatedPath -Destination $mamlPath -Force
} finally {
    if (Test-Path -LiteralPath $stagingPath) {
        $resolvedStagingPath = (Resolve-Path -LiteralPath $stagingPath).ProviderPath
        Remove-Item -LiteralPath $resolvedStagingPath -Recurse -Force
    }
}
