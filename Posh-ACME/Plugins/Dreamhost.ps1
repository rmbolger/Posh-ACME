function Get-CurrentPluginType { 'dns-01' }

function Add-DnsTxt {
    [CmdletBinding(DefaultParameterSetName='Secure')]
    param(
        [Parameter(Mandatory,Position=0)]
        [string]$RecordName,
        [Parameter(Mandatory,Position=1)]
        [string]$TxtValue,
        [Parameter(ParameterSetName='Secure',Mandatory,Position=2)]
        [securestring]$DreamhostApiKeySecure,
        [Parameter(ParameterSetName='DeprecatedInsecure',Mandatory,Position=2)]
        [string]$DreamhostApiKey,
        [Parameter(ValueFromRemainingArguments)]
        $ExtraParams
    )

    # grab the plain text key
    if ('Secure' -eq $PSCmdlet.ParameterSetName) {
        $DreamhostApiKey = [pscredential]::new('a',$DreamhostApiKeySecure).GetNetworkCredential().Password
    }

    $headers = @{
        'Authorization' = "Bearer $DreamhostApiKey"
        'Content-Type'  = 'application/json'
    }

    Write-Verbose "Attempting to find hosted zone for $RecordName"
    if (-not ($zone = Find-DreamhostZone $RecordName $headers)) {
        throw "Unable to find a DreamHost zone for $RecordName. Make sure the domain is managed by DreamHost DNS."
    }
    $recShort = $RecordName -ireplace "\.?$([regex]::Escape($zone))$",''
    if ($recShort -eq '') { $recShort = '@' }

    $uri = "https://api.dreamhost.com/v1/dns/$zone"
    $recs = Get-DreamhostRecords $uri $headers $recShort

    # multiple values at the challenge name make resolver answers ambiguous,
    # but deleting them could remove something we don't own, so warn and
    # error out for manual cleanup instead of picking one to replace
    if ($recs.Count -gt 1) {
        $curVals = ($recs | ForEach-Object { "'$($_.value)'" }) -join ', '
        Write-Warning "Multiple TXT records exist for '$recShort' in zone $zone ($curVals)."
        throw "More than one TXT record exists for '$recShort' in zone $zone. Manually remove all but the desired value ('$TxtValue') in the Dreamhost DNS manager before continuing."
    }

    # the key values in a TXT record are case sensitive, record names are not
    $rec = $recs | Where-Object { $_.value -ceq $TxtValue } | Select-Object -First 1

    if ($rec) {
        Write-Debug "Record $RecordName already contains $TxtValue. Nothing to do."
    } elseif ($recs.Count -eq 1) {
        if ($pMsg = Get-DreamhostProtectedMessage $recs[0] 'updated') { throw $pMsg }
        $queryParams = @{
            Uri = $uri
            Method = 'Put'
            Headers = $headers
            Body = @{
                currentRecord = @{
                    name  = $recs[0].name
                    type  = 'TXT'
                    value = $recs[0].value
                }
                newRecord = @{
                    name   = $recShort
                    type   = 'TXT'
                    fields = @{ content = $TxtValue }
                }
            } | ConvertTo-Json -Depth 5
            Verbose = $false
            ErrorAction = 'Stop'
        }
        Write-Verbose "Replacing the existing TXT record for $RecordName with value $TxtValue"
        Write-Debug "PUT $($queryParams.Uri)`n$($queryParams.Body)"
        try {
            $task = Invoke-RestMethod @queryParams @script:UseBasic
        } catch {
            throw (Get-DreamhostErrorMessage $_ "update the TXT record '$RecordName'")
        }
    } else {
        $queryParams = @{
            Uri = $uri
            Method = 'Post'
            Headers = $headers
            Body = @{
                records = @(@{
                    name   = $recShort
                    type   = 'TXT'
                    fields = @{ content = $TxtValue }
                })
            } | ConvertTo-Json -Depth 5
            Verbose = $false
            ErrorAction = 'Stop'
        }
        Write-Verbose "Adding a TXT record for $RecordName with value $TxtValue"
        Write-Debug "POST $($queryParams.Uri)`n$($queryParams.Body)"
        $conflict = $null
        try {
            # record creation is processed asynchronously, but most validation
            # errors like protected or conflicting records are returned immediately
            $task = Invoke-RestMethod @queryParams @script:UseBasic
        } catch {
            # another process may have created the same record between the query
            # above and this request. Only a conflict gets the benefit of the
            # doubt. The verification query decides whether it was a success.
            if ($_.Exception.Response.StatusCode -ne 409) {
                throw (Get-DreamhostErrorMessage $_ "add the TXT record '$RecordName'")
            }
            $conflict = $_
            Write-Debug "The create was rejected as a conflict. Checking whether the record exists anyway."
        }
    }

    if ($task) { Wait-DreamhostTask $task $headers }

    if (-not ((Get-DreamhostRecords $uri $headers $recShort) | Where-Object { $_.value -ceq $TxtValue })) {
        # a rejected create that turned out to be a real conflict is more useful
        # to surface than the failed verification
        if ($conflict) {
            throw (Get-DreamhostErrorMessage $conflict "add the TXT record '$RecordName'")
        }
        throw "Unable to verify the TXT record '$recShort' was created in zone $zone for $RecordName."
    }

    <#
    .SYNOPSIS
        Add a DNS TXT record to Dreamhost DNS

    .DESCRIPTION
        Add a DNS TXT record to Dreamhost DNS

    .PARAMETER RecordName
        The fully qualified name of the TXT record.

    .PARAMETER TxtValue
        The value of the TXT record.

    .PARAMETER DreamhostApiKeySecure
        A Dreamhost v1 API key with 'dns:read' and 'dns:write' permissions. Zone detection requires a record lookup. See related links for the URI to the Dreamhost API key dashboard.

    .PARAMETER DreamhostApiKey
        (DEPRECATED) A Dreamhost v1 API key with 'dns:read' and 'dns:write' permissions. Zone detection requires a record lookup. See related links for the URI to the Dreamhost API key dashboard.

    .PARAMETER ExtraParams
        This parameter can be ignored and is only used to prevent errors when splatting with more parameters than this function supports.

    .EXAMPLE
        $key = Read-Host 'Key' -AsSecureString
        Add-DnsTxt '_acme-challenge.example.com' 'txt-value' $key

        Adds a TXT record for the specified site with the specified value using the default account associated with the given API key.

    .LINK
        https://panel.dreamhost.com/?tree=api.dashboard
    #>
}

