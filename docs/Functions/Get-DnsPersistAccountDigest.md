---
external help file: Posh-ACME-help.xml
Module Name: Posh-ACME
online version: https://poshac.me/docs/v4/Functions/Get-DnsPersistAccountDigest/
schema: 2.0.0
---

# Get-DnsPersistAccountDigest

## Synopsis

Calculate the domain and account digest for a dns-persist-01 validation record.

## Syntax

### NativeAccount (Default)
```powershell
Get-DnsPersistAccountDigest [-Domain] <String> [[-Account] <Object>] [-HashAlgorithm <String>]
 [-NoDomainCorrelationMitigation] [<CommonParameters>]
```

### ExplicitAccountDetails
```powershell
Get-DnsPersistAccountDigest [-Domain] <String> [-AccountUri] <String> [-KeyThumbprint] <String>
 [-HashAlgorithm <String>] [-NoDomainCorrelationMitigation] [<CommonParameters>]
```

## Description

The TXT record required to satisfy dns-persist-01 challenges uses an `accountdigest` parameter to identify the ACME account requesting validation. The digest cryptographically binds the account to the domain being validated without publishing the account URL in cleartext. Returns a Domain/AccountDigest pair for each input, suitable for piping to [Publish-DnsPersistChallenge](Publish-DnsPersistChallenge.md) or [Unpublish-DnsPersistChallenge](Unpublish-DnsPersistChallenge.md).

## Examples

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

## Parameters

### -Account
The ACME account associated with the challenge.

```yaml
Type: Object
Parameter Sets: NativeAccount
Aliases:

Required: False
Position: 1
Default value: None
Accept pipeline input: False
Accept wildcard characters: False
```

### -AccountUri
The account URI for the ACME account the persist record is being published for. This should be retrievable using `(Get-PAAccount).location` or provided by the account owner.

```yaml
Type: String
Parameter Sets: ExplicitAccountDetails
Aliases:

Required: True
Position: 1
Default value: None
Accept pipeline input: False
Accept wildcard characters: False
```

### -Domain
The domain FQDN name that the challenge record will be published for. A leading wildcard prefix is preserved in the output Domain and excluded from the hash input. Do not include `_validation-persist.` or pass a single asterisk as the domain. Use `-NoDomainCorrelationMitigation` to hash an asterisk internally while keeping the real DNS owner name.

```yaml
Type: String
Parameter Sets: (All)
Aliases:

Required: True
Position: 0
Default value: None
Accept pipeline input: True (ByValue)
Accept wildcard characters: False
```

### -HashAlgorithm
The RFC6920 hash algorithm used to hash the necessary data. The only currently supported algorithm is 'sha-256' which is the default. Additional algorithms may be supported in the future but will also require explicit CA support.

```yaml
Type: String
Parameter Sets: (All)
Aliases:
Accepted values: sha-256

Required: False
Position: Named
Default value: None
Accept pipeline input: False
Accept wildcard characters: False
```

### -KeyThumbprint
The ACME account key JWK thumbprint as calculated by RFC7638.


```yaml
Type: String
Parameter Sets: ExplicitAccountDetails
Aliases:

Required: True
Position: 2
Default value: None
Accept pipeline input: False
Accept wildcard characters: False
```

### -NoDomainCorrelationMitigation
Hashes `*` instead of the domain to produce the same account digest for different domains. The returned Domain remains the normalized DNS owner name, including a wildcard prefix if one was supplied.

```yaml
Type: SwitchParameter
Parameter Sets: (All)
Aliases:

Required: False
Position: Named
Default value: False
Accept pipeline input: False
Accept wildcard characters: False
```

### CommonParameters
This cmdlet supports the common parameters: -Debug, -ErrorAction, -ErrorVariable, -InformationAction, -InformationVariable, -OutVariable, -OutBuffer, -PipelineVariable, -Verbose, -WarningAction, and -WarningVariable. For more information, see [about_CommonParameters](http://go.microsoft.com/fwlink/?LinkID=113216).

## Outputs

### System.Management.Automation.PSCustomObject
A Domain and AccountDigest pair for the _validation-persist TXT record.

## Related Links

[Publish-DnsPersistChallenge](Publish-DnsPersistChallenge.md)

[Unpublish-DnsPersistChallenge](Unpublish-DnsPersistChallenge.md)
