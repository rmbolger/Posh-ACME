@{

RootModule = 'Posh-ACME.psm1'
ModuleVersion = '4.38.0'
GUID = '5f52d490-68dd-411c-8252-828c199a4e63'
Author = 'Ryan Bolger'
Copyright = '(c) 2018 Ryan Bolger. All rights reserved.'
Description = 'ACME protocol client for obtaining certificates using Let''s Encrypt (or other ACME compliant CA)'
CompatiblePSEditions = @('Desktop','Core')
PowerShellVersion = '5.1'
DotNetFrameworkVersion = '4.7.1'

# Assemblies that must be loaded prior to importing this module
RequiredAssemblies = @(
    'System.Net.Http'
)

# Format files (.ps1xml) to be loaded when importing this module
FormatsToProcess = 'Posh-ACME.Format.ps1xml'

# Functions to export from this module, for best performance, do not use wildcards and do not delete the entry, use an empty array if there are no functions to export.
FunctionsToExport = @(
    'Complete-PAOrder'
    'Export-PAAccountKey'
    'Get-DnsPersistAccountDigest'
    'Get-DnsAcctLabel'
    'Get-KeyAuthorization'
    'Get-PAAccount'
    'Get-PAAuthorization'
    'Get-PACertificate'
    'Get-PAOrder'
    'Get-PAPlugin'
    'Get-PAPluginArgs'
    'Get-PAProfile'
    'Get-PAServer'
    'Get-PublishedPersistChallenge'
    'Install-PACertificate'
    'Invoke-HttpChallengeListener'
    'New-PAAccount'
    'New-PACertificate'
    'New-PAOrder'
    'New-PAAuthorization'
    'Publish-Challenge'
    'Publish-DnsPersistChallenge'
    'Remove-PAAccount'
    'Remove-PAOrder'
    'Remove-PAServer'
    'Revoke-PAAuthorization'
    'Revoke-PACertificate'
    'Save-Challenge'
    'Send-ChallengeAck'
    'Set-PAAccount'
    'Set-PAOrder'
    'Set-PAServer'
    'Submit-ChallengeValidation'
    'Submit-OrderFinalize'
    'Submit-Renewal'
    'Unpublish-Challenge'
    'Unpublish-DnsPersistChallenge'
)

# Cmdlets to export from this module, for best performance, do not use wildcards and do not delete the entry, use an empty array if there are no cmdlets to export.
CmdletsToExport = @()

# Variables to export from this module
VariablesToExport = @()

# Aliases to export from this module, for best performance, do not use wildcards and do not delete the entry, use an empty array if there are no aliases to export.
AliasesToExport = @(
    'Get-PAAuthorizations'
)

PrivateData = @{

    PSData = @{

        Prerelease = 'beta2'

        # Tags applied to this module. These help with module discovery in online galleries.
        Tags = 'LetsEncrypt','ssl','tls','certificates','acme','Linux','Mac'

        # A URL to the license for this module.
        LicenseUri = 'https://github.com/rmbolger/Posh-ACME/blob/main/LICENSE'

        # A URL to the main website for this project.
        ProjectUri = 'https://github.com/rmbolger/Posh-ACME'

        # A URL to an icon representing this module.
        # IconUri = ''

        # ReleaseNotes of this module
        ReleaseNotes = @'
## Unreleased Changes

* BouncyCastle crypto library dependency changes
  * BouncyCastle has been upgraded to version 2.7.0
  * Instead of being a direct module dependency, all BouncyCastle functionality has been migrated to an embedded helper module which loads it in an AssemblyLoadContext in PowerShell 7.2+. This prevents version conflicts with any other modules that may be using BouncyCastle and allows us to upgrade versions more freely.
  * The AssemblyLoadContext isolation is not available in Windows PowerShell 5.1. If you run into version conflicts, please use PowerShell 7 instead.
* *Support Change:* As of this version, I will no longer be maintaining the Posh-ACME.net46 build that is compatible with Windows PowerShell 5.1 running on .NET Framework 4.6.1. Your environment must be on at least .NET Framework 4.7.1 to run in PowerShell 5.1.
* *Breaking Change:* `Export-PAAccountKey` now exports EC keys in PKCS#8 format by default, matching RSA keys. Use the new `-LegacyFormat` switch to export EC keys in the older SEC1 format or RSA keys in PKCS#1 format.
* Added ML-DSA Support for ACME Accounts and Certificates
  * All *KeyLength parameters now accept `ml-dsa-44`, `ml-dsa-65`, and `ml-dsa-87`.
  * Key and CSR import workflows now accept ML-DSA-44/65/87 based files.
  * Imported ML-DSA keys must be PKCS#8 and contain the seed value.
  * Check for support with your CA before attempting to use these.
* Started adding support for Merkle Tree certificates (MTC)
  * Added the `IsMTC` property to certificate objects to identify Merkle Tree certificates.
  * Fixed cert chain handling when there is no chain served
* ARI check errors now get added to the failure warning instead of emitted as a non-terminating error
* Fixed non-deterministic file order in generated PFX files which can break compatibility with some software/libraries when files are not in leaf-first chain order. (#683)
* Fixed RFC2136 plugin support for double-quoted TXT values for dns-persist-01 (#729) (Thanks @moons-14)
* Added Private DNS support to Azure plugin plus code cleanup and logging tweaks (#640)
* Fixed GermanCloud support for Azure plugin
* Fixed Azure certificate authentication with CNG RSA keys in Windows PowerShell.
'@

    }

}

}
