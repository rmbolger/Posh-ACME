---
document type: cmdlet
external help file: Posh-ACME-help.xml
HelpUri: https://poshac.me/docs/v4/Functions/Revoke-PAAuthorization/
Locale: en-US
Module Name: Posh-ACME
ms.date: 12/15/2026
PlatyPS schema version: 2024-05-01
title: Revoke-PAAuthorization
---

# Revoke-PAAuthorization

## SYNOPSIS

Revoke the authorization associated with an ACME identifier.

## SYNTAX

### Default (Default)

```
Revoke-PAAuthorization [-AuthURLs] <String[]> [[-Account] <Object>] [-Force] [-WhatIf] [-Confirm]
 [<CommonParameters>]
```

### __AllParameterSets

```
Revoke-PAAuthorization [-AuthURLs] <string[]> [[-Account] <PAAccount>] [-Force] [-WhatIf] [-Confirm]
 [<CommonParameters>]
```

## ALIASES

## DESCRIPTION

Many ACME server implementations cache successful authorizations for a certain amount of time to avoid requiring an account to re-authorize identifiers for additional orders submitted during the cache window. This can make testing authorization challenges in a client more cumbersome by having to create new orders with uncached identifiers.

This function allows you to revoke those cached authorizations so that subsequent orders will go through the full challenge validation process.

## EXAMPLES

### Example 1: Revoke an Authorization

```powershell
Revoke-PAAuthorization https://acme.example.com/authz/1234567
```

Revoke the authorization for the specified URL using the current account.

### Example 2: Revoke Order Authorizations

```powershell
Get-PAOrder | Revoke-PAAuthorization -Force
```

Revoke all authorizations for the current order on the current account without confirmation prompts.

### Example 3: Revoke All Order Authorizations

```powershell
Get-PAOrder -List | Revoke-PAAuthorizations
```

Revoke all authorizations for all orders on the current account.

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

If specified, no confirmation prompts will be presented.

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

### System.String

The URI of the authorization object.

### System.String[]

{{ Fill in the Description }}

## OUTPUTS

## NOTES

## RELATED LINKS

- [Get-PAAuthorization](Get-PAAuthorization.md)
- [Get-PAOrder](Get-PAOrder.md)
