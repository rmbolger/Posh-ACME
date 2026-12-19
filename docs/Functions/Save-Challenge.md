---
document type: cmdlet
external help file: Posh-ACME-help.xml
HelpUri: https://poshac.me/docs/v4/Functions/Save-Challenge/
Locale: en-US
Module Name: Posh-ACME
ms.date: 12/15/2026
PlatyPS schema version: 2024-05-01
title: Save-Challenge
---

# Save-Challenge

## SYNOPSIS

Commit changes made by Publish-Challenge or Unpublish-Challenge.

## SYNTAX

### Default (Default)

```
Save-Challenge [-Plugin] <String> [[-PluginArgs] <Hashtable>] [<CommonParameters>]
```

### __AllParameterSets

```
Save-Challenge [-Plugin] <string> [[-PluginArgs] <hashtable>] [<CommonParameters>]
```

## ALIASES

## DESCRIPTION

Some validation plugins require a finalization step after the Publish or Unpublish functionality to commit and make the changes live. This function should be called once after running all of the `Publish-Challenge` or `Unpublish-Challenge` commands.

For plugins that don't require a commit step, this function may still be run without causing an error, but has no effect.

## EXAMPLES

### Example 1: Commit Changes

```powershell
$pArgs = @{ FDToken = (Read-Host 'FakeDNS API Token' -AsSecureString) }
Save-Challenge -Plugin FakeDNS -PluginArgs $pArgs
```

Commit changes that the specified plugin has made.

## PARAMETERS

### -Plugin

The name of the validation plugin to use.
Use Get-PAPlugin to display a list of available plugins.

```yaml
Type: System.String
DefaultValue: None
SupportsWildcards: false
Aliases: []
ParameterSets:
- Name: (All)
  Position: 0
  IsRequired: true
  ValueFromPipeline: false
  ValueFromPipelineByPropertyName: false
  ValueFromRemainingArguments: false
DontShow: false
AcceptedValues: []
HelpMessage: ''
```

### -PluginArgs

A hashtable containing the plugin arguments to use with the specified plugin.
So if a plugin has a -MyText string and -MyNumber integer parameter, you could specify them as `@{MyText='text';MyNumber=1234}`.

```yaml
Type: System.Collections.Hashtable
DefaultValue: None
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

### CommonParameters

This cmdlet supports the common parameters: -Debug, -ErrorAction, -ErrorVariable,
-InformationAction, -InformationVariable, -OutBuffer, -OutVariable, -PipelineVariable,
-ProgressAction, -Verbose, -WarningAction, and -WarningVariable. For more information, see
[about_CommonParameters](https://go.microsoft.com/fwlink/?LinkID=113216).

## INPUTS

## OUTPUTS

## NOTES

## RELATED LINKS

- [Publish-Challenge](Publish-Challenge.md)
- [Unpublish-Challenge](Unpublish-Challenge.md)
- [Get-PAPlugin](Get-PAPlugin.md)
