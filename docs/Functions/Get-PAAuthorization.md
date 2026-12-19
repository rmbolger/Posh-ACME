---
document type: cmdlet
external help file: Posh-ACME-help.xml
HelpUri: https://poshac.me/docs/v4/Functions/Get-PAAuthorization/
Locale: en-US
Module Name: Posh-ACME
ms.date: 12/15/2026
PlatyPS schema version: 2024-05-01
title: Get-PAAuthorization
---

# Get-PAAuthorization

## SYNOPSIS

Get the authorizations associated with a particular order or set of authorization URLs.

## SYNTAX

### Default (Default)

```
Get-PAAuthorization [-AuthURLs] <String[]> [[-Account] <Object>] [<CommonParameters>]
```

### __AllParameterSets

```
Get-PAAuthorization [-AuthURLs] <string[]> [[-Account] <PAAccount>] [<CommonParameters>]
```

## ALIASES

## DESCRIPTION

Returns details such as fqdn, status, expiration, and challenges for one or more ACME authorizations.

## EXAMPLES

### Example 1: Specific Authorization

```powershell
Get-PAAuthorization https://acme.example.com/authz/1234567
```

Get the authorization for the specified URL.

### Example 2: Order Authorizations

```powershell
Get-PAOrder | Get-PAAuthorization
```

Get the authorizations for the current order on the current account.

## PARAMETERS

### -Account

An existing ACME account object such as the output from Get-PAAccount.
If no account is specified, the current account will be used.

```yaml
Type: System.Object
DefaultValue: None
SupportsWildcards: false
Aliases: []
ParameterSets:
- Name: (All)
  Position: 1
  IsRequired: false
  ValueFromPipeline: false
  ValueFromPipelineByPropertyName: false
  ValueFromRemainingArguments: false
DontShow: false
AcceptedValues: []
HelpMessage: ''
```

### -AuthURLs

One or more authorization URLs.
You can also pipe in one or more PoshACME.PAOrder objects.

```yaml
Type: System.String[]
DefaultValue: None
SupportsWildcards: false
Aliases:
- authorizations
ParameterSets:
- Name: (All)
  Position: 0
  IsRequired: true
  ValueFromPipeline: true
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

The URI of the authorization object.

### System.String[]

{{ Fill in the Description }}

## OUTPUTS

### PoshACME.PAAuthorization

An authorization object.

## NOTES

## RELATED LINKS

- [Get-PAOrder](Get-PAOrder.md)
- [New-PAOrder](New-PAOrder.md)
