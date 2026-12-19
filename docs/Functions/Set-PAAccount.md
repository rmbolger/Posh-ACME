---
document type: cmdlet
external help file: Posh-ACME-help.xml
HelpUri: https://poshac.me/docs/v4/Functions/Set-PAAccount/
Locale: en-US
Module Name: Posh-ACME
ms.date: 12/15/2026
PlatyPS schema version: 2024-05-01
title: Set-PAAccount
---

# Set-PAAccount

## SYNOPSIS

Set the current ACME account and/or update account details.

## SYNTAX

### Edit (Default)

```
Set-PAAccount [[-ID] <String>] [[-Contact] <String[]>] [-NewName <String>] [-UseAltPluginEncryption]
 [-ResetAltPluginEncryption] [-Deactivate] [-CertKeyLength <String>] [-Force] [-NoSwitch] [-WhatIf]
 [-Confirm] [<CommonParameters>]
```

### RolloverImportKey

```
Set-PAAccount [[-ID] <string>] -KeyRollover -KeyFile <string> [-NoSwitch] [-WhatIf] [-Confirm]
 [<CommonParameters>]
```

### Rollover

```
Set-PAAccount [[-ID] <string>] -KeyRollover [-KeyLength <string>] [-NoSwitch] [-WhatIf] [-Confirm]
 [<CommonParameters>]
```

## ALIASES

## DESCRIPTION

This function allows you to switch between ACME accounts on a server. It also allows you to update the contact information associated with an account, deactivate the account, or replace the account key with a new one.

!!! note
    Some ACME CAs do not support all types of account modifications.

## EXAMPLES

### Example 1: Switch Accounts

```powershell
Set-PAAccount -ID 1234567
```

Switch to the specified account.

### Example 2: Update Contact Email

```powershell
Set-PAAccount -Contact 'user1@example.com','user2@example.com'
```

Set new contacts for the current account.

### Example 3: Update All Account Contacts

```powershell
Get-PAAccount -List | Set-PAAccount -Contact 'user1@example.com' -NoSwitch
```

Set a new contact for all known accounts without switching from the current.

### Example 4: Deactivate Account

```powershell
Set-PAAccount -Deactivate
```

Deactivate the current account.

### Example 5: New Account Key

```powershell
Set-PAAccount -KeyRollover -KeyLength ec-384
```

Replace the current account key with a new ECC key using P-384 curve.

### Example 6: New External Account Key

```powershell
Set-PAAccount -KeyRollover -KeyFile .\mykey.key
```

Replace the current account key with a pre-generated private key.

### Example 7: Alternative Plugin Encryption

```powershell
# enable
Set-PAAccount -UseAltPluginEncryption

# disable
Set-PAAccount -UseAltPluginEncryption:$false
```

Enable or Disable the alternative AES plugin encryption option for orders on this account.

## PARAMETERS

### -CertKeyLength

The default certificate private key length to use with this account when creating new orders.
For RSA keys, specify a number between 2048-4096 (divisible by 128).
For ECC keys, specify 'ec-256', 'ec-384', or 'ec-521'.
For ML-DSA keys, specify 'ml-dsa-44', 'ml-dsa-65', or 'ml-dsa-87'.
NOTE: CAs may not support all key sizes.
This account preference takes precedence over the current server's `CertKeyLength` preference and the module default. Explicit `-CertKeyLength` or `-KeyLength` parameters on certificate/order creation commands take precedence over this preference.
Pass `$null` (or an empty string) to clear the preference and use the next applicable default.

```yaml
Type: System.String
DefaultValue: None
SupportsWildcards: false
Aliases: []
ParameterSets:
- Name: Edit
  Position: Named
  IsRequired: false
  ValueFromPipeline: false
  ValueFromPipelineByPropertyName: false
  ValueFromRemainingArguments: false
DontShow: false
AcceptedValues: []
HelpMessage: ''
```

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

### -Contact

One or more email addresses to associate with this account.
These addresses will be used by the ACME server to send certificate expiration notifications or other important account notices.

```yaml
Type: System.String[]
DefaultValue: None
SupportsWildcards: false
Aliases: []
ParameterSets:
- Name: Edit
  Position: 1
  IsRequired: false
  ValueFromPipeline: false
  ValueFromPipelineByPropertyName: false
  ValueFromRemainingArguments: false
DontShow: false
AcceptedValues: []
HelpMessage: ''
```

### -Deactivate

If specified, a request will be sent to the associated ACME server to deactivate the account.
Clients may wish to do this if the account key is compromised or decommissioned.

