---
document type: cmdlet
external help file: Posh-ACME-help.xml
HelpUri: https://poshac.me/docs/v4/Functions/Get-PACertificate/
Locale: en-US
Module Name: Posh-ACME
ms.date: 12/15/2026
PlatyPS schema version: 2024-05-01
title: Get-PACertificate
---

# Get-PACertificate

## SYNOPSIS

Get ACME certificate details.

## SYNTAX

### Specific

```
Get-PACertificate [[-MainDomain] <String>] [-Name <String>] [<CommonParameters>]
```

### List

```
Get-PACertificate -List [<CommonParameters>]
```

## ALIASES

## DESCRIPTION

Returns details such as Thumbprint, Subject, Validity, SANs, and file locations for one or more ACME certificates previously created.

The `IsMTC` property identifies Merkle Tree certificates by their signature algorithm. It does not verify the certificate's proof. Use `Get-PACertificate | Format-List` to see all properties.

## EXAMPLES

### Example 1: Current Certificate

```powershell
Get-PACertificate
```

Get cached ACME order details for the currently selected order.

### Example 2: Specific Certificate

```powershell
Get-PACertificate example.com
```

Get cached ACME order details for the specified domain.

### Example 3: All Certificates

```powershell
Get-PACertificate -List
```

Get all cached ACME order details.

## PARAMETERS

### -List

If specified, the details for all completed certificates will be returned for the current account.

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

The primary domain associated with the certificate.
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

## RELATED LINKS

- [New-PACertificate](New-PACertificate.md)
