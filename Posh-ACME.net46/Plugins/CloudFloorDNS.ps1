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
    $zoneName,$zonePath,$recs = Find-CFDnsZone -RecordName $RecordName -Headers $headers -ApiRoot $CFDnsApiRoot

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

    # construct new TXT record for the appropriate zone
    if ($zonePath -like '/dns/zone2/*') {
        $Body = @{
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
        }
    } else {
        # revert apex '@' to empty string for zone 1
        if ($recShort -eq '@') { $recShort = '' }
        $Body = @{
            name     = $recShort
            type     = 'TXT'
            data     = $TxtValue.Trim('"')
            aux      = '0'
            ttl      = 60
            active   = 'Y'
        }
    }
    $queryParams = @{
        Uri = '{0}{1}/record' -f $CFDnsApiRoot,$zonePath
        Method = 'POST'
        Headers = $headers
        Body = ($Body | ConvertTo-Json -Compress)
        ContentType = 'application/json'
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
    $zoneName,$zonePath,$recs = Find-CFDnsZone -RecordName $RecordName -Headers $headers -ApiRoot $CFDnsApiRoot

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

    # delete the record using the zone specific API endpoint
    if ($zonePath -like '/dns/zone2/*') {
        $queryParams = @{
            Uri = '{0}{1}/delete_record' -f $CFDnsApiRoot,$zonePath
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
    } else {
        $queryParams = @{
            Uri = '{0}{1}/record/{2}' -f $CFDnsApiRoot,$zonePath,$rec.id
            Method = 'DELETE'
            Headers = $headers
            Verbose = $false
            Debug = $false
            ErrorAction = 'Stop'
        } + $script:UseBasic
    }
    Write-Verbose "Removing $RecordName with value $TxtValue"
    Write-Debug "$($queryParams.Method) $($queryParams.Uri)`n$($queryParams.Body)"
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

############################
# Helper Functions
############################

# API Docs:
# https://apiv3.mtgsy.net/docs/v1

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
        $cachedPath = $script:CFDnsRecordZones[$RecordName]
    }

    Write-Verbose "Attempting to find hosted zone for $RecordName"

    if (-not $cachedPath) {
        # Cloudfloor has two different zone hosting areas (1 and 2) but the root /dns endpoint
        # will list all of them across both areas. So grab that first.
        $queryParams = @{
            Uri = "$ApiRoot/dns"
            Headers = $headers
            ErrorAction = 'Stop'
            Verbose = $false
            Debug = $false
        } + $script:UseBasic
        Write-Debug "GET $($queryParams.Uri)"
        $resp = Invoke-RestMethod @queryParams
        Write-Debug "Response: $($resp.data | ConvertTo-Json -Depth 5)"
        $zoneData = $resp.data | Select-Object -Property domainname, zone, @{
            Name = 'path'
            Expression = {
                $area = ''
                if ($_.zone -eq 2) { $area = '2' }
                '/dns/zone{0}/{1}' -f $area, $_.domainname
            }
        }

        # We need to find the zone for the closest/deepest sub-zone that would
        # contain the record.
        $pieces = $RecordName.Split('.')
        for ($i=0; $i -lt ($pieces.Count-1); $i++) {
            $zoneTest = $pieces[$i..($pieces.Count-1)] -join '.'

            $match = $zoneData | Where-Object { $_.domainname -eq $zoneTest }
            if ($match) {
                $cachedPath = $match.path
                $script:CFDnsRecordZones[$RecordName] = $cachedPath
                $zoneName = $match.domainname
                break
            }
        }
    }
    else {
        Write-Debug "Using cached path for $($RecordName): $cachedPath"
        $zoneName = $cachedPath.Split('/')[-1]
    }

    # get a fresh copy of the records for the zone
    $queryParams = @{
        Uri = '{0}{1}/record' -f $ApiRoot, $cachedPath
        Headers = $headers
        ErrorAction = 'Stop'
        Verbose = $false
        Debug = $false
    } + $script:UseBasic
    try {
        Write-Debug "GET $($queryParams.Uri)"
        $resp = Invoke-RestMethod @queryParams
        Write-Debug "Response: $($resp | ConvertTo-Json -Depth 5)"

        # normalize zone 1 data to look like zone 2 so callers can check
        # existence the same way.
        if ($cachedPath -like '/dns/zone/*') {
            # zone 1 puts record data directly under 'data'
            $recs = $resp.data | Select-Object @{
                # zone 2 uses '@' for the apex record
                L='name';E={if (-not $_.name) { '@' } else { $_.name }}
            },type,@{
                # zone 2 wraps TXT values in double quotes
                L='content';E={'"{0}"' -f $_.data}
            },id
            return $zoneName,$cachedPath,$recs
        } else {
            # zone 2 puts record data under a 'records' property
            return $zoneName,$cachedPath,$resp.data.records
        }
    }
    catch {
        if ($_.Exception.Response.StatusCode.value__ -ne 404) {
            throw
        }
    }

    throw "Unable to find a CloudFloorDNS zone for $RecordName"
}
