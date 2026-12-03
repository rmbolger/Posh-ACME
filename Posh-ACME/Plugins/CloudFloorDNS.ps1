function Get-CurrentPluginType { 'dns-01' }

function Add-DnsTxt {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory,Position=0)]
        [string]$RecordName,
        [Parameter(Mandatory,Position=1)]
        [string]$TxtValue,
        [Parameter(Mandatory,Position=2)]
        [pscredential]$CFDnsCredential,
        [string]$CFDnsApiRoot = 'https://apiv3.mtgsy.net/api/v1',
        [Parameter(ValueFromRemainingArguments)]
        $ExtraParams
    )

    # find the zone and its records
    $headers = Get-CFDnsHeaders -Credential $CFDnsCredential
    $zoneName,$recs = Find-CFDnsZone -RecordName $RecordName -Headers $headers -ApiRoot $CFDnsApiRoot

    # grab the relative portion of the fqdn
    $recShort = $RecordName -ireplace "\.?$([regex]::Escape($zoneName.TrimEnd('.')))$",''
    if ($recShort -eq "") { $recShort = '@' }

    # Normalize the TxtValue to ensure it is wrapped in quotes
    if ($TxtValue -notmatch '^".*"$') {
        $TxtValue = "`"$TxtValue`""
    }

    # look for a matching record
    $rec = $recs | Where-Object {
        $_.name -eq $recShort -and
        $_.type -eq 'TXT' -and
        $_.content -eq $TxtValue
    }

    if ($rec) {
        Write-Debug "Record $RecordName with value $TxtValue already exists. Nothing to do."
        return
    }

    # construct the request the new TXT record
    $queryParams = @{
        Uri = "$CFDnsApiRoot/dns/zone2/$zoneName/record"
        Method = 'POST'
        Headers = $headers
        ContentType = 'application/json'
        Body = @{
            records = @(
                @{
                    name     = $recShort
                    type     = 'TXT'
                    content  = $TxtValue
                    ttl      = 60
                    disabled = 0
                    comment  = 'Posh-ACME'
                }
            )
        } | ConvertTo-Json -Compress
        Verbose = $false
        Debug = $false
        ErrorAction = 'Stop'
    } + $script:UseBasic

    Write-Verbose "Adding $RecordName with value $TxtValue"
    Write-Debug "POST $($queryParams.Uri)`n$($queryParams.Body)"
    $null = Invoke-RestMethod @queryParams

    <#
    .SYNOPSIS
        Adds a TXT record to CloudFloorDNS.

    .PARAMETER RecordName
        The fully qualified name of the TXT record.

    .PARAMETER TxtValue
        The TXT record value.

    .PARAMETER CFDnsCredential
        The CloudFloorDNS username and API key.

    .PARAMETER CFDnsApiRoot
        The CloudFloorDNS API root URL.
    #>
}

