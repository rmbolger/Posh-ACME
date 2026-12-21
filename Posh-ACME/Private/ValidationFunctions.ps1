function Test-IPShaped {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory,Position=0)]
        [string]$IPString,
        [switch]$ThrowOnFail
    )

    # In various circumstances, we need to validate whether a string is an IPv4 or
    # IPv6 address or neither (because it's a domain name). We don't actually care
    # if the string is a valid IP address, just whether it is shaped like one to
    # determine whether to handle it as an IP or FQDN. Server side things will do
    # the actual validation later.
    $reIPv4 = [regex]'^\d{1,3}\.\d{1,3}\.\d{1,3}\.\d{1,3}$'

    # check if the string matches the IPv4 regex or looks like an IPv6 address (contains a colon)
    if ($IPString -match $reIPv4 -or $IPString -like '*:*') {
        return $true
    }

    if ($ThrowOnFail) {
        throw "Invalid IP address: $IPString"
    }
    return $false
}

function Test-PersistUntilExpiry {
    [CmdletBinding()]
    param(
        # the authorization identifier as returned by the ACME server, possibly with a wildcard prefix
        [Parameter(Mandatory)]
        [string]$Identifier,

        [Parameter(Mandatory)]
        [string]$IssuerDomainName
    )

    # match the identifier form that Publish-DnsPersistChallenge stores in the cache
    $idRaw = if ($Identifier.StartsWith('*.', [StringComparison]::Ordinal)) { $Identifier.Substring(2) } else { $Identifier }
    $idConverted = if (Test-IPShaped $idRaw) { $idRaw.ToLowerInvariant() } else { ConvertTo-DnsPersistDomain $idRaw }

    # Lossy match. The cache entry's account hash isn't compared because it depends on whether
    # -NoDomainCorrelationMitigation was used. No DNS queries are made.
    $expiryCutoff = [DateTimeOffset]::UtcNow.AddHours(1)
    $expiring = @(Get-PublishedPersistChallenge) | Where-Object {
        $_.Domain -eq $idConverted -and
        $_.IssuerDomainName -eq $IssuerDomainName -and
        $_.PersistUntil -and $_.PersistUntil -le $expiryCutoff
    }
    if ($expiring) {
        Write-Warning "The cached dns-persist-01 record for $idConverted has a persistUntil of $($expiring[0].PersistUntil.ToString('o')), which has expired or expires within 1 hour."
    }
}

function Test-SecureStringNotNullOrEmpty {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [securestring]$SecureString,
        [switch]$ThrowOnFail
    )

    $errorMessage = 'The argument is null or empty. Provide an argument that is not null or empty, and then try the command again.'

    # we can get the length without decrypting, so check that first
    if ($SecureString.Length -le 0) {
        if ($ThrowOnFail) {
            throw [Management.Automation.ValidationMetadataException] $errorMessage
        }
        return $false
    }

    $strPlain = [pscredential]::new('u',$SecureString).GetNetworkCredential().Password

    if ([String]::IsNullOrEmpty($strPlain)) {
        if ($ThrowOnFail) {
            throw [Management.Automation.ValidationMetadataException] $errorMessage
        }
        return $false
    }

    return $true
}

function Test-ChallengeToken {
    param(
        [string]$Token,
        [switch]$ThrowOnFail
    )

    if ($Token -cmatch '\A[A-Za-z0-9_-]+\z') {
        return $true
    }

    if ($ThrowOnFail) {
        throw "Challenge token must not be empty and may contain only characters from the base64url alphabet (A-Z, a-z, 0-9, '-' and '_')."
    }
    return $false
}

