---
document type: cmdlet
external help file: Posh-ACME-help.xml
HelpUri: https://poshac.me/docs/v4/Functions/New-PAAuthorization/
Locale: en-US
Module Name: Posh-ACME
ms.date: 12/15/2026
PlatyPS schema version: 2024-05-01
title: New-PAAuthorization
---

# New-PAAuthorization

## SYNOPSIS

Create a pre-authorization for an ACME identifier.

## SYNTAX

### Default (Default)

```
New-PAAuthorization [-Domain] <String[]> [[-Account] <Object>] [<CommonParameters>]
```

### __AllParameterSets

```
New-PAAuthorization [-Domain] <string[]> [[-Account] <PAAccount>] [<CommonParameters>]
```

## ALIASES

## DESCRIPTION

Instead of creating an ACME order object and satisfying the associated authorization challenges on demand, users may choose to pre-authorize one or more identifiers in advance.
When a user later creates an order with pre-authorized identifiers, it will be immediately ready to finalize.

NOTE: Not all ACME servers support pre-authorization.
The authorizations created this way also expire the same way they do when associated directly with an order.

## EXAMPLES

### Example 1: Auth for Current Account

```powershell
$auth = New-PAAuthorization example.com
```

Create a new authorization for the specified domain using the current account.

### Example 2: Auths for Specific Account

```powershell
$auths = 'example.com','www.example.com' | New-PAAuthorization -Account (Get-PAAccount 123)
```

Create new authorizations for the specified domains using the specified account.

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

### -Domain

One or more ACME identifiers (usually domain names).

```yaml
Type: System.String[]
DefaultValue: None
SupportsWildcards: false
Aliases: []
ParameterSets:
- Name: (All)
  Position: 0
  IsRequired: true
  ValueFromPipeline: true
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

The domain or IP address identifier to authorize.

### System.String[]

{{ Fill in the Description }}

## OUTPUTS

### PoshACME.PAAuthorization

An authorization object.

## NOTES

## RELATED LINKS

- [Get-PAAuthorization](Get-PAAuthorization.md)
- [New-PAOrder](New-PAOrder.md)
