---
document type: cmdlet
external help file: Posh-ACME-help.xml
HelpUri: https://poshac.me/docs/v4/Functions/Get-PAProfile/
Locale: en-US
Module Name: Posh-ACME
ms.date: 12/15/2026
PlatyPS schema version: 2024-05-01
title: Get-PAProfile
---

# Get-PAProfile

## SYNOPSIS

Get current CA supported certificate/order profiles.

## SYNTAX

### Default (Default)

```
Get-PAProfile [[-Profile] <String>] [<CommonParameters>]
```

### __AllParameterSets

```
Get-PAProfile [[-Profile] <string>] [<CommonParameters>]
```

## ALIASES

## DESCRIPTION

ACME CAs that implement the ACME profiles extension allow for subscribers to choose from a list of supported certificate profiles when creating a new order. This function returns the currently supported profile details for the current ACME CA. The Profile name is used with the `-Profile` parameter in functions like `New-PACertificate`.

## EXAMPLES

### Example 1: All Profiles

```powershell
Get-PAProfile
```

Get all supported ACME profiles on the current server.

### Example 2: Specific Profile

```powershell
Get-PAProfile -Profile tlsserver
```

Get a specific ACME profile on the current server.

## PARAMETERS

### -Profile

The name of the desired ACME certificate profile. Returns nothing if the profile doesn't exist on this CA.

```yaml
Type: System.String
DefaultValue: None
SupportsWildcards: false
Aliases: []
ParameterSets:
- Name: (All)
  Position: 0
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

## OUTPUTS

### PoshACME.PAProfile

A profile object.

## NOTES

## RELATED LINKS

- [New-PAOrder](New-PAOrder.md)
- [New-PACertificate](New-PACertificate.md)
