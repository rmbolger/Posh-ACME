---
document type: cmdlet
external help file: Posh-ACME-help.xml
HelpUri: https://poshac.me/docs/v4/Functions/Get-PAPluginArgs/
Locale: en-US
Module Name: Posh-ACME
ms.date: 12/15/2026
PlatyPS schema version: 2024-05-01
title: Get-PAPluginArgs
---

# Get-PAPluginArgs

## SYNOPSIS

Retrieve the plugin args for the current or specified order.

## SYNTAX

### Default (Default)

```
Get-PAPluginArgs [[-MainDomain] <String>] [-Name <String>] [<CommonParameters>]
```

### __AllParameterSets

```
Get-PAPluginArgs [[-MainDomain] <string>] [-Name <string>] [<CommonParameters>]
```

## ALIASES

## DESCRIPTION

An easy way to recall the plugin args used for a given order.

## EXAMPLES

### Example 1: Current Order Args

```powershell
Get-PAPluginArgs
```

Retrieve the plugin args for the current order.

### Example 2: Specific Order Args

```powershell
Get-PAOrder -Name myorder | Get-PAPluginArgs
```

Retrieve the plugin args for the specified order.

## PARAMETERS

### -MainDomain

The primary domain for the order.
For a SAN order, this was the first domain in the list when creating the order.

```yaml
Type: System.String
DefaultValue: None
SupportsWildcards: false
Aliases: []
ParameterSets:
- Name: (All)
  Position: 0
  IsRequired: false
  ValueFromPipeline: true
  ValueFromPipelineByPropertyName: true
  ValueFromRemainingArguments: false
DontShow: false
AcceptedValues: []
HelpMessage: ''
```

### -Name

The name of the ACME order.
This can be useful to distinguish between two orders that have the same MainDomain.

```yaml
Type: System.String
DefaultValue: None
SupportsWildcards: false
Aliases: []
ParameterSets:
- Name: (All)
  Position: Named
  IsRequired: false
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

{{ Fill in the Description }}

## OUTPUTS

### System.Collections.Hashtable

A hashtable containing saved plugin parameters.

## NOTES

## RELATED LINKS

- [Get-PAOrder](Get-PAOrder.md)
