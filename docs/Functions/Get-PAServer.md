---
document type: cmdlet
external help file: Posh-ACME-help.xml
HelpUri: https://poshac.me/docs/v4/Functions/Get-PAServer/
Locale: en-US
Module Name: Posh-ACME
ms.date: 12/15/2026
PlatyPS schema version: 2024-05-01
title: Get-PAServer
---

# Get-PAServer

## SYNOPSIS

Get ACME server details.

## SYNTAX

### Specific (Default)

```
Get-PAServer [[-DirectoryUrl] <String>] [-Name <String>] [-Refresh] [-Quiet] [<CommonParameters>]
```

### List

```
Get-PAServer -List [-Refresh] [<CommonParameters>]
```

## ALIASES

## DESCRIPTION

The primary use for this function is checking which ACME server is currently configured.
New Account and Cert requests will be directed to this server.
It may also be used to refresh server details and list additional servers that have previously been used.

## EXAMPLES

### Example 1: Current Server

```powershell
Get-PAServer
```

Get cached ACME server details for the currently selected server.

### Example 2: Specific Server

```powershell
Get-PAServer -DirectoryUrl LE_PROD
```

Get cached LetsEncrypt production server details using the short name.

### Example 3: Specific Server URL

```powershell
Get-PAServer -DirectoryUrl https://myacme.example.com/directory
```

Get cached ACME server details for the specified directory URL.

### Example 4: All Servers

```powershell
Get-PAServer -List
```

Get all cached ACME server details.

## PARAMETERS

### -DirectoryUrl

Either the URL to an ACME server's "directory" endpoint or one of the supported short names. Currently supported short names include LE_PROD and LE_STAGE (LetsEncrypt), ZEROSSL_PROD (Zerossl.com), GOOGLE_PROD and GOOGLE_STAGE (pki.goog), SSLCOM_RSA and SSLCOM_ECC (ssl.com), and ACTALIS_PROD (Actalis.com).

```yaml
Type: System.String
DefaultValue: None
SupportsWildcards: false
Aliases:
- location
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

### -List

If specified, the details for all previously used servers will be returned.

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

### -Name

The name of the ACME server.
The parameter is ignored if DirectoryUrl is specified.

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

### -Quiet

If specified, no warning will be thrown if a specified server is not found.

```yaml
Type: System.Management.Automation.SwitchParameter
DefaultValue: False
SupportsWildcards: false
Aliases: []
ParameterSets:
- Name: Specific
  Position: Named
  IsRequired: false
  ValueFromPipeline: false
  ValueFromPipelineByPropertyName: false
  ValueFromRemainingArguments: false
DontShow: false
AcceptedValues: []
HelpMessage: ''
```

### -Refresh

If specified, any server details returned will be freshly queried from the ACME server.
Otherwise, cached details will be returned.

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

### CommonParameters

This cmdlet supports the common parameters: -Debug, -ErrorAction, -ErrorVariable,
-InformationAction, -InformationVariable, -OutBuffer, -OutVariable, -PipelineVariable,
-ProgressAction, -Verbose, -WarningAction, and -WarningVariable. For more information, see
[about_CommonParameters](https://go.microsoft.com/fwlink/?LinkID=113216).

## INPUTS

### System.String

{{ Fill in the Description }}

## OUTPUTS

### PoshACME.PAServer

A server object.

## NOTES

## RELATED LINKS

- [Set-PAServer](Set-PAServer.md)
