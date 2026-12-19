---
document type: cmdlet
external help file: Posh-ACME-help.xml
HelpUri: https://poshac.me/docs/v4/Functions/Set-PAServer/
Locale: en-US
Module Name: Posh-ACME
ms.date: 12/15/2026
PlatyPS schema version: 2024-05-01
title: Set-PAServer
---

# Set-PAServer

## SYNOPSIS

Set the current ACME server and/or its configuration.

## SYNTAX

### Default (Default)

```
Set-PAServer [[-DirectoryUrl] <String>] [-Name <String>] [-NewName <String>] [-SkipCertificateCheck]
 [-DisableTelemetry] [-UseAltAccountRefresh] [-DisableARI] [-IgnoreContact]
 [-AccountKeyLength <String>] [-CertKeyLength <String>] [-NoRefresh] [-NoSwitch]
 [<CommonParameters>]
```

### __AllParameterSets

```
Set-PAServer [[-DirectoryUrl] <string>] [-Name <string>] [-NewName <string>] [-SkipCertificateCheck]
 [-DisableTelemetry] [-UseAltAccountRefresh] [-DisableARI] [-IgnoreContact]
 [-AccountKeyLength <string>] [-CertKeyLength <string>] [-NoRefresh] [-NoSwitch]
 [<CommonParameters>]
```

## ALIASES

## DESCRIPTION

Use this function to set the current ACME server or change a server's configuration settings.

## EXAMPLES

### Example 1: Server Short Name

```powershell
Set-PAServer LE_PROD
```

Switch to the LetsEncrypt production server using the short name.

### Example 2: Server URL

```powershell
Set-PAServer -DirectoryUrl https://myacme.example.com/directory
```

Switch to the specified ACME server using the directory URL.

### Example 3: Disable Telemetry

```powershell
Set-PAServer -DisableTelemetry
```

Disable Posh-ACME telemetry collection for activity on the current ACME server.

### Example 4: Enable Telemetry

```powershell
Set-PAServer -DisableTelemetry:$false
```

Enable Posh-ACME telemetry collection for activity on the current ACME server.

## PARAMETERS

### -AccountKeyLength

Override the default key length for accounts created or rolled over on this server.
For RSA keys, specify a number between 2048-4096 (divisible by 128).
For ECC keys, specify 'ec-256', 'ec-384', or 'ec-521'.
For ML-DSA keys, specify 'ml-dsa-44', 'ml-dsa-65', or 'ml-dsa-87'.
NOTE: CAs may not support all key sizes.
Pass `$null` (or an empty string) to clear the preference and use the module default. Omitting this parameter leaves the current preference unchanged.

```yaml
Type: System.String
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

### -CertKeyLength

Override the default key length for certificates created on this server.
For RSA keys, specify a number between 2048-4096 (divisible by 128).
For ECC keys, specify 'ec-256', 'ec-384', or 'ec-521'.
For ML-DSA keys, specify 'ml-dsa-44', 'ml-dsa-65', or 'ml-dsa-87'.
NOTE: CAs may not support all key sizes.
Pass `$null` (or an empty string) to clear the preference and use the module default. Omitting this parameter leaves the current preference unchanged.

```yaml
Type: System.String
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

### -DirectoryUrl

Either the URL to an ACME server's "directory" endpoint or one of the supported short names. Currently supported short names include LE_PROD and LE_STAGE (LetsEncrypt), ZEROSSL_PROD (Zerossl.com), GOOGLE_PROD and GOOGLE_STAGE (pki.goog), SSLCOM_RSA and SSLCOM_ECC (ssl.com), and ACTALIS_PROD (Actalis.com).

```yaml
Type: System.String
DefaultValue: None
SupportsWildcards: false
Aliases:
- location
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

### -DisableARI

Explicitly disables ARI (ACME Renewal Information) for this server even if it claims to support the feature. While the ARI RFC is still in draft status, this should only be necessary if ACME servers move to a newer draft version that breaks compatibility with the version currently supported (draft-03).

```yaml
Type: System.Management.Automation.SwitchParameter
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

### -DisableTelemetry

If specified, telemetry data will not be sent to the Posh-ACME team for actions associated with this server.
The telemetry data that gets sent by default includes Posh-ACME version, PowerShell version, and generic OS platform (Windows/Linux/MacOS).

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
  ValueFromPipelineByPropertyName: true
  ValueFromRemainingArguments: false
DontShow: false
AcceptedValues: []
HelpMessage: ''
```

### -IgnoreContact

Some ACME servers such as Let's Encrypt have chosen to stop supporting and storing contact email addresses in ACME account objects. When set, this flag causes account related functions to ignore the `-Contact` parameter which can prevent bugs in low level account matching code.

```yaml
Type: System.Management.Automation.SwitchParameter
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

### -Name

The name of the ACME server.
The parameter is ignored if DirectoryUrl is specified.

```yaml
Type: System.String
DefaultValue: None
SupportsWildcards: false
Aliases: []
ParameterSets:
- Name: (All)
  Position: Named
  IsRequired: false
  ValueFromPipeline: false
  ValueFromPipelineByPropertyName: true
  ValueFromRemainingArguments: false
DontShow: false
AcceptedValues: []
HelpMessage: ''
```

### -NewName

The new name of this ACME server.

```yaml
Type: System.String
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

### -NoRefresh

If specified, the ACME server will not be re-queried for updated endpoints or a fresh nonce.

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

### -NoSwitch

If specified, the currently active ACME server will not be changed to the server being modified.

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

### -SkipCertificateCheck

If specified, disable certificate validation while using this server.
This should not be necessary except in development environments where you are connecting to a self-hosted ACME server.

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
  ValueFromPipelineByPropertyName: true
  ValueFromRemainingArguments: false
DontShow: false
AcceptedValues: []
HelpMessage: ''
```

### -UseAltAccountRefresh

Some ACME CAs do not properly support the standard method to refresh account data. If specified, the module will use an alternate method to refresh account data that seems to work with these CAs.

```yaml
Type: System.Management.Automation.SwitchParameter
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

### System.Management.Automation.SwitchParameter

{{ Fill in the Description }}

## OUTPUTS

## NOTES

## RELATED LINKS

- [Get-PAServer](Get-PAServer.md)
