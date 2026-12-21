function Test-ValidIdentifierChars {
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
        throw "'$Identifier' contains incompatible characters. Must be a valid domain name (with optional wildcard) or IPv4 or IPv6 address."
    }
    return $false
}