```yaml
Type: System.Management.Automation.SwitchParameter
DefaultValue: False
SupportsWildcards: false
Aliases: []
ParameterSets:
- Name: Edit
  Position: Named
  IsRequired: false
  ValueFromPipeline: false
  ValueFromPipelineByPropertyName: false
  ValueFromRemainingArguments: false
DontShow: false
AcceptedValues: []
HelpMessage: ''
```

### -Force

If specified, confirmation prompts for account deactivation will be skipped.

```yaml
Type: System.Management.Automation.SwitchParameter
DefaultValue: False
SupportsWildcards: false
Aliases: []
ParameterSets:
- Name: Edit
  Position: Named
  IsRequired: false
  ValueFromPipeline: false
  ValueFromPipelineByPropertyName: false
  ValueFromRemainingArguments: false
DontShow: false
AcceptedValues: []
HelpMessage: ''
```

### -ID

The account id value as returned by the ACME server.
If not specified, the function will attempt to use the currently active account.

```yaml
Type: System.String
DefaultValue: None
SupportsWildcards: false
Aliases:
- Name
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

### -KeyFile

The path to an existing EC, RSA, or ML-DSA private key PEM file. ML-DSA keys must contain the seed.
This will attempt to use the specified key as the new ACME account key.

```yaml
Type: System.String
DefaultValue: None
SupportsWildcards: false
Aliases: []
ParameterSets:
- Name: RolloverImportKey
  Position: Named
  IsRequired: true
  ValueFromPipeline: false
  ValueFromPipelineByPropertyName: false
  ValueFromRemainingArguments: false
DontShow: false
AcceptedValues: []
HelpMessage: ''
```

### -KeyLength

The type and size of private key to use.
For RSA keys, specify a number between 2048-4096 (divisible by 128).
For ECC keys, specify 'ec-256', 'ec-384', or 'ec-521'.
For ML-DSA keys, specify 'ml-dsa-44', 'ml-dsa-65', or 'ml-dsa-87'.
NOTE: CAs may not support all key sizes.
During key rollover, the current server's `AccountKeyLength` preference from `Set-PAServer` is used if this parameter is omitted; otherwise, the default is `ec-384`.

```yaml
Type: System.String
DefaultValue: ec-384
SupportsWildcards: false
Aliases:
- AccountKeyLength
ParameterSets:
- Name: Rollover
  Position: Named
  IsRequired: false
  ValueFromPipeline: false
  ValueFromPipelineByPropertyName: false
  ValueFromRemainingArguments: false
DontShow: false
AcceptedValues: []
HelpMessage: ''
```

### -KeyRollover

If specified, generate a new account key and replace the current one with it.
Clients may choose to do this to recover from a key compromise or proactively mitigate the impact of an unnoticed key compromise.

```yaml
Type: System.Management.Automation.SwitchParameter
DefaultValue: False
SupportsWildcards: false
Aliases: []
ParameterSets:
- Name: RolloverImportKey
  Position: Named
  IsRequired: true
  ValueFromPipeline: false
  ValueFromPipelineByPropertyName: false
  ValueFromRemainingArguments: false
- Name: Rollover
  Position: Named
  IsRequired: true
  ValueFromPipeline: false
  ValueFromPipelineByPropertyName: false
  ValueFromRemainingArguments: false
DontShow: false
AcceptedValues: []
HelpMessage: ''
```

### -NewName

The new name (id) of this ACME account.

```yaml
Type: System.String
DefaultValue: None
SupportsWildcards: false
Aliases: []
ParameterSets:
- Name: Edit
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

If specified, the currently active account will not change.
Useful primarily for bulk updating contact information across accounts.
This switch is ignored if no ID is specified.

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

### -ResetAltPluginEncryption

If specified, the existing AES key will be replaced with a new one and existing plugin parameters on disk will be re-encrypted with the new key.
If there is no existing key, this parameter is ignored.

```yaml
Type: System.Management.Automation.SwitchParameter
DefaultValue: False
SupportsWildcards: false
Aliases: []
ParameterSets:
- Name: Edit
  Position: Named
  IsRequired: false
  ValueFromPipeline: false
  ValueFromPipelineByPropertyName: false
  ValueFromRemainingArguments: false
DontShow: false
AcceptedValues: []
HelpMessage: ''
```

### -UseAltPluginEncryption

If specified, the account will be configured to use a randomly generated AES key to encrypt sensitive plugin parameters on disk instead of using the OS's native encryption methods. This can be useful if the config is being shared across systems or platforms. You can revert to OS native encryption using `-UseAltPluginEncryption:$false`.

```yaml
Type: System.Management.Automation.SwitchParameter
DefaultValue: False
SupportsWildcards: false
Aliases: []
ParameterSets:
- Name: Edit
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

## NOTES

## RELATED LINKS

- [Get-PAAccount](Get-PAAccount.md)
- [New-PAAccount](New-PAAccount.md)