function Remove-DnsTxt {
    [CmdletBinding(DefaultParameterSetName='Secure')]
    param(
        [Parameter(Mandatory,Position=0)]
        [string]$RecordName,
        [Parameter(Mandatory,Position=1)]
        [string]$TxtValue,
        [Parameter(ParameterSetName='Secure',Mandatory,Position=2)]
        [securestring]$DreamhostApiKeySecure,
        [Parameter(ParameterSetName='DeprecatedInsecure',Mandatory,Position=2)]
        [string]$DreamhostApiKey,
        [Parameter(ValueFromRemainingArguments)]
        $ExtraParams
    )

    # grab the plain text key
    if ('Secure' -eq $PSCmdlet.ParameterSetName) {
        $DreamhostApiKey = [pscredential]::new('a',$DreamhostApiKeySecure).GetNetworkCredential().Password
    }

    $headers = @{
        'Authorization' = "Bearer $DreamhostApiKey"
        'Content-Type'  = 'application/json'
    }

    Write-Verbose "Attempting to find hosted zone for $RecordName"
    if (-not ($zone = Find-DreamhostZone $RecordName $headers)) {
        throw "Unable to find a DreamHost zone for $RecordName. Make sure the domain is managed by DreamHost DNS."
    }
    $recShort = $RecordName -ireplace "\.?$([regex]::Escape($zone))$",''
    if ($recShort -eq '') { $recShort = '@' }

    $uri = "https://api.dreamhost.com/v1/dns/$zone"

    # the delete command requires the record's canonical value which shouldn't
    # be reconstructed, so look the record up first
    $rec = Get-DreamhostRecords $uri $headers $recShort |
        Where-Object { $_.value -ceq $TxtValue } | Select-Object -First 1

    if ($rec) {
        if ($pMsg = Get-DreamhostProtectedMessage $rec 'removed') { throw $pMsg }
        Write-Verbose "Removing TXT record for $RecordName with value $TxtValue"
        Remove-DreamhostRecord $uri $headers $rec
    } else {
        Write-Debug "Record $RecordName with value $TxtValue doesn't exist. Nothing to do."
    }

    <#
    .SYNOPSIS
        Remove a DNS TXT record from Dreamhost DNS

    .DESCRIPTION
        Remove a DNS TXT record from Dreamhost DNS

    .PARAMETER RecordName
        The fully qualified name of the TXT record.

    .PARAMETER TxtValue
        The value of the TXT record.

    .PARAMETER DreamhostApiKeySecure
        A Dreamhost v1 API key with 'dns:read' and 'dns:write' permissions. Removal requires a record lookup before deleting it. See related links for the URI to the Dreamhost API key dashboard.

    .PARAMETER DreamhostApiKey
        (DEPRECATED) A Dreamhost v1 API key with 'dns:read' and 'dns:write' permissions. Removal requires a record lookup before deleting it. See related links for the URI to the Dreamhost API key dashboard.

    .PARAMETER ExtraParams
        This parameter can be ignored and is only used to prevent errors when splatting with more parameters than this function supports.

    .EXAMPLE
        $key = Read-Host 'Key' -AsSecureString
        Remove-DnsTxt '_acme-challenge.example.com' 'txt-value' $key

        Removes a TXT record for the specified site with the specified value using the default account associated with the given API key.

    .LINK
        https://panel.dreamhost.com/?tree=api.dashboard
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
# https://developers.dreamhost.com/

function Get-DreamhostRecords {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory,Position=0)]
        [string]$Uri,
        [Parameter(Mandatory,Position=1)]
        [hashtable]$Headers,
        [Parameter(Mandatory,Position=2)]
        [string]$RecShort
    )

    $queryParams = @{
        Uri = '{0}?name={1}&type=TXT' -f $Uri, [System.Uri]::EscapeDataString($RecShort)
        Headers = $Headers
        Verbose = $false
        ErrorAction = 'Stop'
    }
    Write-Debug "GET $($queryParams.Uri)"
    try {
        $response = Invoke-RestMethod @queryParams @script:UseBasic
    } catch {
        # the 404 doubles as Find-DreamhostZone's zone test, so it has to keep its
        # status code. Anything else is more useful with the API's own message.
        if ($_.Exception.Response.StatusCode -eq 404) { throw }
        throw (Get-DreamhostErrorMessage $_ "query the TXT records for '$RecShort' in $Uri")
    }

    # always return an array so the caller's record count is trustworthy
    if (!$response.data) { return @() }
    return @($response.data | Where-Object { $_.type -eq 'TXT' -and $_.name -eq $RecShort })
}

