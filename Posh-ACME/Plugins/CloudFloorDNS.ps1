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
        [Parameter()]
        [string]$ZoneId,
        [Parameter(ValueFromRemainingArguments)]
        $ExtraParams
    )

    $zoneName = Find-CFDnsZone -RecordName $RecordName -Credential $CFDnsCredential
    $recordUri = Get-CFDnsRecordUri -ZoneName $zoneName -ZoneId $ZoneId
    $headers = Get-CFDnsHeaders -Credential $CFDnsCredential

    $records = Get-CFDnsRecordObjects -Response (
        Invoke-RestMethod -Uri $recordUri -Method Get -Headers $headers -ErrorAction Stop @script:UseBasic
    )

    $existing = $records | Where-Object {
        (Test-CFDnsRecordName -Record $_ -RecordName $RecordName -ZoneName $zoneName) -and
        (Get-CFDnsRecordValue -Record $_) -eq $TxtValue -and
        (-not $_.type -or $_.type -ieq 'TXT')
    }

    if ($existing) {
        Write-Debug "TXT record $RecordName already contains $TxtValue"
        return
    }

    $body = @{
        name   = "$($RecordName.Trim().TrimEnd('.'))."
        type   = 'TXT'
        data   = $TxtValue
        ttl    = 60
        aux    = '0'
        active = 'Y'
    } | ConvertTo-Json -Compress

    Write-Verbose "Adding TXT record $RecordName"
    Invoke-RestMethod -Uri $recordUri -Method Post -Headers $headers -ContentType 'application/json' -Body $body -ErrorAction Stop @script:UseBasic | Out-Null

    <#
    .SYNOPSIS
        Adds a TXT record to CloudFloorDNS.

    .PARAMETER RecordName
        The fully qualified name of the TXT record.

    .PARAMETER TxtValue
        The TXT record value.

    .PARAMETER CFDnsCredential
        The CloudFloorDNS username and password.

    .PARAMETER ZoneId
        Optional zone identifier.
    #>
}

function Remove-DnsTxt {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory, Position=0)]
        [string]$RecordName,

        [Parameter(Mandatory, Position=1)]
        [string]$TxtValue,

        [Parameter(Mandatory, Position=2)]
        [pscredential]$CFDnsCredential,

        [Parameter()]
        [string]$ZoneId,

        [Parameter(ValueFromRemainingArguments)]
        $ExtraParams
    )

    $zoneName = Find-CFDnsZone -RecordName $RecordName -Credential $CFDnsCredential
    $recordUri = Get-CFDnsRecordUri -ZoneName $zoneName -ZoneId $ZoneId
    $headers = Get-CFDnsHeaders -Credential $CFDnsCredential

    $records = Get-CFDnsRecordObjects -Response (
        Invoke-RestMethod -Uri $recordUri -Method Get -Headers $headers -ErrorAction Stop @script:UseBasic
    )

    $matching = @($records | Where-Object {
        (Test-CFDnsRecordName -Record $_ -RecordName $RecordName -ZoneName $zoneName) -and
        (Get-CFDnsRecordValue -Record $_) -eq $TxtValue -and
        (-not $_.type -or $_.type -ieq 'TXT')
    })

    foreach ($record in $matching) {
        if (-not $record.id) {
            throw "Matched CloudFloorDNS record $RecordName has no record ID"
        }

        $deleteUri = "https://apiv3.mtgsy.net/api/v1/dns/zone/$zoneName/record/$($record.id)"
        if (-not [string]::IsNullOrWhiteSpace($ZoneId)) {
            $deleteUri += "?zone_id=$([uri]::EscapeDataString($ZoneId))"
        }

        Write-Verbose "Removing TXT record $RecordName"
        Invoke-RestMethod -Uri $deleteUri -Method Delete -Headers $headers -ErrorAction Stop @script:UseBasic | Out-Null
    }

    <#
    .SYNOPSIS
        Removes a TXT record from CloudFloorDNS.

    .PARAMETER RecordName
        The fully qualified name of the TXT record.

    .PARAMETER TxtValue
        The TXT record value.

    .PARAMETER CFDnsCredential
        The CloudFloorDNS username and password.

    .PARAMETER ZoneId
        Optional zone identifier.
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
        [pscredential]$Credential
    )

    if (-not $script:CFDnsRecordZones) {
        $script:CFDnsRecordZones = @{}
    }

    if ($script:CFDnsRecordZones.ContainsKey($RecordName)) {
        return $script:CFDnsRecordZones[$RecordName]
    }

    $headers = Get-CFDnsHeaders -Credential $Credential
    $pieces = $RecordName.TrimEnd('.').Split('.')

    for ($i = 0; $i -lt $pieces.Count - 1; $i++) {
        $zoneTest = ($pieces[$i..($pieces.Count - 1)] -join '.')
        $uri = "https://apiv3.mtgsy.net/api/v1/dns/zone/$zoneTest/record"

        try {
            Invoke-RestMethod -Uri $uri -Method Get -Headers $headers -ErrorAction Stop @script:UseBasic | Out-Null
            $script:CFDnsRecordZones[$RecordName] = $zoneTest
            return $zoneTest
        }
        catch {
            if ($_.Exception.Response.StatusCode.value__ -ne 404) {
                throw
            }
        }
    }

    throw "Unable to find a CloudFloorDNS zone for $RecordName"
}