function Test-DirUrl {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory,Position=0)]
        [string]$DirectoryUrl,
        [switch]$ThrowOnFail
    )

    # anything that begins with https:// is hypothetically ok
    # we're not going to actually query the directory here
    if ($DirectoryUrl -like 'https://*') {
        return $true
    }

    # anything else must exist in our WellKnownDirs object
    if ($script:WellKnownDirs.ContainsKey($DirectoryUrl)) {
        return $true
    }

    # otherwise, fail
    if ($ThrowOnFail) {
        throw "$_ is invalid. Must be $($script:WellKnownDirs.Keys -join ',') or a full https:// URL."
    } else {
        return $false
    }
}

function Test-FriendlyName {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory,Position=0)]
        [string]$FriendlyName,
        [switch]$ThrowOnFail
    )

    # Since our object names ultimately correspond to filesystem paths,
    # we want to be overly cautious with the characters we allow so things
    # remain cross-platform friendly. We're also going to exclude some
    # characters that are technically cross-platform friendly but have special
    # meaning in some shells.

    $reFriendly = [regex]'^[0-9a-zA-Z-._!]+$'

    if ($FriendlyName -match $reFriendly) {
        return $true
    }

    # otherwise, fail
    if ($ThrowOnFail) {
        throw "'$_' contains incompatible characters. Please use only A-Z, a-z, 0-9, or any of '-._!'"
    } else {
        return $false
    }
}

function Test-IdentifierChars {
    param (
        [string]$Identifier,
        [switch]$ThrowOnFail
    )

    # ACME identifiers can currently consist of punycode FQDNs including wildcards,
    # IPv4 addresses, and IPv6 addresses which basically means we need to allow letters,
    # numbers, asterisks, hyphens, underscores, dots, and colons.
    # We should fail/throw if the identifier contains invalid characters

    if ($Identifier -cmatch '\A[0-9a-zA-Z._*:-]+\z') {
        return $true
    }

    if ($ThrowOnFail) {
        $msg = "'$Identifier' contains incompatible characters. Must be a valid domain name (with optional wildcard) or IPv4 or IPv6 address."
        throw [Management.Automation.ValidationMetadataException] $msg
    }
    return $false
}

function Test-Key {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory,Position=0)]
        [object]$Key,
        [switch]$ThrowOnFail,
        [switch]$PrivateOnly
    )

    if ($Key -is [System.Collections.IDictionary]) {
        try {
            $validKey = ConvertTo-MLDsaKey -Jwk $Key -ErrorAction Stop
        } catch [ArgumentException], [FormatException] {
            if ($ThrowOnFail) { throw }
            return $false
        }

        if ($PrivateOnly -and -not $validKey.Contains('priv')) {
            if ($ThrowOnFail) {
                throw [Management.Automation.ValidationMetadataException] "Supplied Key has no private key portion."
            }
            return $false
        }
        return $true
    }

    # Native keys must be RSA or ECDsa.

    if ($Key -isnot [Security.Cryptography.RSA] -and $Key -isnot [Security.Cryptography.ECDsa]) {
        if ($ThrowOnFail) {
            throw [Management.Automation.ValidationMetadataException] "Invalid key type."
        }
        return $false
    }

    # For RSA keys, Windows supports a huge range of key sizes. But LE's current Boulder server only supports
    # between 2048-4096 keys. So we'll limit to that until someone complains.
    # https://msdn.microsoft.com/en-us/library/system.security.cryptography.rsacryptoserviceprovider.keysize(v=vs.110).aspx

    if ($Key -is [Security.Cryptography.RSA] -and ($Key.KeySize -lt 2048 -or $Key.KeySize -gt 4096 -or ($Key.KeySize % 128) -ne 0)) {
        if ($ThrowOnFail) {
            throw [Management.Automation.ValidationMetadataException] "RSA key size out of range. Must be 2048-4096 (divisible by 128)."
        }
        return $false
    }

    # For EC keys, LE's current Boulder server only supports P-256 and P-384, but may support P-521 in the future.
    # In all testing so far, the KeySize matches the "P-xxxx" curve name. So we'll just use that to test
    # until someone finds a contrary example. The alternative is checking $Key.Key.Algorithm, but that's not currently
    # working against PowerShell Core.

    if ($Key -is [Security.Cryptography.ECDsa] -and $Key.KeySize -notin 256,384,521) {
        if ($ThrowOnFail) {
            throw [Management.Automation.ValidationMetadataException] "EC curve out of range. Must be P-256, P-384, or P-521."
        }
        return $false
    }

    if ($PrivateOnly) {
        if ($Key -is [Security.Cryptography.RSACryptoServiceProvider]) {
            if ($Key.PublicOnly) {
                if ($ThrowOnFail) {
                    throw [Management.Automation.ValidationMetadataException] "Supplied Key has no private key portion."
                }
                return $false
            }
        } else {
            # Other RSA and ECDsa providers do not expose a common PublicOnly property.
            try {
                $Key.ExportParameters($true) | Out-Null
            } catch [Security.Cryptography.CryptographicException] {
                if ($ThrowOnFail) {
                    throw [Management.Automation.ValidationMetadataException]::new(
                        "Private key is missing or cannot be exported.", $_.Exception)
                }
                return $false
            }
        }
    }

    return $true
}

