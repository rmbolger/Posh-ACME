---
document type: cmdlet
external help file: Posh-ACME-help.xml
HelpUri: https://poshac.me/docs/v4/Functions/Remove-PAServer/
Locale: en-US
Module Name: Posh-ACME
ms.date: 12/15/2026
PlatyPS schema version: 2024-05-01
title: Remove-PAServer
---

# Remove-PAServer

## SYNOPSIS

Remove an ACME server and all associated accounts, orders, and certificates from the local profile.

## SYNTAX

### Default (Default)

```
Remove-PAServer [[-DirectoryUrl] <String>] [-Name <String>] [-DeactivateAccounts] [-Force] [-WhatIf]
 [-Confirm] [<CommonParameters>]
```

### DirUrl (Default)

```
Remove-PAServer [[-DirectoryUrl] <string>] [-Name <string>] [-DeactivateAccounts] [-Force] [-WhatIf]
 [-Confirm] [<CommonParameters>]
```

## ALIASES

## DESCRIPTION

This function removes the ACME server from the local profile which also removes any associated accounts, orders and certificates. It will not remove or cleanup copies of certificates that have been exported or installed elsewhere.
It will not revoke any certificates. It will not deactivate the accounts on the ACME server unless the `-DeactivateAccounts` switch is specified.

## EXAMPLES

### Example 1: Remove Server

```powershell
Remove-PAServer LE_STAGE
```

Remove the specified server without deactivating accounts.

### Example 2: Remove and Deactivate Accounts

```powershell
Get-PAServer | Remove-PAServer -DeactivateAccounts -Force
```

Remove the current server and deactivate accounts without confirmation.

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

### -DeactivateAccounts

If specified, an attempt will be made to deactivate the accounts in this profile before deletion.
Clients may wish to do this if the account key is compromised or being decommissioned.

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

### -Force

If specified, interactive confirmation prompts will be skipped.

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

## NOTES

## RELATED LINKS

- [Get-PAServer](Get-PAServer.md)
- [Set-PAServer](Set-PAServer.md)
