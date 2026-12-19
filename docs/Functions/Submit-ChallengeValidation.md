---
document type: cmdlet
external help file: Posh-ACME-help.xml
HelpUri: https://poshac.me/docs/v4/Functions/Submit-ChallengeValidation/
Locale: en-US
Module Name: Posh-ACME
ms.date: 12/15/2026
PlatyPS schema version: 2024-05-01
title: Submit-ChallengeValidation
---

# Submit-ChallengeValidation

## SYNOPSIS

Respond to authorization challenges for an ACME order and wait for the ACME server to validate them.

## SYNTAX

### Default (Default)

```
Submit-ChallengeValidation [[-Order] <Object>] [<CommonParameters>]
```

### __AllParameterSets

```
Submit-ChallengeValidation [[-Order] <PAOrder>] [<CommonParameters>]
```

## ALIASES

## DESCRIPTION

This function encapsulates the authorization validation cycle for challenges in a given order. It takes care of publishing the challenge records according to the order's plugin configuration, notifying the ACME server to validate the records, and cleaning up the challenge records whether the validation succeeded or not.

If everything is successful, the order object will have transitioned from the `pending` state to the `ready` state which indicates it is ready for finalization using `Submit-OrderFinalize`.

## EXAMPLES

### Example 1: Current Order

```powershell
Submit-ChallengeValidation
```

Begin challenge validation on the current order.

### Example 2: Specific Order

```powershell
Get-PAOrder -Name myorder | Submit-ChallengeValidation
```

Begin challenge validation on the specified order.

## PARAMETERS

### -Order

The ACME order to perform the validations against.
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

- [New-PAOrder](New-PAOrder.md)
- [Submit-OrderFinalize](Submit-OrderFinalize.md)
