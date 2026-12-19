---
document type: cmdlet
external help file: Posh-ACME-help.xml
HelpUri: https://poshac.me/docs/v4/Functions/Complete-PAOrder/
Locale: en-US
Module Name: Posh-ACME
ms.date: 12/15/2026
PlatyPS schema version: 2024-05-01
title: Complete-PAOrder
---

# Complete-PAOrder

## SYNOPSIS

Exports cert files for a completed order and adds suggested renewal window to the order.

## SYNTAX

### Default (Default)

```
Complete-PAOrder [[-Order] <Object>] [<CommonParameters>]
```

### __AllParameterSets

```
Complete-PAOrder [[-Order] <PAOrder>] [<CommonParameters>]
```

## ALIASES

## DESCRIPTION

Once an ACME order is finalized, the signed certificate and chain can be downloaded and combined with the local private key to generate the supported PEM and PFX files on disk.
This function will also calculate the renewal window based on the signed certificate's expiration date and update the order object with that info.
If the Install flag is set, this function will attempt to import the certificate into the Windows certificate store.

## EXAMPLES

### Example 1: Complete the current order

```powershell
Complete-PAOrder
```

### Example 2: Complete a specific order

```powershell
Get-PAOrder example.com | Complete-PAOrder
```

## PARAMETERS

### -Order

The order object to complete which must be associated with the currently active ACME account.

```yaml
Type: System.Object
DefaultValue: None
SupportsWildcards: false
Aliases: []
ParameterSets:
- Name: (All)
  Position: 0
  IsRequired: false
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

### PoshACME.PAOrder

An order object as returned by Get-PAOrder.

### System.Object

{{ Fill in the Description }}

## OUTPUTS

### PoshACME.PACertificate

The certificate object for the order.

## NOTES

## RELATED LINKS

- [Get-PAOrder](Get-PAOrder.md)
- [New-PAOrder](New-PAOrder.md)
