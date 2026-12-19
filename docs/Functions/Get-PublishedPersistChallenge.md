---
document type: cmdlet
external help file: Posh-ACME-help.xml
HelpUri: https://poshac.me/docs/v4/Functions/Get-PublishedPersistChallenge/
Locale: en-US
Module Name: Posh-ACME
ms.date: 12/15/2026
PlatyPS schema version: 2024-05-01
title: Get-PublishedPersistChallenge
---

# Get-PublishedPersistChallenge

## SYNOPSIS

Get the list of dns-persist-01 records previously published from this system.

## SYNTAX

### Default (Default)

```
Get-PublishedPersistChallenge [<CommonParameters>]
```

### __AllParameterSets

```
Get-PublishedPersistChallenge [<CommonParameters>]
```

## ALIASES

## DESCRIPTION

Use this to review what dns-persist-01 records have been published from this Posh-ACME configuration. This is a local only cache, not a live check of your infrastructure, and could be out of date if changes were made outside the context of Posh-ACME or this system. Results include `AccountDigest` and `LegacyWireFormat`; the latter identifies records using the legacy `accounturi` TXT parameter name.

The results can be piped to [Unpublish-DnsPersistChallenge](Unpublish-DnsPersistChallenge.md) or [Publish-DnsPersistChallenge](Publish-DnsPersistChallenge.md). Older cache entries are migrated to the current cache schema the first time this function reads them, while preserving their legacy wire format.

## EXAMPLES

### Example 1: Get the list

```powershell
Get-PublishedPersistChallenge
```

Get all previously published records.

### Example 2: Unpublish a subset

```powershell
Get-PublishedPersistChallenge | ?{ $_.Domain -like '*example.com' } | Unpublish-DnsPersistChallenge
```

Unpublish all records associated with `example.com`

## PARAMETERS

### CommonParameters

This cmdlet supports the common parameters: -Debug, -ErrorAction, -ErrorVariable,
-InformationAction, -InformationVariable, -OutBuffer, -OutVariable, -PipelineVariable,
-ProgressAction, -Verbose, -WarningAction, and -WarningVariable. For more information, see
[about_CommonParameters](https://go.microsoft.com/fwlink/?LinkID=113216).

## INPUTS

## OUTPUTS

## NOTES

## RELATED LINKS

- [Publish-DnsPersistChallenge](Publish-DnsPersistChallenge.md)
- [Unpublish-DnsPersistChallenge](Unpublish-DnsPersistChallenge.md)