function Remove-DnsTxt {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory,Position=0)]
        [string]$RecordName,
        [Parameter(Mandatory,Position=1)]
        [string]$TxtValue,
        [Parameter(Mandatory,Position=2)]
        [pscredential]$CFDnsCredential,
        [string]$CFDnsApiRoot = 'https://apiv3.mtgsy.net/api/v1',
        [Parameter(ValueFromRemainingArguments)]
        $ExtraParams
    )

    # find the zone and its records
    $headers = Get-CFDnsHeaders -Credential $CFDnsCredential
    $zoneName,$recs = Find-CFDnsZone -RecordName $RecordName -Headers $headers -ApiRoot $CFDnsApiRoot

    # grab the relative portion of the fqdn
    $recShort = $RecordName -ireplace "\.?$([regex]::Escape($zoneName.TrimEnd('.')))$",''
    if ($recShort -eq "") { $recShort = '@' }

    # Normalize the TxtValue to ensure it is wrapped in quotes
    if ($TxtValue -notmatch '^".*"$') {
        $TxtValue = "`"$TxtValue`""
    }

    # look for a matching record
    $rec = $recs | Where-Object {
        $_.name -eq $recShort -and
        $_.type -eq 'TXT' -and
        $_.content -eq $TxtValue
    }

    if (-not $rec) {
        Write-Debug "Record $RecordName with value $TxtValue doesn't exist. Nothing to do."
        return
    }

    # construct the request the new TXT record
    $queryParams = @{
        Uri = "$CFDnsApiRoot/dns/zone2/$zoneName/delete_record"
        Method = 'PATCH'
        Headers = $headers
        ContentType = 'application/json'
        Body = @{
            name     = $recShort
            type     = 'TXT'
            content  = $TxtValue
        } | ConvertTo-Json -Compress
        Verbose = $false
        Debug = $false
        ErrorAction = 'Stop'
    } + $script:UseBasic

    Write-Verbose "Removing $RecordName with value $TxtValue"
    Write-Debug "PATCH $($queryParams.Uri)`n$($queryParams.Body)"
    $null = Invoke-RestMethod @queryParams

    <#
    .SYNOPSIS
        Removes a TXT record from CloudFloorDNS.

    .PARAMETER RecordName
        The fully qualified name of the TXT record.

    .PARAMETER TxtValue
        The TXT record value.

    .PARAMETER CFDnsCredential
        The CloudFloorDNS username and API key.

    .PARAMETER CFDnsApiRoot
        The CloudFloorDNS API root URL.
    #>
}

function Save-DnsTxt {
    [CmdletBinding()]
    param(
        [Parameter(ValueFromRemainingArguments)]
        $ExtraParams
    )

    <#
    .SYNOPSIS
        Not required.

    .DESCRIPTION
        CloudFloorDNS changes are committed immediately.
    #>
}

function Get-CFDnsHeaders {
    param(
        [Parameter(Mandatory)]
        [pscredential]$Credential
    )

    $password = $Credential.GetNetworkCredential().Password
    $encoded = [Convert]::ToBase64String(
        [Text.Encoding]::ASCII.GetBytes("$($Credential.UserName):$password")
    )

    return @{
        Authorization = "Basic $encoded"
        Accept        = 'application/json'
    }
}

function Find-CFDnsZone {
    param(
        [Parameter(Mandatory)]
        [string]$RecordName,
        [Parameter(Mandatory)]
        [hashtable]$Headers,
        [Parameter(Mandatory)]
        [string]$ApiRoot
    )

    # setup a module variable to cache the record to zone mapping
    # so it's quicker to find later
    if (-not $script:CFDnsRecordZones) { $script:CFDnsRecordZones = @{} }

    # check for the record in the cache
    if ($script:CFDnsRecordZones.ContainsKey($RecordName)) {
        $foundZone = $script:CFDnsRecordZones[$RecordName]
    }

    Write-Verbose "Attempting to find hosted zone for $RecordName"

    # We need to find the zone ID for the closest/deepest sub-zone that would
    # contain the record.
    $pieces = $RecordName.Split('.')
    for ($i=0; $i -lt ($pieces.Count-1); $i++) {

        $zoneTest = $pieces[$i..($pieces.Count-1)] -join '.'
        if ($foundZone -and $foundZone -ne $zoneTest) {
            # If we have a cached zone and it doesn't match the current test, skip it.
            continue
        }
        Write-Debug "Checking $zoneTest"

        $queryParams = @{
            Uri = "$ApiRoot/dns/zone2/$zoneTest/record"
            Headers = $headers
            ErrorAction = 'Stop'
            Verbose = $false
            Debug = $false
        }
        $resp = $null

        try {
            Write-Debug "GET $($queryParams.Uri)"
            $resp = Invoke-RestMethod @queryParams
            Write-Debug "Response: $($resp | ConvertTo-Json -Depth 5)"
            $script:CFDnsRecordZones[$RecordName] = $zoneTest
            return $zoneTest,$resp.data.records
        }
        catch {
            if ($_.Exception.Response.StatusCode.value__ -ne 404) {
                throw
            }
        }
    }

    throw "Unable to find a CloudFloorDNS zone for $RecordName"
}
