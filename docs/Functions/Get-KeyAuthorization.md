---
document type: cmdlet
external help file: Posh-ACME-help.xml
HelpUri: https://poshac.me/docs/v4/Functions/Get-KeyAuthorization/
Locale: en-US
Module Name: Posh-ACME
ms.date: 12/15/2026
PlatyPS schema version: 2024-05-01
title: Get-KeyAuthorization
---

# Get-KeyAuthorization

## SYNOPSIS

Calculate a key authorization string for a challenge token.

## SYNTAX

### Default (Default)

```
Get-KeyAuthorization [-Token] <String> [[-Account] <Object>] [-ForDNS] [<CommonParameters>]
```

### __AllParameterSets

```
Get-KeyAuthorization [-Token] <string> [[-Account] <PAAccount>] [-ForDNS] [<CommonParameters>]
```

## ALIASES

## DESCRIPTION

A key authorization is a string that expresses a domain holder's authorization for a specified key to satisfy a specified challenge, by concatenating the token for the challenge with a key fingerprint.

## EXAMPLES

### Example 1: Specific Key Auth

```powershell
Get-KeyAuthorization 'XxXxXxXxXxXx'
```

Get the key authorization for the specified token using the current account.

### Example 2: DNS Key Auths for current order

```powershell
(Get-PAOrder | Get-PAAuthorization).DNS01Token | Get-KeyAuthorization -ForDNS
```

Get all key authorizations for the DNS challenges in the current order using the current account.

## PARAMETERS

### -Account

The ACME account associated with the challenge.

```yaml
Type: System.Object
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

### -ForDNS

Enable this switch if you're using the key authorization value for the 'dns-01' challenge type.
It will do a few additional manipulation steps on the value that are required for a DNS TXT record.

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

### -Token

The token string for an ACME challenge.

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

### CommonParameters

This cmdlet supports the common parameters: -Debug, -ErrorAction, -ErrorVariable,
-InformationAction, -InformationVariable, -OutBuffer, -OutVariable, -PipelineVariable,
-ProgressAction, -Verbose, -WarningAction, and -WarningVariable. For more information, see
[about_CommonParameters](https://go.microsoft.com/fwlink/?LinkID=113216).

## INPUTS

### System.String

The token value from an ACME challenge object.

## OUTPUTS

### System.String

The key authorization value.

## NOTES

## RELATED LINKS

- [Get-PAAuthorization](Get-PAAuthorization.md)
- [Submit-ChallengeValidation](Submit-ChallengeValidation.md)
