---
document type: cmdlet
external help file: Posh-ACME-help.xml
HelpUri: https://poshac.me/docs/v4/Functions/Submit-Renewal/
Locale: en-US
Module Name: Posh-ACME
ms.date: 12/15/2026
PlatyPS schema version: 2024-05-01
title: Submit-Renewal
---

# Submit-Renewal

## SYNOPSIS

Renew one or more certificates.

## SYNTAX

### Specific

```
Submit-Renewal [[-MainDomain] <String>] [[-Name] <String>] [-Force] [-NoSkipManualDns]
 [-PluginArgs <Hashtable>] [<CommonParameters>]
```

### AllOrders

```
Submit-Renewal -AllOrders [-Force] [-NoSkipManualDns] [-PluginArgs <hashtable>] [<CommonParameters>]
```

### AllAccounts

```
Submit-Renewal -AllAccounts [-Force] [-NoSkipManualDns] [-PluginArgs <hashtable>]
 [<CommonParameters>]
```

## ALIASES

## DESCRIPTION

Technically, a renewal is just a normal new certificate order using the same parameters as a previous order. This function allows you to easily request a new certificate for any existing order

This function allows you to renew one or more previously completed orders as long as the renewal window has been reached and plugin configuration exists to automate the challenge validation. It will also pick up and attempt to continue pending or previously failed orders. You can choose to renew a specific order, set of orders, all orders for the current account, or all orders for all accounts.

A PACertificate object is returned for every successfully renewed order.

## EXAMPLES

### Example 1: Renew Current

```powershell
Submit-Renewal
```

Renew the current order on the current account.

### Example 2: Force Specific Order

```powershell
Submit-Renewal example.com -Force
```

Renew the specified order on the current account even if it hasn't reached its suggested renewal window.

### Example 3: All Orders

```powershell
Submit-Renewal -AllOrders
```

Renew all valid orders on the current account that have reached their suggested renewal window.

### Example 4: All Orders on All Accounts

```powershell
Submit-Renewal -AllAccounts
```

Renew all valid orders on all valid accounts that have reached their suggested renewal window.

### Example 5: Update PluginArgs

```powershell
$pArgs = @{ (Read-Host 'FakeDNS API Token' -AsSecureString) }
Submit-Renewal -PluginArgs $pArgs
```

Renew the current order using updated plugin args that will also be saved for subsequent renewals.

## PARAMETERS

### -AllAccounts

If specified, renew all valid orders on all valid accounts in this profile.
Orders that have not reached the renewal window will be skipped unless -Force is used.

```yaml
Type: System.Management.Automation.SwitchParameter
DefaultValue: False
SupportsWildcards: false
Aliases: []
ParameterSets:
- Name: AllAccounts
  Position: Named
  IsRequired: true
  ValueFromPipeline: false
  ValueFromPipelineByPropertyName: false
  ValueFromRemainingArguments: false
DontShow: false
AcceptedValues: []
HelpMessage: ''
```

### -AllOrders

If specified, renew all valid orders on the current account.
Orders that have not reached the renewal window will be skipped unless -Force is used.

```yaml
Type: System.Management.Automation.SwitchParameter
DefaultValue: False
SupportsWildcards: false
Aliases: []
ParameterSets:
- Name: AllOrders
  Position: Named
  IsRequired: true
  ValueFromPipeline: false
  ValueFromPipelineByPropertyName: false
  ValueFromRemainingArguments: false
DontShow: false
AcceptedValues: []
HelpMessage: ''
```

### -Force

If specified, an order that hasn't reached its renewal window will not throw an error and will not be skipped when using either of the -All parameters.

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

### -MainDomain

The primary domain associated with an order.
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
  Position: 1
  IsRequired: false
  ValueFromPipeline: false
  ValueFromPipelineByPropertyName: true
  ValueFromRemainingArguments: false
DontShow: false
AcceptedValues: []
HelpMessage: ''
```

### -NoSkipManualDns

If specified, orders that utilize the Manual DNS plugin will not be skipped and user interaction may be required to complete the process.
Otherwise, orders that utilize the Manual DNS plugin will be skipped.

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

### -PluginArgs

A hashtable containing an updated set of plugin arguments to use with the renewal.
So if a plugin has a `MyText` string and `MyNumber` integer parameter, you could specify them as `@{MyText='text';MyNumber=1234}`.

```yaml
Type: System.Collections.Hashtable
DefaultValue: None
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

### PoshACME.PACertificate

A certificate object.

## NOTES

Certificate objects are only returned for orders that were actually renewed successfully. Any orders that have not reached the suggested renewal window are skipped unless `-Force` is specified.

## RELATED LINKS

- [New-PACertificate](New-PACertificate.md)
- [Get-PAOrder](Get-PAOrder.md)
