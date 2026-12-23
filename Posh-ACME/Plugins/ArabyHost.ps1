function Get-CurrentPluginType { 'dns-01' }

function Add-DnsTxt {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory,Position=0)]
        [string]$RecordName,
        [Parameter(Mandatory,Position=1)]
        [string]$TxtValue,
        [Parameter(Mandatory,Position=2)]
        [securestring]$ArabyHostKey,
        [Parameter(ValueFromRemainingArguments)]
        $ExtraParams
    )

    $zone = Find-ArabyHostZone $RecordName $ArabyHostKey

    if (Find-ArabyHostTxt $zone $TxtValue) {
        Write-Debug "Record $RecordName already contains $TxtValue. Nothing to do."
        return
    }

    Write-Verbose "Adding a TXT record for $RecordName with value $TxtValue"
    $body = @{ type = 'TXT'; host = $zone.Host; value = $TxtValue }
    Invoke-ArabyHostApi 'Post' "/domains/$($zone.Name)/dns/records" $ArabyHostKey -Body $body | Out-Null

    <#
    .SYNOPSIS
        Add a DNS TXT record to ArabyHost.

    .DESCRIPTION
        Add a DNS TXT record to a domain registered through ArabyHost's domain API.

    .PARAMETER RecordName
        The fully qualified name of the TXT record.

    .PARAMETER TxtValue
        The value of the TXT record.

    .PARAMETER ArabyHostKey
        The key of ArabyHost's domain API. It starts with ahdp_.

    .PARAMETER ExtraParams
        This parameter can be ignored and is only used to prevent errors when splatting with more parameters than this function supports.

    .EXAMPLE
        $key = Read-Host 'API key' -AsSecureString
        Add-DnsTxt '_acme-challenge.example.com' 'txt-value' -ArabyHostKey $key

        Adds a TXT record for the specified site with the specified value.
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
        [securestring]$ArabyHostKey,
        [Parameter(ValueFromRemainingArguments)]
        $ExtraParams
    )

    $zone = Find-ArabyHostZone $RecordName $ArabyHostKey
    $record = Find-ArabyHostTxt $zone $TxtValue

    if (-not $record) {
        Write-Debug "Record $RecordName with value $TxtValue doesn't exist. Nothing to do."
        return
    }

    Write-Verbose "Removing the TXT record for $RecordName with value $TxtValue"
    $id = [uri]::EscapeDataString($record.id)
    Invoke-ArabyHostApi 'Delete' "/domains/$($zone.Name)/dns/records/$id" $ArabyHostKey | Out-Null

    <#
    .SYNOPSIS
        Remove a DNS TXT record from ArabyHost.

    .DESCRIPTION
        Remove a DNS TXT record from a domain registered through ArabyHost's domain API.

    .PARAMETER RecordName
        The fully qualified name of the TXT record.

    .PARAMETER TxtValue
        The value of the TXT record.

    .PARAMETER ArabyHostKey
        The key of ArabyHost's domain API. It starts with ahdp_.

    .PARAMETER ExtraParams
        This parameter can be ignored and is only used to prevent errors when splatting with more parameters than this function supports.

    .EXAMPLE
        $key = Read-Host 'API key' -AsSecureString
        Remove-DnsTxt '_acme-challenge.example.com' 'txt-value' -ArabyHostKey $key

        Removes a TXT record for the specified site with the specified value.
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
        This provider does not require calling this function to commit changes to DNS records.

    .PARAMETER ExtraParams
        This parameter can be ignored and is only used to prevent errors when splatting with more parameters than this function supports.
    #>
}

############################
# Helper Functions
############################

# API Docs
# https://arabyhost.com/en/domain-reseller/docs/

function Find-ArabyHostZone {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory,Position=0)]
        [string]$RecordName,
        [Parameter(Mandatory,Position=1)]
        [securestring]$ArabyHostKey
    )

    # The API has no call that lists zones by name, so ask for each parent of the
    # record until one of them is a domain of this account. The answer carries the
    # domain's records too, so nothing has to be asked twice. It is not cached,
    # because its records change with every challenge.
    $name = $RecordName.TrimEnd('.')
    $pieces = $name.Split('.')
    for ($i = 0; $i -lt ($pieces.Count - 1); $i++) {
        $zoneTest = $pieces[$i..($pieces.Count - 1)] -join '.'

        # a host with an underscore is never a registered domain
        if ($zoneTest -like '*_*') { continue }

        Write-Debug "Checking $zoneTest"
        $response = Invoke-ArabyHostApi 'Get' "/domains/$zoneTest/dns" $ArabyHostKey -AllowNotFound
        if (-not $response) { continue }

        $recShort = $name -ireplace "\.?$([regex]::Escape($zoneTest))$",''
        if ($recShort -eq [string]::Empty) { $recShort = '@' }

        return [pscustomobject]@{
            Name    = $zoneTest
            Host    = $recShort
            Records = @($response.data.records)
        }
    }

    throw "No domain in this ArabyHost account contains $RecordName"
}

function Find-ArabyHostTxt {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory,Position=0)]
        [pscustomobject]$Zone,
        [Parameter(Mandatory,Position=1)]
        [string]$TxtValue
    )

    # TXT values are case-sensitive
    $Zone.Records | Where-Object {
        $_.type -eq 'TXT' -and $_.host -eq $Zone.Host -and $_.value -ceq $TxtValue
    } | Select-Object -First 1
}

function Invoke-ArabyHostApi {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory,Position=0)]
        [ValidateSet('Get','Post','Delete')]
        [string]$Method,
        [Parameter(Mandatory,Position=1)]
        [string]$Path,
        [Parameter(Mandatory,Position=2)]
        [securestring]$ArabyHostKey,
        [hashtable]$Body,
        [switch]$AllowNotFound
    )

    $key = [pscredential]::new('a',$ArabyHostKey).GetNetworkCredential().Password
    $query = @{
        Uri         = "https://panel.arabyhost.com/api/partner/v1$Path"
        Method      = $Method
        Headers     = @{ Authorization = "Bearer $key"; Accept = 'application/json' }
        ErrorAction = 'Stop'
        # the automatic output would include the key
        Verbose     = $false
        Debug       = $false
    }
    Write-Debug "$($Method.ToUpper()) $($query.Uri)"
    if ($Body) {
        $query.Body = $Body | ConvertTo-Json -Compress
        $query.ContentType = 'application/json'
        Write-Debug $query.Body
    }

    try {
        Invoke-RestMethod @query @script:UseBasic
    } catch {
        # A domain that is not in the account is a 404 with its own code. Anything else,
        # such as a wrong key, is a real problem and has to stop the search for the zone.
        $detail = $null
        if ($_.ErrorDetails.Message) {
            try { $detail = ($_.ErrorDetails.Message | ConvertFrom-Json).error } catch { Write-Debug 'The error is not JSON' }
        }
        if ($AllowNotFound -and $detail.code -eq 'domain_not_found') { return }
        if ($detail.message) { throw "ArabyHost API: $($detail.message) ($($detail.code))" }
        throw
    }
}
