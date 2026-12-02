function ConvertTo-PersistedChallengeCache {
    [CmdletBinding()]
    param(
        [Parameter(ValueFromPipeline)]
        [AllowNull()]
        [object[]]$Challenge
    )

    Process {
        foreach ($entry in $Challenge) {
            $accountDigest = $entry.accountDigest
            $legacyWireFormat = $entry.legacyWireFormat
            if ($null -eq $accountDigest -and $entry.PSObject.Properties['hashAcctUri']) {
                $accountDigest = $entry.hashAcctUri
                $legacyWireFormat = $true
            }

            [pscustomobject]@{
                fqdn             = $entry.fqdn
                issuer           = $entry.issuer
                accountDigest    = $accountDigest
                legacyWireFormat = [bool]$legacyWireFormat
                addWildcard      = $entry.addWildcard
                persistUntil     = $entry.persistUntil
                fromAcctUri      = $entry.fromAcctUri
                fromAcctThumb    = $entry.fromAcctThumb
            }
        }
    }
}
