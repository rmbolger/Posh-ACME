---
document type: cmdlet
external help file: Posh-ACME-help.xml
HelpUri: https://poshac.me/docs/v4/Functions/Get-PAOrder/
Locale: en-US
Module Name: Posh-ACME
ms.date: 12/15/2026
PlatyPS schema version: 2024-05-01
title: Get-PAOrder
---

# Get-PAOrder

## SYNOPSIS

Get ACME order details.

## SYNTAX

### Specific

```
Get-PAOrder [[-MainDomain] <String>] [-Name <String>] [-Refresh] [<CommonParameters>]
```

### List

```
Get-PAOrder -List [-Refresh] [<CommonParameters>]
```

## ALIASES

## DESCRIPTION

Returns details such as Domains, key length, expiration, and status for one or more ACME orders previously created.

## EXAMPLES

### Example 1: Current Order

```powershell
Get-PAOrder
```

Get cached ACME order details for the currently selected order.

### Example 2: Specific Order

```powershell
Get-PAOrder example.com
```

Get cached ACME order details for the specified domain.

### Example 3: All Orders

```powershell
Get-PAOrder -List
```

Get all cached ACME order details.

### Example 4: Refresh Order Status

```powershell
Get-PAOrder -Refresh
```

Get fresh ACME order details for the currently selected order.

## PARAMETERS

### -List

If specified, the details for all orders will be returned.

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

### -MainDomain

The primary domain associated with the order.
This is the domain that goes in the certificate's subject.

```yaml
Type: System.String
DefaultValue: None
SupportsWildcards: false
Aliases: []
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

### -Name

The name of the ACME order.
This can be useful to distinguish between two orders that have the same MainDomain.

```yaml
Type: System.String
DefaultValue: None
SupportsWildcards: false
Aliases: []
ParameterSets:
- Name: Specific
  Position: Named
  IsRequired: false
  ValueFromPipeline: false
  ValueFromPipelineByPropertyName: true
  ValueFromRemainingArguments: false
DontShow: false
AcceptedValues: []
HelpMessage: ''
```

### -Refresh

If specified, any order details returned will be freshly queried from the ACME server.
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

### CommonParameters

This cmdlet supports the common parameters: -Debug, -ErrorAction, -ErrorVariable,
-InformationAction, -InformationVariable, -OutBuffer, -OutVariable, -PipelineVariable,
-ProgressAction, -Verbose, -WarningAction, and -WarningVariable. For more information, see
[about_CommonParameters](https://go.microsoft.com/fwlink/?LinkID=113216).

## INPUTS

### System.String

{{ Fill in the Description }}

## OUTPUTS

### PoshACME.PAOrder

An order object.

## NOTES

## RELATED LINKS

- [Set-PAOrder](Set-PAOrder.md)
- [New-PAOrder](New-PAOrder.md)
