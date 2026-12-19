---
document type: cmdlet
external help file: Posh-ACME-help.xml
HelpUri: https://poshac.me/docs/v4/Functions/Send-ChallengeAck/
Locale: en-US
Module Name: Posh-ACME
ms.date: 12/15/2026
PlatyPS schema version: 2024-05-01
title: Send-ChallengeAck
---

# Send-ChallengeAck

## SYNOPSIS

Notify the ACME server to try validating a challenge.

## SYNTAX

### Default (Default)

```
Send-ChallengeAck [-ChallengeUrl] <String> [[-Account] <Object>] [-AncestorDomain <String>]
 [<CommonParameters>]
```

### __AllParameterSets

```
Send-ChallengeAck [-ChallengeUrl] <string> [[-Account] <PAAccount>] [-AncestorDomain <string>]
 [<CommonParameters>]
```

## ALIASES

## DESCRIPTION

Use this after publishing the required resource for one of the challenges from an authorization object.
It lets the ACME server know that it should proceed validating that challenge. For ACME servers that allow retrying challenges, this can also be used to trigger a retry.

## EXAMPLES

### Example 1: Validate Challenge

```powershell
Send-ChallengeAck https://acme.example.com/chal/1234567
```

Validate a specific challenge URL.

### Example 2: Validate Pending HTTP Challenges

```powershell
$auths = Get-PAOrder | Get-PAAuthorization
$httpUrls = ($auths | ?{ $_.status -eq 'pending' }).HTTP01Url
$httpUrls | Send-ChallengeAck
```

Tell the ACME server to validate all pending HTTP challenges in the current order.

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

### -AncestorDomain

The domain name that the ACME server should check to validate a dns-persist-01 challenge. The record must be a valid ancestor of the name being validated and contain the `policy=wildcard` flag.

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

### -ChallengeUrl

The URL of the challenge to be validated.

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

The URI of an ACME challenge object.

## OUTPUTS

## NOTES

## RELATED LINKS

- [Get-PAAuthorization](Get-PAAuthorization.md)
- [Submit-ChallengeValidation](Submit-ChallengeValidation.md)
