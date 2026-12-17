# RFC 9773 per-certificate polling and error handling: https://www.rfc-editor.org/rfc/rfc9773.html#section-4.3
function Invoke-ARICheck {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [PSTypeName('PoshACME.PAOrder')]$Order
    )

    $server = Get-PAServer
    if (-not $server -or $server.DisableARI -or -not $server.renewalInfo) {
        return
    }

    Write-Verbose "Checking for updated renewal window via ARI"
    $now = Get-DateTimeOffsetNow

    # Retry-After controls when this certificate's RenewalInfo is checked again (RFC 9773 Section 4.3.2).
    if ($Order.ARIRetryAfter) {
        $existingRetryAfter = [DateTimeOffset]::MinValue
        if ([DateTimeOffset]::TryParse(
                $Order.ARIRetryAfter,
                [Globalization.CultureInfo]::InvariantCulture,
                [Globalization.DateTimeStyles]::AssumeUniversal,
                [ref]$existingRetryAfter
            ) -and $now -lt $existingRetryAfter)
        {
            Write-Verbose "Skipping ARI check for order '$($Order.Name)' until $($Order.ARIRetryAfter)"
            return
        }
    }

    $cert = $Order | Get-PACertificate
    if (-not $cert.ARIId) {
        Write-Warning "Unable to check ARI renewal window because cert object is missing ARIId value."
        return
    }

    $queryParams = @{
        Uri = '{0}/{1}' -f $server.renewalInfo,$cert.ARIId
        UserAgent = $script:USER_AGENT
        Headers = $script:COMMON_HEADERS
        ErrorAction = 'Stop'
        Verbose = $false
    }

    try {
        Write-Debug "GET $($queryParams.Uri)"
        $response = Invoke-WebRequest @queryParams @script:UseBasic
        Write-Debug "Response:`n$($response.Content)"
    } catch {
        $requestError = $_
        $statusCode = 0
        try { $statusCode = [int]$requestError.Exception.Response.StatusCode } catch {}

        $exception = $requestError.Exception
        $isTemporaryError = $statusCode -ge 500 -and $statusCode -lt 600
        if ($statusCode -eq 0) {
            while ($exception -and -not $isTemporaryError) {
                if ($exception -is [System.TimeoutException] -or
                    $exception -is [System.Threading.Tasks.TaskCanceledException] -or
                    ($exception -is [System.Net.WebException] -and
                        $exception.Status -eq [System.Net.WebExceptionStatus]::Timeout))
                {
                    $isTemporaryError = $true
                }
                $exception = $exception.InnerException
            }
        }

        # RFC 9773 Section 4.3.3 recommends exponential backoff for temporary errors.
        # This client uses a fixed local delay, persisted in ARIRetryAfter, to suppress rapid repeat attempts.
        $retryHours = if ($isTemporaryError) { 1 } else { 6 }
        $retryAt = (Get-DateTimeOffsetNow).AddHours($retryHours).UtcDateTime
        $Order | Add-Member 'ARIRetryAfter' (Repair-ISODate $retryAt) -Force

        # Windows PowerShell exposes the response stream; PowerShell 7 uses ErrorDetails.
        $body = $requestError.ErrorDetails.Message
        if ($requestError.Exception -is [System.Net.WebException] -and $requestError.Exception.Response) {
            try {
                $reader = [IO.StreamReader]::new($requestError.Exception.Response.GetResponseStream())
                try {
                    if ($reader.BaseStream.CanSeek) {
                        $reader.BaseStream.Position = 0
                        $reader.DiscardBufferedData()
                    }
                    $body = $reader.ReadToEnd()
                }
                finally { $reader.Dispose() }
            } catch {
                Write-Debug "Unable to read ARI error response: $($_.Exception.Message)"
            }
        }

        $detail = $requestError.Exception.Message
        if ($body) {
            try {
                $problem = $body | ConvertFrom-Json -ErrorAction Stop
                if ($problem.type -is [string] -and $problem.detail -is [string] -and
                    -not [string]::IsNullOrWhiteSpace($problem.detail))
                {
                    $detail = $problem.detail
                }
            } catch {
                Write-Debug "ARI error response was not valid JSON: $($_.Exception.Message)"
            }
        }
        Write-Warning "ARI request failed: $detail`nThe next check is scheduled after $retryHours hour(s)."
        return
    }

    $now = Get-DateTimeOffsetNow
    $retryAfterValue = $response.Headers['Retry-After'] | Select-Object -First 1
    $retryAt = [DateTimeOffset]::MinValue
    $retryAfterValid = $false

    # Apply reasonable polling limits; RFC 9773 Section 4.3.2 gives one minute and one day as examples.
    if ($retryAfterValue -match '^\d+$') {
        [long]$retryAfterSeconds = 0
        $retryAfterValid = [long]::TryParse(
            $retryAfterValue,
            [Globalization.NumberStyles]::None,
            [Globalization.CultureInfo]::InvariantCulture,
            [ref]$retryAfterSeconds
        )
        if ($retryAfterValid) {
            $retryAfterSeconds = [Math]::Max(60, [Math]::Min(86400, $retryAfterSeconds))
            $retryAt = $now.AddSeconds($retryAfterSeconds)
        }
    } else {
        $retryAfterDate = [DateTimeOffset]::MinValue
        $retryAfterValid = [DateTimeOffset]::TryParse(
            $retryAfterValue,
            [Globalization.CultureInfo]::InvariantCulture,
            [Globalization.DateTimeStyles]::AssumeUniversal,
            [ref]$retryAfterDate
        )
        if ($retryAfterValid) {
            $delaySeconds = ($retryAfterDate - $now).TotalSeconds
            $delaySeconds = [Math]::Max(60, [Math]::Min(86400, $delaySeconds))
            $retryAt = $now.AddSeconds($delaySeconds)
        }
    }

    if (-not $retryAfterValid) {
        # Invalid or missing Retry-After is a long-term error: retry after six hours or a local default (RFC 9773 Section 4.3.3).
        $retryAt = $now.AddHours(6)
        $Order | Add-Member 'ARIRetryAfter' (Repair-ISODate $retryAt.UtcDateTime) -Force
        Write-Warning "ARI response did not contain a valid Retry-After header. The next check is scheduled after six hours."
        return
    }

    try {
        $resp = $response.Content | ConvertFrom-Json -ErrorAction Stop
    } catch {
        # Invalid RenewalInfo is a long-term error (RFC 9773 Section 4.3.3).
        $retryAt = $now.AddHours(6)
        $Order | Add-Member 'ARIRetryAfter' (Repair-ISODate $retryAt.UtcDateTime) -Force
        Write-Warning "ARI response was not valid JSON. The next check is scheduled after six hours."
        $PSCmdlet.WriteError($_)
        return
    }

    $startString = Repair-ISODate $resp.suggestedWindow.start
    $endString = Repair-ISODate $resp.suggestedWindow.end
    $timestampPattern = '^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}(?:\.\d+)?(?:Z|[+-]\d{2}:\d{2})$'
    $startTime = [DateTimeOffset]::MinValue
    $endTime = [DateTimeOffset]::MinValue
    # RenewalInfo requires RFC 3339 bounds with end later than start; invalid objects are long-term errors (RFC 9773 Sections 4.2 and 4.3.3).
    $validWindow = $resp.suggestedWindow -and
        $startString -match $timestampPattern -and
        $endString -match $timestampPattern -and
        [DateTimeOffset]::TryParse(
            $startString,
            [Globalization.CultureInfo]::InvariantCulture,
            [Globalization.DateTimeStyles]::None,
            [ref]$startTime
        ) -and
        [DateTimeOffset]::TryParse(
            $endString,
            [Globalization.CultureInfo]::InvariantCulture,
            [Globalization.DateTimeStyles]::None,
            [ref]$endTime
        ) -and
        $endTime -gt $startTime

    if (-not $validWindow) {
        $retryAt = $now.AddHours(6)
        $Order | Add-Member 'ARIRetryAfter' (Repair-ISODate $retryAt.UtcDateTime) -Force
        Write-Warning "ARI response contained an invalid suggestedWindow. The next check is scheduled after six hours."
        return
    }

    $Order | Add-Member 'ARIRetryAfter' (Repair-ISODate $retryAt.UtcDateTime) -Force
    $renewAfter = Repair-ISODate $startString
    if ($renewAfter -ne $Order.RenewAfter) {
        Write-Verbose "Updating renewal window to $renewAfter from ARI response"
        $Order.RenewAfter = $renewAfter

        if ($resp.explanationURL) {
            Write-Warning "The ACME Server has suggested an updated renewal window. Visit the following URL for more information:`n$($resp.explanationURL)"
        }
    }

    if ($now -gt $startTime) {
        Write-Warning "The ACME Server has indicated this order's certificate should be renewed AS SOON AS POSSIBLE."
    }
}