function Test-KeyLength {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [string]$KeyLength,
        [switch]$ThrowOnFail
    )

    # For RSA keys, Windows supports a huge range of key sizes. But LE's current Boulder server only supports
    # between 2048-4096 keys. So we'll limit to that until someone complains.
    # https://msdn.microsoft.com/en-us/library/system.security.cryptography.rsacryptoserviceprovider.keysize(v=vs.110).aspx

    # 2020-09-17: LE is now restricting RSA key sizes to only 2048, 3072, and 4096
    # https://community.letsencrypt.org/t/issuing-for-common-rsa-key-sizes-only/133839

    # For EC keys, LE's current Boulder server only supports P-256 and P-384, but we'll
    # also allow P-521 for other CAs or when Boulder supports it eventually.

    # Accept the standardized ML-DSA parameter sets for account and certificate keys.
    # https://www.rfc-editor.org/rfc/rfc9881.html

    # short circuit supported EC keys, common RSA keys, and ML-DSA keys
    if ($KeyLength -in 'ec-256','ec-384','ec-521','2048','3072','4096','ml-dsa-44','ml-dsa-65','ml-dsa-87') {
        return $true
    }

    $errorMessage = "Must be 'ec-256','ec-384','ec-521' for EC keys or between 2048-4096 (divisible by 128) for RSA keys or 'ml-dsa-44','ml-dsa-65','ml-dsa-87' for ML-DSA keys"

    # everything else should at least be a parseable integer
    try { $len = [int]::Parse($KeyLength) }
    catch {
        if ($ThrowOnFail) {
            throw [Management.Automation.ValidationMetadataException] $errorMessage
        }
        return $false
    }

    # LE supports 2048-4096
    # Windows claims to support 8-bit increments (mod 128)
    if ($len -lt 2048 -or $len -gt 4096 -or ($len % 128) -ne 0) {
        if ($ThrowOnFail) {
            throw [Management.Automation.ValidationMetadataException] $errorMessage
        }
        return $false
    }

    return $true
}

function Test-PluginName {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory,Position=0)]
        [string[]]$PluginName,
        [switch]$ThrowOnFail
    )

    foreach ($name in $PluginName) {

        if (-not ($script:Plugins.$name)) {

            if ($ThrowOnFail) {
                throw "$name plugin not found or was invalid."
            } else {
                return $false
            }

        }
    }

    return $true
}

function Test-WinOnly {
    [CmdletBinding()]
    param(
        [switch]$ThrowOnFail
    )

    if ($IsWindows -or $PSVersionTable.PSEdition -eq 'Desktop') {
        return $true
    } else {
        if ($ThrowOnFail) {
            $errorMessage = "Only supported on Windows platforms."
            throw [Management.Automation.ValidationMetadataException]$errorMessage
        }
        return $false
    }

}
