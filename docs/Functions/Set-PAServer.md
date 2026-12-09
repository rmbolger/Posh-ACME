---
external help file: Posh-ACME-help.xml
Module Name: Posh-ACME
online version: https://poshac.me/docs/v4/Functions/Set-PAServer/
schema: 2.0.0
---

# Set-PAServer

## Synopsis

Set the current ACME server and/or its configuration.

## Syntax

```powershell
Set-PAServer [[-DirectoryUrl] <String>] [-Name <String>] [-NewName <String>] [-SkipCertificateCheck]
 [-DisableTelemetry] [-UseAltAccountRefresh] [-DisableARI] [-IgnoreContact] [-AccountKeyLength <String>]
 [-CertKeyLength <String>] [-NoRefresh] [-NoSwitch] [<CommonParameters>]
```

## Description

Use this function to set the current ACME server or change a server's configuration settings.

## Examples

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

## Parameters

### -DirectoryUrl
Either the URL to an ACME server's "directory" endpoint or one of the supported short names. Currently supported short names include LE_PROD and LE_STAGE (LetsEncrypt), ZEROSSL_PROD (Zerossl.com), GOOGLE_PROD and GOOGLE_STAGE (pki.goog), SSLCOM_RSA and SSLCOM_ECC (ssl.com), and ACTALIS_PROD (Actalis.com).

```yaml
Type: String
Parameter Sets: (All)
Aliases: location

Required: False
Position: 1
Default value: None
Accept pipeline input: True (ByPropertyName, ByValue)
Accept wildcard characters: False
```

### -Name
The name of the ACME server.
The parameter is ignored if DirectoryUrl is specified.

```yaml
Type: String
Parameter Sets: (All)
Aliases:

Required: False
Position: Named
Default value: None
Accept pipeline input: True (ByPropertyName)
Accept wildcard characters: False
```

### -NewName
The new name of this ACME server.

```yaml
Type: String
Parameter Sets: (All)
Aliases:

Required: False
Position: Named
Default value: None
Accept pipeline input: False
Accept wildcard characters: False
```

### -SkipCertificateCheck
If specified, disable certificate validation while using this server.
This should not be necessary except in development environments where you are connecting to a self-hosted ACME server.

```yaml
Type: SwitchParameter
Parameter Sets: (All)
Aliases:

Required: False
Position: Named
Default value: False
Accept pipeline input: True (ByPropertyName)
Accept wildcard characters: False
```

### -DisableTelemetry
If specified, telemetry data will not be sent to the Posh-ACME team for actions associated with this server.
The telemetry data that gets sent by default includes Posh-ACME version, PowerShell version, and generic OS platform (Windows/Linux/MacOS).

```yaml
Type: SwitchParameter
Parameter Sets: (All)
Aliases:

Required: False
Position: Named
Default value: False
Accept pipeline input: True (ByPropertyName)
Accept wildcard characters: False
```

### -NoRefresh
If specified, the ACME server will not be re-queried for updated endpoints or a fresh nonce.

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

### -NoSwitch
If specified, the currently active ACME server will not be changed to the server being modified.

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

### -UseAltAccountRefresh
Some ACME CAs do not properly support the standard method to refresh account data. If specified, the module will use an alternate method to refresh account data that seems to work with these CAs.

```yaml
Type: SwitchParameter
Parameter Sets: (All)
Aliases:

Required: False
Position: Named
Default value: None
Accept pipeline input: False
Accept wildcard characters: False
```

### -DisableARI
Explicitly disables ARI (ACME Renewal Information) for this server even if it claims to support the feature. While the ARI RFC is still in draft status, this should only be necessary if ACME servers move to a newer draft version that breaks compatibility with the version currently supported (draft-03).

```yaml
Type: SwitchParameter
Parameter Sets: (All)
Aliases:

Required: False
Position: Named
Default value: None
Accept pipeline input: False
Accept wildcard characters: False
```

### -IgnoreContact
Some ACME servers such as Let's Encrypt have chosen to stop supporting and storing contact email addresses in ACME account objects. When set, this flag causes account related functions to ignore the `-Contact` parameter which can prevent bugs in low level account matching code.

```yaml
Type: SwitchParameter
Parameter Sets: (All)
Aliases:

Required: False
Position: Named
Default value: None
Accept pipeline input: False
Accept wildcard characters: False
```

### -AccountKeyLength
Override the default key length for accounts created or rolled over on this server.
For RSA keys, specify a number between 2048-4096 (divisible by 128).
For ECC keys, specify 'ec-256', 'ec-384', 'or ec-521'.
For ML-DSA keys, specify 'ml-dsa-44', 'ml-dsa-65', or 'ml-dsa-87'.
NOTE: CAs may not support all key sizes.
Pass `$null` (or an empty string) to clear the preference and use the module default. Omitting this parameter leaves the current preference unchanged.

```yaml
Type: String
Parameter Sets: (All)
Aliases:

Required: False
Position: Named
Default value: None
Accept pipeline input: False
Accept wildcard characters: False
```

### -CertKeyLength
Override the default key length for certificates created on this server.
For RSA keys, specify a number between 2048-4096 (divisible by 128).
For ECC keys, specify 'ec-256', 'ec-384', 'or ec-521'.
For ML-DSA keys, specify 'ml-dsa-44', 'ml-dsa-65', or 'ml-dsa-87'.
NOTE: CAs may not support all key sizes.
Pass `$null` (or an empty string) to clear the preference and use the module default. Omitting this parameter leaves the current preference unchanged.

```yaml
Type: String
Parameter Sets: (All)
Aliases:

Required: False
Position: Named
Default value: None
Accept pipeline input: False
Accept wildcard characters: False
```

### CommonParameters
This cmdlet supports the common parameters: -Debug, -ErrorAction, -ErrorVariable, -InformationAction, -InformationVariable, -OutVariable, -OutBuffer, -PipelineVariable, -Verbose, -WarningAction, and -WarningVariable. For more information, see [about_CommonParameters](http://go.microsoft.com/fwlink/?LinkID=113216).

## Related Links

[Get-PAServer](Get-PAServer.md)
