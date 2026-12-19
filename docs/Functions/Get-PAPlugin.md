---
document type: cmdlet
external help file: Posh-ACME-help.xml
HelpUri: https://poshac.me/docs/v4/Functions/Get-PAPlugin/
Locale: en-US
Module Name: Posh-ACME
ms.date: 12/15/2026
PlatyPS schema version: 2024-05-01
title: Get-PAPlugin
---

# Get-PAPlugin

## SYNOPSIS

Show plugin details, help, or launch the online guide.

## SYNTAX

### Basic (Default)

```
Get-PAPlugin [[-Plugin] <String>] [<CommonParameters>]
```

### Params

```
Get-PAPlugin [-Plugin] <string> -Params [<CommonParameters>]
```

### Guide

```
Get-PAPlugin [-Plugin] <string> -Guide [<CommonParameters>]
```

### Help

```
Get-PAPlugin [-Plugin] <string> -Help [<CommonParameters>]
```

## ALIASES

## DESCRIPTION

With no parameters, this function will return a list of built-in validation plugins and their details.

With a Plugin specified, this function will return that plugin's details, help, or launch the online guide depending on which switches are specified.

## EXAMPLES

### Example 1: List Plugins

```powershell
Get-PAPlugin
```

Get the list of available validation plugins

### Example 2: Show Plugin Parameter Sets

```powershell
Get-PAPlugin Route53 -Params
```

Launch the user's default web browser to the online guide for the specified plugin.

### Example 3: Open Plugin Guide

```powershell
Get-PAPlugin Route53 -Guide
```

Launch the user's default web browser to the online guide for the specified plugin.

## PARAMETERS

### -Guide

If specified, launch the default web browser to the specified plugin's online guide.
This currently only works on Windows and will simply display the URL on other OSes.

```yaml
Type: System.Management.Automation.SwitchParameter
DefaultValue: False
SupportsWildcards: false
Aliases: []
ParameterSets:
- Name: Guide
  Position: Named
  IsRequired: true
  ValueFromPipeline: false
  ValueFromPipelineByPropertyName: false
  ValueFromRemainingArguments: false
DontShow: false
AcceptedValues: []
HelpMessage: ''
```

### -Help

If specified, display the help contents for the specified plugin.

```yaml
Type: System.Management.Automation.SwitchParameter
DefaultValue: False
SupportsWildcards: false
Aliases: []
ParameterSets:
- Name: Help
  Position: Named
  IsRequired: true
  ValueFromPipeline: false
  ValueFromPipelineByPropertyName: false
  ValueFromRemainingArguments: false
DontShow: false
AcceptedValues: []
HelpMessage: ''
```

### -Params

If specified, returns the plugin-specific parameter sets associated with this plugin.

```yaml
Type: System.Management.Automation.SwitchParameter
DefaultValue: False
SupportsWildcards: false
Aliases: []
ParameterSets:
- Name: Params
  Position: Named
  IsRequired: true
  ValueFromPipeline: false
  ValueFromPipelineByPropertyName: false
  ValueFromRemainingArguments: false
DontShow: false
AcceptedValues: []
HelpMessage: ''
```

### -Plugin

The name of a validation plugin.

```yaml
Type: System.String
DefaultValue: None
SupportsWildcards: false
Aliases: []
ParameterSets:
- Name: Params
  Position: 0
  IsRequired: true
  ValueFromPipeline: false
  ValueFromPipelineByPropertyName: false
  ValueFromRemainingArguments: false
- Name: Guide
  Position: 0
  IsRequired: true
  ValueFromPipeline: false
  ValueFromPipelineByPropertyName: false
  ValueFromRemainingArguments: false
- Name: Help
  Position: 0
  IsRequired: true
  ValueFromPipeline: false
  ValueFromPipelineByPropertyName: false
  ValueFromRemainingArguments: false
- Name: Basic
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

## NOTES

## RELATED LINKS

- [New-PACertificate](New-PACertificate.md)
- [Publish-Challenge](Publish-Challenge.md)
