---
document type: cmdlet
external help file: Posh-ACME-help.xml
HelpUri: https://poshac.me/docs/v4/Functions/Install-PACertificate/
Locale: en-US
Module Name: Posh-ACME
ms.date: 12/15/2026
PlatyPS schema version: 2024-05-01
title: Install-PACertificate
---

# Install-PACertificate

## SYNOPSIS

Install a Posh-ACME certificate into a Windows certificate store.

## SYNTAX

### Default (Default)

```
Install-PACertificate [[-PACertificate] <Object>] [[-StoreLocation] <String>]
 [[-StoreName] <String>] [-NotExportable] [<CommonParameters>]
```

### __AllParameterSets

```
Install-PACertificate [[-PACertificate] <PACertificate>] [[-StoreLocation] <string>]
 [[-StoreName] <string>] [-NotExportable] [<CommonParameters>]
```

## ALIASES

## DESCRIPTION

This can be used instead of the `-Install` parameter on `New-PACertificate` to import a certificate with additional options.

## EXAMPLES

### Example 1: Import Current Certificate

```powershell
Install-PACertificate
```

Install the certificate for the currently selected order to the default LocalMachine\My store.

### Example 2: Import Specific Certificate

```powershell
Get-PACertificate example.com | Install-PACertificate
```

Install the specified certificate to the default LocalMachine\My store.

### Example 3: Import with Options

```powershell
Install-PACertificate -StoreLocation 'CurrentUser' -NotExportable
```

Install the certificate for the currently selected order to the CurrentUser\My store and mark the private key as not exportable.

## PARAMETERS

### -NotExportable

If specified, the private key will not be marked as Exportable.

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

### -PACertificate

The PACertificate object you want to import.
This can be retrieved using Get-PACertificate and is also returned from things like New-PACertificate and Submit-Renewal.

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

### -StoreLocation

Either 'LocalMachine' or 'CurrentUser'.
Defaults to 'LocalMachine'.

```yaml
Type: System.String
DefaultValue: LocalMachine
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

### -StoreName

The name of the certificate store to import to.
Defaults to 'My'.
The store must already exist and will not be created automatically.

```yaml
Type: System.String
DefaultValue: My
SupportsWildcards: false
Aliases: []
ParameterSets:
- Name: (All)
  Position: 2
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

### PoshACME.PACertificate

A certificate object as returned by Get-PACertificate.

### System.Object

{{ Fill in the Description }}

## OUTPUTS

## NOTES

This function only currently works on Windows OSes. A warning will be thrown on other OSes.

## RELATED LINKS

- [Get-PACertificate](Get-PACertificate.md)