function Get-CFDnsRecordUri {
    param(
        [Parameter(Mandatory)]
        [string]$ZoneName,

        [string]$ZoneId
    )

    $uri = "https://apiv3.mtgsy.net/api/v1/dns/zone/$ZoneName/record"
    if (-not [string]::IsNullOrWhiteSpace($ZoneId)) {
        $uri += "?zone_id=$([uri]::EscapeDataString($ZoneId))"
    }
    return $uri
}

function Get-CFDnsRecordObjects {
    param(
        [AllowNull()]
        [object]$Response
    )

    if ($null -eq $Response) {
        return @()
    }
    if ($Response -is [System.Collections.IDictionary]) {
        foreach ($property in 'records', 'data') {
            if ($Response.Contains($property)) {
                return @($Response[$property])
            }
        }
    }
    if ($Response.PSObject.Properties.Name -contains 'records') {
        return @($Response.records)
    }
    if ($Response.PSObject.Properties.Name -contains 'data') {
        return @($Response.data)
    }
    if ($Response -is [System.Collections.IEnumerable] -and $Response -isnot [string]) {
        return @($Response)
    }
    return @($Response)
}

function Get-CFDnsRecordValue {
    param(
        [Parameter(Mandatory)]
        $Record
    )

    $value = $Record.data
    if ($null -eq $value) { $value = $Record.value }
    if ($null -eq $value) { $value = $Record.content }
    if ($null -eq $value) { $value = $Record.recordValue }
    if ($null -eq $value) { return $null }

    $value = $value.ToString().Trim()
    if ($value.Length -ge 2 -and $value.StartsWith('"') -and $value.EndsWith('"')) {
        $value = $value.Substring(1, $value.Length - 2)
    }
    return $value
}

function Test-CFDnsRecordName {
    param(
        [Parameter(Mandatory)]
        $Record,

        [Parameter(Mandatory)]
        [string]$RecordName,

        [Parameter(Mandatory)]
        [string]$ZoneName
    )

    $target = $RecordName.Trim().TrimEnd('.').ToLowerInvariant()
    foreach ($property in 'name', 'recordName', 'hostname', 'domain') {
        $candidate = $Record.$property
        if ([string]::IsNullOrWhiteSpace($candidate)) { continue }

        $candidate = $candidate.Trim().TrimEnd('.').ToLowerInvariant()
        if ($candidate -eq $target) { return $true }

        if ($candidate -eq '@') {
            $candidate = $ZoneName.ToLowerInvariant()
        }
        elseif ($candidate -notlike '*.*') {
            $candidate = "$candidate.$($ZoneName.ToLowerInvariant())"
        }

        if ($candidate -eq $target) { return $true }
    }
    return $false
}
