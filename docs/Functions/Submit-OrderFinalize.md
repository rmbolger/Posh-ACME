---
document type: cmdlet
external help file: Posh-ACME-help.xml
HelpUri: https://poshac.me/docs/v4/Functions/Submit-OrderFinalize/
Locale: en-US
Module Name: Posh-ACME
ms.date: 12/15/2026
PlatyPS schema version: 2024-05-01
title: Submit-OrderFinalize
---

# Submit-OrderFinalize

## SYNOPSIS

Finalize a certificate order

## SYNTAX

### Default (Default)

```
Submit-OrderFinalize [[-Order] <Object>] [<CommonParameters>]
```

### __AllParameterSets

```
Submit-OrderFinalize [[-Order] <PAOrder>] [<CommonParameters>]
```

## ALIASES

## DESCRIPTION

An ACME order that has reached the `ready` state is ready to be finalized which involves sending the certificate request to the ACME server so it can sign the certificate and transition the order into the `valid` state.

## EXAMPLES

### Example 1: Current Order

```powershell
Submit-OrderFinalize
```

Finalize the current order.

### Example 2: Specific Order

```powershell
Get-PAOrder example.com | Submit-OrderFinalize
```

Finalize the specified order.

## PARAMETERS

### -Order

The ACME order to finalize.
The order object must be associated with the currently active ACME account.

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

An order object.

### System.Object

{{ Fill in the Description }}

## OUTPUTS

## NOTES

## RELATED LINKS

- [Get-PAOrder](Get-PAOrder.md)
- [Submit-ChallengeValidation](Submit-ChallengeValidation.md)
