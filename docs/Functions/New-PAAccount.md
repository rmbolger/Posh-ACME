---
document type: cmdlet
external help file: Posh-ACME-help.xml
HelpUri: https://poshac.me/docs/v4/Functions/New-PAAccount/
Locale: en-US
Module Name: Posh-ACME
ms.date: 12/15/2026
PlatyPS schema version: 2024-05-01
title: New-PAAccount
---

# New-PAAccount

## SYNOPSIS

Create a new account on the current ACME server.

## SYNTAX

### Generate (Default)

```
New-PAAccount [[-Contact] <String[]>] [[-KeyLength] <String>] [-CertKeyLength <String>]
 [-ID <String>] [-AcceptTOS] [-Force] [-ExtAcctKID <String>] [-ExtAcctHMACKey <String>]
 [-ExtAcctAlgorithm <String>] [-UseAltPluginEncryption] [-ExtraParams <Object>] [-WhatIf] [-Confirm]
 [<CommonParameters>]
```

### ImportKey

```
New-PAAccount [[-Contact] <string[]>] -KeyFile <string> [-CertKeyLength <string>] [-ID <string>]
 [-AcceptTOS] [-OnlyReturnExisting] [-Force] [-ExtAcctKID <string>] [-ExtAcctHMACKey <string>]
 [-ExtAcctAlgorithm <string>] [-UseAltPluginEncryption] [-ExtraParams <Object>] [-WhatIf] [-Confirm]
 [<CommonParameters>]
```

## ALIASES

## DESCRIPTION

All certificate requests require a valid account on an ACME server. A contact email address is not required for Let's Encrypt, but other CAs may require it. Without an email address, certificate expiration notices will not be sent. The account KeyLength is a personal preference and does not relate to the KeyLength of the certificates.

## EXAMPLES

### Example 1: Basic Account

```powershell
New-PAAccount -Contact 'me@example.com' -AcceptTOS
```

Create a new account with the specified email and the default key length.

### Example 2: No Contact and Alternate KeyLength

```powershell
New-PAAccount -KeyLength '4096' -AcceptTOS -Force
```

Create a new account with no contact email and an ECC key using P-384 curve that ignores any confirmations.

### Example 3: Pre-Generated Key

```powershell
New-PAAccount -KeyFile .\mykey.key -AcceptTOS
```

Create a new account using a pre-generated private key file.

### Example 4: External Account Binding

```powershell
$eabKID = 'xxxxxxxx'
$eabHMAC = 'yyyyyyyy'
New-PAAccount -ExtAcctKID $eabKID -ExtAcctHMACKey $eabHMAC -Contact 'me@example.com' -AcceptTOS
```

Create a new account using External Account Binding (EAB) values provided by your ACME CA.

### Example 5: Alternative Plugin Encryption

```powershell
New-PAAccount -UseAltPluginEncryption -Contact 'me@example.com' -AcceptTOS
```

Create a new account configured for alternative plugin encryption which uses an OS-portable AES key instead of the OS-native libraries.

## PARAMETERS

### -AcceptTOS

If not specified, the ACME server will throw an error with a link to the current Terms of Service.
Using this switch indicates acceptance of those Terms of Service and is required for successful account creation.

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

### -CertKeyLength

The default certificate private key length to use with this account when creating new orders.
For RSA keys, specify a number between 2048-4096 (divisible by 128).
For ECC keys, specify 'ec-256', 'ec-384', or 'ec-521'.
For ML-DSA keys, specify 'ml-dsa-44', 'ml-dsa-65', or 'ml-dsa-87'.
NOTE: CAs may not support all key sizes.
This account preference takes precedence over the current server's `CertKeyLength` preference and the module default. Explicit `-CertKeyLength` or `-KeyLength` parameters on certificate/order creation commands take precedence over this preference.
Pass `$null` (or an empty string) to leave the account preference unset and use the next applicable default.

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

### -ExtAcctAlgorithm

The HMAC algorithm to use.
Defaults to 'HS256'.

```yaml
Type: System.String
DefaultValue: HS256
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

### -ExtAcctHMACKey

The external account HMAC key supplied by the CA and encoded as Base64Url.
This is required for ACME CAs that require external account binding.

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

### -ExtAcctKID

The external account key identifier supplied by the CA.
This is required for ACME CAs that require external account binding.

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

### -ExtraParams

This parameter can be ignored and is only used to prevent errors when splatting with more parameters than this function supports.

```yaml
Type: System.Object
DefaultValue: None
SupportsWildcards: false
Aliases: []
ParameterSets:
- Name: (All)
  Position: Named
  IsRequired: false
  ValueFromPipeline: false
  ValueFromPipelineByPropertyName: false
  ValueFromRemainingArguments: true
DontShow: false
AcceptedValues: []
HelpMessage: ''
```

### -Force

If specified, confirmation prompts that may have been generated will be skipped.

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

### -ID

The name of the ACME account.

```yaml
Type: System.String
DefaultValue: None
SupportsWildcards: false
Aliases:
- Name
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

### -KeyFile

The path to an existing EC, RSA, or ML-DSA private key PEM file. ML-DSA keys must contain the seed.
This will attempt to create the account using the specified key as the ACME account key.
This can be used to recover/import an existing ACME account if one is already associated with the key.

```yaml
Type: System.String
DefaultValue: None
SupportsWildcards: false
Aliases: []
ParameterSets:
- Name: ImportKey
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
When this parameter is omitted, the current server's `AccountKeyLength` preference from `Set-PAServer` is used if configured; otherwise, the default is `ec-384`.

```yaml
Type: System.String
DefaultValue: ec-384
SupportsWildcards: false
Aliases:
- AccountKeyLength
ParameterSets:
- Name: Generate
  Position: 1
  IsRequired: false
  ValueFromPipeline: false
  ValueFromPipelineByPropertyName: false
  ValueFromRemainingArguments: false
DontShow: false
AcceptedValues: []
HelpMessage: ''
```

### -OnlyReturnExisting

If specified, the ACME server will only return the account details if they already exist for the given private key. Otherwise, an error will be thrown. This can be useful to check whether an existing private key is associated with an ACME account and recover the account details without creating a new account.

```yaml
Type: System.Management.Automation.SwitchParameter
DefaultValue: False
SupportsWildcards: false
Aliases: []
ParameterSets:
- Name: ImportKey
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

If specified, the account will be configured to use a randomly generated AES key to encrypt sensitive plugin parameters on disk instead of using the OS's native encryption methods.
This can be useful if the config is being shared across systems or platforms.
You can revert to OS native encryption using `Set-PAAccount -UseAltPluginEncryption:$false`.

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

## OUTPUTS

### PoshACME.PAAccount

An account object.

## NOTES

## RELATED LINKS

- [Get-PAAccount](Get-PAAccount.md)
- [Set-PAAccount](Set-PAAccount.md)
