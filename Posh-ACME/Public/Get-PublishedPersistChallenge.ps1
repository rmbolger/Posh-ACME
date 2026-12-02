function Get-PublishedPersistChallenge {
    [CmdletBinding()]
    param (
    )

    Process {

        $pubCachePath = Join-Path (Get-ConfigRoot) 'PersistedChallenges.json'
        if (-not (Test-Path $pubCachePath)) {
            return
        }

        $storedCache = @(Get-Content $pubCachePath -Raw | ConvertFrom-Json)
        $needsMigration = @($storedCache | Where-Object { $_.PSObject.Properties['hashAcctUri'] }).Count -gt 0
        $pubCache = @(ConvertTo-PersistedChallengeCache $storedCache)
        if ($needsMigration) {
            ConvertTo-Json -InputObject $pubCache -Depth 5 | Set-Content $pubCachePath
        }

        # Output the contents of the cache in a form that could potentially be piped
        # or splatted to Unpublish-DnsPersistChallenge
        $pubCache | Select-Object -Property @{
            Name='Domain'; Expression={$_.fqdn}
        },@{
            Name='AccountDigest'; Expression={$_.accountDigest}
        },@{
            Name='LegacyWireFormat'; Expression={[bool]$_.legacyWireFormat}
        },@{
            Name='IssuerDomainName'; Expression={$_.issuer}
        },@{
            Name='AllowWildcard'; Expression={$_.addWildcard}
        },@{
            Name='PersistUntil'; Expression={
                if ($_.persistUntil) {
                    [DateTimeOffset]::FromUnixTimeSeconds($_.persistUntil)
                } else {
                    [Nullable[DateTimeOffset]]$null
                }
            }
        },@{
            Name='FromAccountUri'; Expression={$_.fromAcctUri}
        },@{
            Name='FromAccountThumbprint'; Expression={$_.fromAcctThumb}
        }
    }
}