function Get-DreamhostProtectedMessage {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory,Position=0)]
        [pscustomobject]$Record,
        [Parameter(Mandatory,Position=1)]
        [string]$Action
    )

    # isProtected is the documented authority on whether a record may be edited and
    # the API's refusal is a bare 403, so name the offending record and its owner.
    if (!$Record.isProtected) { return $null }
    $mgr = if ($Record.managedBy) { "DreamHost's $($Record.managedBy) service" } else { 'DreamHost' }
    return "The TXT record '$($Record.name)' is managed by $mgr and can't be $Action through the API. Change it in the DreamHost control panel instead."
}

function Get-DreamhostErrorMessage {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory,Position=0)]
        [object]$ErrorRecord,
        [Parameter(Mandatory,Position=1)]
        [string]$Action
    )

    # Invoke-RestMethod only reports the status code, but the v1 API returns a
    # machine readable code, a human readable message, and a correlation ID that
    # DreamHost support ask for when a request is refused.
    $ex = $ErrorRecord.Exception
    $body = if ('System.Net.WebException' -eq $ex.GetType().FullName -and $ex.Response) {
        # Desktop edition. A transport level failure has no response to read, so
        # only take this branch when one exists.
        $sr = New-Object IO.StreamReader($ex.Response.GetResponseStream())
        try {
            $sr.BaseStream.Position = 0
            $sr.DiscardBufferedData()
            $sr.ReadToEnd()
        } finally {
            $sr.Dispose()
        }
    } else {
        # Core edition
        $ErrorRecord.ErrorDetails.Message
    }

    $status = if ($ex.Response) { "[HTTP $([int]$ex.Response.StatusCode)]" } else { '[error]' }

    # gateways and proxies can answer with something that isn't the API's JSON,
    # and ConvertFrom-Json throws rather than warning on a bad payload
    $err = $null
    if ($body) {
        try { $err = $body | ConvertFrom-Json -ErrorAction SilentlyContinue } catch { $err = $null }
    }
    if (!$err -or !$err.code) {
        # a proxy in front of the API may explain the failure better than the
        # API's own error format would, so keep a short slice of whatever came back
        $msg = "Failed to $Action on Dreamhost $status $($ex.Message)"
        if ($body) {
            $snip = if ($body.Length -gt 200) { "$($body.Substring(0,200))..." } else { $body }
            $msg += " Response: $snip"
        }
        return $msg
    }

    $msg = "Failed to $Action on Dreamhost $status [$($err.code)] $($err.message)"
    if ($err.requiredPermissions) {
        $msg += " The API key needs the following permission(s): $($err.requiredPermissions -join ', ')."
    }
    if ($err.details) {
        $det = ($err.details | ForEach-Object { "$($_.field): $($_.code)" }) -join '; '
        $msg += " Details: $det"
    }
    if ($err.correlationId) {
        $msg += " Quote correlation ID $($err.correlationId) to DreamHost support."
    }
    return $msg
}

