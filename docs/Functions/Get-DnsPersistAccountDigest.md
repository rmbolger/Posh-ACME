---
document type: cmdlet
external help file: Posh-ACME-help.xml
HelpUri: https://poshac.me/docs/v4/Functions/Get-DnsPersistAccountDigest/
Locale: en-US
Module Name: Posh-ACME
ms.date: 12/15/2026
PlatyPS schema version: 2024-05-01
title: Get-DnsPersistAccountDigest
---

# Get-DnsPersistAccountDigest

## SYNOPSIS

Calculate the domain and account digest for a dns-persist-01 validation record.

## SYNTAX

### NativeAccount (Default)

```
Get-DnsPersistAccountDigest [-Domain] <string> [[-Account] <PAAccount>] [-HashAlgorithm <string>]
 [-NoDomainCorrelationMitigation] [<CommonParameters>]
```

### ExplicitAccountDetails

```
Get-DnsPersistAccountDigest [-Domain] <String> [-AccountUri] <String> [-KeyThumbprint] <String>
 [-HashAlgorithm <String>] [-NoDomainCorrelationMitigation] [<CommonParameters>]
```

## ALIASES

## DESCRIPTION

The TXT record required to satisfy dns-persist-01 challenges uses an `accountdigest` parameter to identify the ACME account requesting validation. The digest cryptographically binds the account to the domain being validated without publishing the account URL in cleartext. Returns a Domain/AccountDigest pair for each input, suitable for piping to [Publish-DnsPersistChallenge](Publish-DnsPersistChallenge.md) or [Unpublish-DnsPersistChallenge](Unpublish-DnsPersistChallenge.md).

## EXAMPLES

### Example 1: Current account

```powershell
Get-DnsPersistAccountDigest 'example.com'
```

Get the domain and account digest using the current ACME account.

### Example 2: Explicit account URI and thumbprint

```powershell
Get-DnsPersistAccountDigest 'example.com' -AccountUri 'https://ca.example/acct/123' -KeyThumbprint 'NzbLsXh8uDCcd-6MNwXF4W_7noWXFZAfHkxZsRGC9Xs'
```

Get the domain and account digest using explicit AccountUri and Thumbprint values. This is mostly useful for testing or if you don't have local access to the account private key.

### Example 3: Publish several records without domain correlation

```powershell
'example.com','*.example.org'
| Get-DnsPersistAccountDigest -NoDomainCorrelationMitigation
| Publish-DnsPersistChallenge -Plugin FakeDNS -PluginArgs $pArgs
```

Both records use the same account digest, but retain their own DNS owner names and wildcard policy.

## PARAMETERS

### -Account

The ACME account associated with the challenge.

```yaml
Type: System.Object
DefaultValue: None
SupportsWildcards: false
Aliases: []
ParameterSets:
- Name: NativeAccount
  Position: 1
  IsRequired: false
  ValueFromPipeline: false
  ValueFromPipelineByPropertyName: false
  ValueFromRemainingArguments: false
DontShow: false
AcceptedValues: []
HelpMessage: ''
```

### -AccountUri

The account URI for the ACME account the persist record is being published for. This should be retrievable using `(Get-PAAccount).location` or provided by the account owner.

```yaml
Type: System.String
DefaultValue: None
SupportsWildcards: false
Aliases: []
ParameterSets:
- Name: ExplicitAccountDetails
  Position: 1
  IsRequired: true
  ValueFromPipeline: false
  ValueFromPipelineByPropertyName: false
  ValueFromRemainingArguments: false
DontShow: false
AcceptedValues: []
HelpMessage: ''
```

### -Domain

The domain FQDN name that the challenge record will be published for. A leading wildcard prefix is preserved in the output Domain and excluded from the hash input. Do not include `_validation-persist.` or pass a single asterisk as the domain. Use `-NoDomainCorrelationMitigation` to hash an asterisk internally while keeping the real DNS owner name.

```yaml
Type: System.String
DefaultValue: None
SupportsWildcards: false
Aliases: []
ParameterSets:
- Name: (All)
  Position: 0
  IsRequired: true
  ValueFromPipeline: true
  ValueFromPipelineByPropertyName: false
  ValueFromRemainingArguments: false
DontShow: false
AcceptedValues: []
HelpMessage: ''
```

### -HashAlgorithm

The RFC6920 hash algorithm used to hash the necessary data. The only currently supported algorithm is 'sha-256' which is the default. Additional algorithms may be supported in the future but will also require explicit CA support.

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
AcceptedValues:
- sha-256
HelpMessage: ''
```

### -KeyThumbprint

The ACME account key JWK thumbprint as calculated by RFC7638.

```yaml
Type: System.String
DefaultValue: None
SupportsWildcards: false
Aliases: []
ParameterSets:
- Name: ExplicitAccountDetails
  Position: 2
  IsRequired: true
  ValueFromPipeline: false
  ValueFromPipelineByPropertyName: false
  ValueFromRemainingArguments: false
DontShow: false
AcceptedValues: []
HelpMessage: ''
```

### -NoDomainCorrelationMitigation

Hashes `*` instead of the domain to produce the same account digest for different domains. The returned Domain remains the normalized DNS owner name, including a wildcard prefix if one was supplied.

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

### System.Management.Automation.PSCustomObject

A Domain and AccountDigest pair for the _validation-persist TXT record.

## NOTES

## RELATED LINKS

- [Publish-DnsPersistChallenge](Publish-DnsPersistChallenge.md)
- [Unpublish-DnsPersistChallenge](Unpublish-DnsPersistChallenge.md)
