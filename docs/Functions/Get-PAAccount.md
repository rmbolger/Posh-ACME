---
document type: cmdlet
external help file: Posh-ACME-help.xml
HelpUri: https://poshac.me/docs/v4/Functions/Get-PAAccount/
Locale: en-US
Module Name: Posh-ACME
ms.date: 12/15/2026
PlatyPS schema version: 2024-05-01
title: Get-PAAccount
---

# Get-PAAccount

## SYNOPSIS

Get ACME account details.

## SYNTAX

### Specific

```
Get-PAAccount [[-ID] <String>] [-Refresh] [-ExtraParams <Object>] [<CommonParameters>]
```

### List

```
Get-PAAccount -List [-Status <string>] [-Contact <string[]>] [-KeyLength <string[]>] [-Refresh]
 [-ExtraParams <Object>] [<CommonParameters>]
```

## ALIASES

## DESCRIPTION

Returns details such as Email, key length, and status for one or more ACME accounts previously created.

## EXAMPLES

### Example 1: Current Account

```powershell
Get-PAAccount
```

Get cached ACME account details for the currently selected account.

### Example 2: Specific Account

```powershell
Get-PAAccount -ID 1234567
```

Get cached ACME account details for the specified account ID.

### Example 3: All Accounts

```powershell
Get-PAAccount -List
```

Get all cached ACME account details.

### Example 4: Filter on Contact

```powershell
Get-PAAccount -List -Contact 'user1@example.com'
```

Get cached ACME account details for all accounts that have user1@example.com as the only contact.

## PARAMETERS

### -Contact

One or more email addresses to filter the list of accounts with.
Returned accounts must match exactly (not including the order).

```yaml
Type: System.String[]
DefaultValue: None
SupportsWildcards: false
Aliases: []
ParameterSets:
- Name: List
  Position: Named
  IsRequired: false
  ValueFromPipeline: false
  ValueFromPipelineByPropertyName: false
  ValueFromRemainingArguments: false
DontShow: false
AcceptedValues: []
HelpMessage: ''
```

### -ExtraParams

This parameter can be ignored and is only used to prevent errors when splatting with more parameters than this function supports.

```yaml
Type: System.Object
DefaultValue: None
SupportsWildcards: false
Aliases: []
ParameterSets:
- Name: (All)
  Position: Named
  IsRequired: false
  ValueFromPipeline: false
  ValueFromPipelineByPropertyName: false
  ValueFromRemainingArguments: true
DontShow: false
AcceptedValues: []
HelpMessage: ''
```

### -ID

The account id value as returned by the ACME server.
'Name' is also an alias for this parameter.

```yaml
Type: System.String
DefaultValue: None
SupportsWildcards: false
Aliases:
- Name
ParameterSets:
- Name: Specific
  Position: 0
  IsRequired: false
  ValueFromPipeline: true
  ValueFromPipelineByPropertyName: true
  ValueFromRemainingArguments: false
DontShow: false
AcceptedValues: []
HelpMessage: ''
```

### -KeyLength

The type and size of private key to filter the list of accounts with.
For RSA keys, specify a number between 2048-4096 (divisible by 128).
For ECC keys, specify either 'ec-256' or 'ec-384'.
For ML-DSA keys, specify 'ml-dsa-44', 'ml-dsa-65', or 'ml-dsa-87'.

```yaml
Type: System.String[]
DefaultValue: None
SupportsWildcards: false
Aliases:
- AccountKeyLength
ParameterSets:
- Name: List
  Position: Named
  IsRequired: false
  ValueFromPipeline: false
  ValueFromPipelineByPropertyName: false
  ValueFromRemainingArguments: false
DontShow: false
AcceptedValues: []
HelpMessage: ''
```

### -List

If specified, the details for all accounts will be returned.

```yaml
Type: System.Management.Automation.SwitchParameter
DefaultValue: False
SupportsWildcards: false
Aliases: []
ParameterSets:
- Name: List
  Position: Named
  IsRequired: true
  ValueFromPipeline: false
  ValueFromPipelineByPropertyName: false
  ValueFromRemainingArguments: false
DontShow: false
AcceptedValues: []
HelpMessage: ''
```

### -Refresh

If specified, any account details returned will be freshly queried from the ACME server (excluding deactivated accounts).
Otherwise, cached details will be returned.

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

### -Status

A Status string to filter the list of accounts with.

```yaml
Type: System.String
DefaultValue: None
SupportsWildcards: false
Aliases: []
ParameterSets:
- Name: List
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

### System.String

{{ Fill in the Description }}

## OUTPUTS

### PoshACME.PAAccount

An account object.

## NOTES

## RELATED LINKS

- [Set-PAAccount](Set-PAAccount.md)
- [New-PAAccount](New-PAAccount.md)