function Wait-DreamhostTask {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory,Position=0)]
        [object]$Task,
        [Parameter(Mandatory,Position=1)]
        [hashtable]$Headers,
        [int]$TimeoutSec = 500
    )

    # some accepted operations don't return a trackable task, nothing to do
    if (!$Task.taskId) { return }

    Write-Debug "Waiting on Dreamhost task $($Task.taskId)"
    $queryParams = @{
        Uri = "https://api.dreamhost.com/v1/tasks/$($Task.taskId)"
        Headers = $Headers
        Verbose = $false
        ErrorAction = 'Stop'
    }
    $sw = [Diagnostics.Stopwatch]::StartNew()
    while ($sw.Elapsed.TotalSeconds -lt $TimeoutSec) {
        try {
            $status = Invoke-RestMethod @queryParams @script:UseBasic
        } catch {
            throw (Get-DreamhostErrorMessage $_ "check the status of Dreamhost task $($Task.taskId)")
        }
        Write-Debug "Task $($Task.taskId) status: $($status.status)"
        if ('success' -eq $status.status) { return }
        if ($status.status -in @('failure','died','killed','canceled')) {
            throw "Dreamhost task $($Task.taskId) ended with status '$($status.status)'"
        }
        Start-Sleep -Seconds 10
    }

    throw "Timed out after $TimeoutSec seconds waiting on Dreamhost task $($Task.taskId) to complete"
}

function Remove-DreamhostRecord {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory,Position=0)]
        [string]$Uri,
        [Parameter(Mandatory,Position=1)]
        [hashtable]$Headers,
        [Parameter(Mandatory,Position=2)]
        [pscustomobject]$Record
    )

    $queryParams = @{
        Uri = $Uri
        Method = 'Delete'
        Headers = $Headers
        Body = @{
            record = @{
                name  = $Record.name
                type  = $Record.type
                value = $Record.value
            }
        } | ConvertTo-Json -Depth 5
        Verbose = $false
        ErrorAction = 'Stop'
    }
    Write-Debug "DELETE $($queryParams.Uri)`n$($queryParams.Body)"

    try {
        Invoke-RestMethod @queryParams @script:UseBasic | Out-Null
    } catch {
        # the record may have been removed since it was looked up
        if ($_.Exception.Response.StatusCode -eq 404) {
            Write-Verbose "Record not found. Assuming it was already removed."
        } else {
            throw (Get-DreamhostErrorMessage $_ "remove the TXT record '$($Record.name)'")
        }
    }
}

function Find-DreamhostZone {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory,Position=0)]
        [string]$RecordName,
        [Parameter(Mandatory,Position=1)]
        [hashtable]$Headers
    )

    # setup a module variable to cache the record to zone mapping
    # so it's quicker to find later
    if (!$script:DreamhostRecordZones) { $script:DreamhostRecordZones = @{} }

    # check for the record in the cache
    if ($script:DreamhostRecordZones.ContainsKey($RecordName)) {
        return $script:DreamhostRecordZones.$RecordName
    }

    # DreamHost supports DNS management of subdomains, so we need to find the
    # closest/deepest zone that would hold the record rather than just adding it
    # to the parent domain. The List DNS records operation acts as the zone
    # check when passed the record's zone-relative name as a filter. A hosted
    # zone returns 200 while any other name returns 404.
    $pieces = $RecordName.Split('.')
    for ($i=1; $i -le ($pieces.Count-2); $i++) {
        $zoneTest = $pieces[$i..($pieces.Count-1)] -join '.'
        $nameTest = $pieces[0..($i-1)] -join '.'
        Write-Debug "Checking $zoneTest"

        try {
            Get-DreamhostRecords "https://api.dreamhost.com/v1/dns/$zoneTest" $Headers $nameTest | Out-Null
        } catch {
            # the zone doesn't exist, keep searching. Throw anything else.
            if ($_.Exception.Response.StatusCode -eq 404) {
                continue
            } else {
                throw
            }
        }

        $script:DreamhostRecordZones.$RecordName = $zoneTest
        return $zoneTest
    }

    return $null
}
