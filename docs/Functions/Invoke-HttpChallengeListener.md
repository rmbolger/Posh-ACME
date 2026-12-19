---
document type: cmdlet
external help file: Posh-ACME-help.xml
HelpUri: https://poshac.me/docs/v4/Functions/Invoke-HttpChallengeListener/
Locale: en-US
Module Name: Posh-ACME
ms.date: 12/15/2026
PlatyPS schema version: 2024-05-01
title: Invoke-HttpChallengeListener
---

# Invoke-HttpChallengeListener

## SYNOPSIS

Starts a local web server to answer pending http-01 ACME challenges.

## SYNTAX

### Default (Default)

```
Invoke-HttpChallengeListener [[-MainDomain] <String>] [[-Name] <String>] [-ListenerTimeout <Int32>]
 [-Port <Int32>] [-ListenerPrefixes <String[]>] [-WhatIf] [-Confirm] [<CommonParameters>]
```

### __AllParameterSets

```
Invoke-HttpChallengeListener [[-MainDomain] <string>] [[-Name] <string>] [-ListenerTimeout <int>]
 [-Port <int>] [-ListenerPrefixes <string[]>] [-WhatIf] [-Confirm] [<CommonParameters>]
```

## ALIASES

## DESCRIPTION

Uses `System.Net.HttpListener` to answer http-01 ACME challenges for the current or specified order.
If MainDomain is not specified, the current Order is used.

If running on Windows with non-admin privileges, Access Denied errors may be thrown unless a URL reservation is added using `netsh` that matches the HttpListener prefix that will be used. The default wildcard prefix is `http://+/.well-known/acme-challenge` and the netsh command might look something like this:

    netsh http add urlacl url=http://+/.well-known/acme-challenge/ user=Everyone

## EXAMPLES

### Example 1: Answer for Current Order

```powershell
Invoke-HttpChallengeListener
```

Start listener on default port 80 for pending challenges for the current order.

### Example 2: Specific Order with Options

```powershell
Invoke-HttpChallengeListener -MainDomain 'example.com' -Port 8080 -ListenerTimeout 30
```

Start listener on port 8080 with a timeout of 30 seconds for the specified order.

### Example 3: Using Other Prefixes

```powershell
$prefixes = 'http://example.com/.well-known/acme-challenge/','http://www.example.com/.well-known/acme-challenge'
Invoke-HttpChallengeListener -ListenerPrefixes $prefixes
```

Start listener using the specified prefixes for the current order.

## PARAMETERS

### -Confirm

Prompts you for confirmation before running the cmdlet.

```yaml
Type: System.Management.Automation.SwitchParameter
DefaultValue: None
SupportsWildcards: false
Aliases:
- cf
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

### -ListenerPrefixes

Overrides the default wildcard listener prefix with the specified prefixes instead.
Be sure to include the port if necessary and a trailing '/' on all included prefixes.
See https://docs.microsoft.com/en-us/dotnet/api/system.net.httplistener for details.

```yaml
Type: System.String[]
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

### -ListenerTimeout

The timeout in seconds for the webserver.
When reached, the http listener stops regardless of challenge status.

```yaml
Type: System.Int32
DefaultValue: 120
SupportsWildcards: false
Aliases:
- TTL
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

```yaml
Type: System.String
DefaultValue: None
SupportsWildcards: false
Aliases:
- domain
- fqdn
ParameterSets:
- Name: (All)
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
- Name: (All)
  Position: 1
  IsRequired: false
  ValueFromPipeline: false
  ValueFromPipelineByPropertyName: true
  ValueFromRemainingArguments: false
DontShow: false
AcceptedValues: []
HelpMessage: ''
```

### -Port

The TCP port on which the http listener is listening.
80 by default.
This parameter is ignored when ListenerPrefixes is specified.

```yaml
Type: System.Int32
DefaultValue: 0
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

### -WhatIf

Shows what would happen if the cmdlet runs.
The cmdlet is not run.

```yaml
Type: System.Management.Automation.SwitchParameter
DefaultValue: None
SupportsWildcards: false
Aliases:
- wi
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

### PoshACME.PAAuthorization

The authorization object associated with the order.

## NOTES

!!! warning
    This function is deprecated and may be removed in a future major version. Please migrate your scripts to use the `WebSelfHost` plugin.

## RELATED LINKS

- [Get-PAOrder](Get-PAOrder.md)
- [Get-PAAuthorization](Get-PAAuthorization.md)
