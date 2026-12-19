---
document type: cmdlet
external help file: Posh-ACME-help.xml
HelpUri: https://poshac.me/docs/v4/Functions/Get-DnsAcctLabel/
Locale: en-US
Module Name: Posh-ACME
ms.date: 12/15/2026
PlatyPS schema version: 2024-05-01
title: Get-DnsAcctLabel
---

# Get-DnsAcctLabel

## SYNOPSIS

Calculate the `dns-account-01` FQDN label for the specified account URI.

## SYNTAX

### Default (Default)

```
Get-DnsAcctLabel [-AccountUri] <String> [<CommonParameters>]
```

### __AllParameterSets

```
Get-DnsAcctLabel [-AccountUri] <string> [<CommonParameters>]
```

## ALIASES

## DESCRIPTION

Use this if you need to pre-create a CNAME delegation for a `dns-account-01` challenge or otherwise know in advance what the account specific FQDN will be.

## EXAMPLES

### Example 1:

```powershell
Get-PAAccount | Get-DnsAcctLabel
```

Get the label for the current account.

## PARAMETERS

### -AccountUri

An ACME account URI value which can be found in the `location` field of `Get-PAAccount` output.

```yaml
Type: System.String
DefaultValue: None
SupportsWildcards: false
Aliases:
- location
ParameterSets:
- Name: (All)
  Position: 0
  IsRequired: true
  ValueFromPipeline: false
  ValueFromPipelineByPropertyName: true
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

An ACME account URI value.

## OUTPUTS

### System.String

The DNS label.

## NOTES

## RELATED LINKS

- [Publish-Challenge](Publish-Challenge.md)
