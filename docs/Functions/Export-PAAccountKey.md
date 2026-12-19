---
document type: cmdlet
external help file: Posh-ACME-help.xml
HelpUri: https://poshac.me/docs/v4/Functions/Export-PAAccountKey/
Locale: en-US
Module Name: Posh-ACME
ms.date: 12/15/2026
PlatyPS schema version: 2024-05-01
title: Export-PAAccountKey
---

# Export-PAAccountKey

## SYNOPSIS

Export an ACME account private key.

## SYNTAX

### Default (Default)

```
Export-PAAccountKey [[-ID] <String>] -OutputFile <String> [-Force] [-LegacyFormat] [-WhatIf]
 [-Confirm] [<CommonParameters>]
```

### __AllParameterSets

```
Export-PAAccountKey [[-ID] <string>] -OutputFile <string> [-Force] [-LegacyFormat] [-WhatIf]
 [-Confirm] [<CommonParameters>]
```

## ALIASES

## DESCRIPTION

The account key is saved as an unencrypted Base64 encoded PEM file in PKCS#8 format by default. Use `-LegacyFormat` to export RSA keys in PKCS#1 format or EC keys in SEC1 format instead.

ML-DSA keys are exported as seed-only PKCS#8. Expanded-only ML-DSA keys cannot be imported because their seed cannot be recovered.

## EXAMPLES

### Example 1: Export the current account key

```powershell
Export-PAAccountKey -OutputFile .\mykey.pem
```

Exports the current ACME account's key to the specified file.

### Example 2: Export the specified account key

```powershell
Export-PAAccountKey 12345 -OutputFile .\mykey.pem -Force
```

Exports the specified ACME account's key to the specified file and overwrites it if necessary.

### Example 3: Backup account keys to the desktop

```powershell
$fldr = Join-Path ([Environment]::GetFolderPath('Desktop')) 'AcmeAccountKeys'
New-Item -ItemType Directory -Force -Path $fldr | Out-Null
Get-PAAccount -List | %{
    Export-PAAccountKey $_.ID -OutputFile "$fldr\$($_.ID).key" -Force
}
```

Backup all account keys for this ACME server to a folder on the desktop.

## PARAMETERS

### -Confirm

Prompts you for confirmation before running the cmdlet.

```yaml
Type: System.Management.Automation.SwitchParameter
DefaultValue: None
SupportsWildcards: false
Aliases:
- cf
ParameterSets:
- Name: (All)
  Position: Named
  IsRequired: false
  ValueFromPipeline: false
  ValueFromPipelineByPropertyName: false
  ValueFromRemainingArguments: false
DontShow: false
AcceptedValues: []
HelpMessage: ''
```

### -Force

If specified and the output file already exists, it will be overwritten.
Without the switch, a confirmation prompt will be presented.

```yaml
Type: System.Management.Automation.SwitchParameter
DefaultValue: False
SupportsWildcards: false
Aliases: []
ParameterSets:
- Name: (All)
  Position: Named
  IsRequired: false
  ValueFromPipeline: false
  ValueFromPipelineByPropertyName: false
  ValueFromRemainingArguments: false
DontShow: false
AcceptedValues: []
HelpMessage: ''
```

### -ID

The ACME account ID value.

```yaml
Type: System.String
DefaultValue: None
SupportsWildcards: false
Aliases:
- Name
ParameterSets:
- Name: (All)
  Position: 0
  IsRequired: false
  ValueFromPipeline: false
  ValueFromPipelineByPropertyName: false
  ValueFromRemainingArguments: false
DontShow: false
AcceptedValues: []
HelpMessage: ''
```

### -LegacyFormat

Export the key in an algorithm-specific format: PKCS#1 for RSA keys or SEC1 for EC keys, rather than PKCS#8.
For ML-DSA, warns and exports PKCS#8 instead.

```yaml
Type: System.Management.Automation.SwitchParameter
DefaultValue: False
SupportsWildcards: false
Aliases: []
ParameterSets:
- Name: (All)
  Position: Named
  IsRequired: false
  ValueFromPipeline: false
  ValueFromPipelineByPropertyName: false
  ValueFromRemainingArguments: false
DontShow: false
AcceptedValues: []
HelpMessage: ''
```

### -OutputFile

The path to the file to write the key data to.

```yaml
Type: System.String
DefaultValue: None
SupportsWildcards: false
Aliases: []
ParameterSets:
- Name: (All)
  Position: Named
  IsRequired: true
  ValueFromPipeline: false
  ValueFromPipelineByPropertyName: false
  ValueFromRemainingArguments: false
DontShow: false
AcceptedValues: []
HelpMessage: ''
```

### -WhatIf

Shows what would happen if the cmdlet runs.
The cmdlet is not run.

```yaml
Type: System.Management.Automation.SwitchParameter
DefaultValue: None
SupportsWildcards: false
Aliases:
- wi
ParameterSets:
- Name: (All)
  Position: Named
  IsRequired: false
  ValueFromPipeline: false
  ValueFromPipelineByPropertyName: false
  ValueFromRemainingArguments: false
DontShow: false
AcceptedValues: []
HelpMessage: ''
```

### CommonParameters

This cmdlet supports the common parameters: -Debug, -ErrorAction, -ErrorVariable,
-InformationAction, -InformationVariable, -OutBuffer, -OutVariable, -PipelineVariable,
-ProgressAction, -Verbose, -WarningAction, and -WarningVariable. For more information, see
[about_CommonParameters](https://go.microsoft.com/fwlink/?LinkID=113216).

## INPUTS

## OUTPUTS

## NOTES

## RELATED LINKS

- [Get-PAAccount](Get-PAAccount.md)
