Describe 'ML-DSA account workflows' {
    BeforeAll {
        Get-ChildItem "$PSScriptRoot\TestFiles\ConfigRoot\" | Copy-Item -Dest 'TestDrive:\' -Recurse
        $env:POSHACME_HOME = 'TestDrive:\'
        Import-Module (Join-Path $PSScriptRoot '..\Posh-ACME\Posh-ACME.psd1') -Force
        InModuleScope Posh-ACME { Import-PAConfig }
        $testRequests = [Collections.Generic.List[string]]::new()
        Mock -ModuleName Posh-ACME Invoke-WebRequest {
            $testRequests.Add($Body)
            [pscustomobject]@{
                Content = '{"status":"valid"}'
                Headers = @{ Location = 'https://acme.test/acme/acct/33333'; 'Replay-Nonce' = 'next-nonce' }
            }
        }
    }

    It 'Creates an account with EAB and rolls its key while signing both requests' {
        $account = New-PAAccount -KeyLength 'ml-dsa-44' -Force -ExtAcctKID 'external-id' -ExtAcctHMACKey 'c2VjcmV0'
        $account.alg | Should -BeExactly 'ML-DSA-44'
        $account.KeyLength | Should -BeExactly 'ml-dsa-44'
        $account.key.priv | Should -Not -BeNullOrEmpty
        (Get-PAAccount -ID $account.id).pubkey.pub | Should -BeExactly $account.pubkey.pub

        InModuleScope Posh-ACME -Parameters @{ Account = $account; RequestJson = $testRequests[-1] } {
            param($Account, $RequestJson)
            $request = $RequestJson | ConvertFrom-Json
            $header = $request.protected | ConvertFrom-Base64Url | ConvertFrom-Json
            $payload = $request.payload | ConvertFrom-Base64Url | ConvertFrom-Json
            $header.alg | Should -BeExactly 'ML-DSA-44'
            $header.jwk.pub | Should -BeExactly $Account.pubkey.pub
            $eab = $payload.externalAccountBinding
            $eabHeader = $eab.protected | ConvertFrom-Base64Url | ConvertFrom-Json
            $eabPayload = $eab.payload | ConvertFrom-Base64Url | ConvertFrom-Json
            $eabHeader.alg | Should -BeExactly 'HS256'
            $eabHeader.kid | Should -BeExactly 'external-id'
            $eabPayload.pub | Should -BeExactly $Account.pubkey.pub
            $hmac = [Security.Cryptography.HMACSHA256]::new([Text.Encoding]::ASCII.GetBytes('secret'))
            try {
                $bytes = [Text.Encoding]::ASCII.GetBytes("$($eab.protected).$($eab.payload)")
                ConvertTo-Base64Url ($hmac.ComputeHash($bytes)) | Should -BeExactly $eab.signature
            } finally { $hmac.Dispose() }

            $nativeType = 'System.Security.Cryptography.MLDsa' -as [type]
            if ($null -ne $nativeType -and $nativeType::IsSupported) {
                $key = $Account.key | ConvertFrom-Jwk
                $native = $nativeType::ImportFromPem((ConvertTo-PemPrivateKey -Jwk $key))
                try {
                    $data = [Text.Encoding]::ASCII.GetBytes("$($request.protected).$($request.payload)")
                    $signature = ConvertFrom-Base64Url $request.signature -AsByteArray
                    $native.VerifyData($data, [byte[]]$signature, [byte[]]@()) | Should -BeTrue
                } finally { $native.Dispose() }
            }
        }

        Set-PAAccount -KeyRollover -KeyLength 'ml-dsa-65'
        $rolled = Get-PAAccount
        $rolled.alg | Should -BeExactly 'ML-DSA-65'
        $rolled.KeyLength | Should -BeExactly 'ml-dsa-65'
        $rolled.pubkey.pub | Should -Not -BeExactly $account.pubkey.pub

        InModuleScope Posh-ACME -Parameters @{ OldAccount = $account; NewAccount = $rolled; RequestJson = $testRequests[-1] } {
            param($OldAccount, $NewAccount, $RequestJson)
            $outer = $RequestJson | ConvertFrom-Json
            $outerHeader = $outer.protected | ConvertFrom-Base64Url | ConvertFrom-Json
            $inner = $outer.payload | ConvertFrom-Base64Url | ConvertFrom-Json
            $innerHeader = $inner.protected | ConvertFrom-Base64Url | ConvertFrom-Json
            $innerPayload = $inner.payload | ConvertFrom-Base64Url | ConvertFrom-Json
            $outerHeader.alg | Should -BeExactly 'ML-DSA-44'
            $innerHeader.alg | Should -BeExactly 'ML-DSA-65'
            $innerHeader.jwk.pub | Should -BeExactly $NewAccount.pubkey.pub
            $innerPayload.oldKey.pub | Should -BeExactly $OldAccount.pubkey.pub
            $innerPayload.account | Should -BeExactly $OldAccount.location

            $nativeType = 'System.Security.Cryptography.MLDsa' -as [type]
            if ($null -ne $nativeType -and $nativeType::IsSupported) {
                foreach ($entry in @(@{ Jws = $outer; Account = $OldAccount }, @{ Jws = $inner; Account = $NewAccount })) {
                    $key = $entry.Account.key | ConvertFrom-Jwk
                    $native = $nativeType::ImportFromPem((ConvertTo-PemPrivateKey -Jwk $key))
                    try {
                        $data = [Text.Encoding]::ASCII.GetBytes("$($entry.Jws.protected).$($entry.Jws.payload)")
                        $signature = ConvertFrom-Base64Url $entry.Jws.signature -AsByteArray
                        $native.VerifyData($data, [byte[]]$signature, [byte[]]@()) | Should -BeTrue
                    } finally { $native.Dispose() }
                }
            }

        }
    }

    It 'Imports an ML-DSA account key and supports rollovers to and from RSA' {
        $keyFile = Join-Path $TestDrive 'account-key.pem'
        $original = InModuleScope Posh-ACME -Parameters @{ KeyFile = $keyFile } {
            param($KeyFile)
            $key = New-MLDsaKey -Algorithm 'ML-DSA-87'
            ConvertTo-PemPrivateKey -Jwk $key | Set-Content $KeyFile -NoNewline
            $key
        }
        $account = New-PAAccount -KeyFile $keyFile -Force
        $account.alg | Should -BeExactly 'ML-DSA-87'
        $account.key.priv | Should -BeExactly $original.priv

        $exportFile = Join-Path $TestDrive 'exported-account-key.pem'
        Export-PAAccountKey -OutputFile $exportFile -Force -LegacyFormat -WarningVariable exportWarning -WarningAction SilentlyContinue
        $exportWarning | Should -Match 'PKCS#8'
        $exported = InModuleScope Posh-ACME -Parameters @{ KeyFile = $exportFile } {
            param($KeyFile)
            New-PAKey -KeyFile $KeyFile
        }
        $exported.JwkKey.priv | Should -BeExactly $original.priv

        Set-PAAccount -KeyRollover -KeyLength '2048'
        (Get-PAAccount).alg | Should -BeExactly 'RS256'
        Set-PAAccount -KeyRollover -KeyFile $keyFile
        $rolled = Get-PAAccount
        $rolled.alg | Should -BeExactly 'ML-DSA-87'
        $rolled.key.priv | Should -BeExactly $original.priv
    }

    It 'Retries a bad nonce with both raw and stored ML-DSA account keys' -Skip:($PSVersionTable.PSEdition -eq 'Desktop') {
        $attempts = [Collections.Generic.List[string]]::new()
        Mock -ModuleName Posh-ACME Invoke-WebRequest {
            $attempts.Add($Body)
            if ($attempts.Count -eq 1) {
                $response = [Net.Http.HttpResponseMessage]::new([Net.HttpStatusCode]::BadRequest)
                $response.Headers.Add('Replay-Nonce', 'retry-nonce')
                $exception = [Microsoft.PowerShell.Commands.HttpResponseException]::new('bad nonce', $response)
                $errorRecord = [Management.Automation.ErrorRecord]::new($exception, 'badNonce', 'InvalidOperation', $null)
                $errorRecord.ErrorDetails = [Management.Automation.ErrorDetails]::new('{"type":"urn:ietf:params:acme:error:badNonce"}')
                throw $errorRecord
            }
            [pscustomobject]@{ Content = '{}'; Headers = @{} }
        }

        foreach ($mode in 'RawKey','Account') {
            $attempts.Clear()
            $retryKey = InModuleScope Posh-ACME -Parameters @{ Mode = $mode } {
                param($Mode)
                $key = New-MLDsaKey -Algorithm 'ML-DSA-44'
                $header = @{ alg = 'ML-DSA-44'; kid = 'account'; nonce = 'first-nonce'; url = 'https://acme.test' }
                if ($Mode -eq 'RawKey') {
                    Invoke-ACME $header '{}' -Key $key | Out-Null
                } else {
                    $account = [pscustomobject]@{ PSTypeName = 'PoshACME.PAAccount'; key = ($key | ConvertTo-Jwk) }
                    Invoke-ACME $header '{}' -Account $account | Out-Null
                }
                $key
            }
            $attempts.Count | Should -Be 2
            $module = Get-Module Posh-ACME
            $nonces = & $module {
                param($Requests, $Key)
                $nativeType = 'System.Security.Cryptography.MLDsa' -as [type]
                $native = if ($null -ne $nativeType -and $nativeType::IsSupported) {
                    $nativeType::ImportFromPem((ConvertTo-PemPrivateKey -Jwk $Key))
                }
                foreach ($request in $Requests) {
                    $jws = $request | ConvertFrom-Json
                    if ($native) {
                        $data = [Text.Encoding]::ASCII.GetBytes("$($jws.protected).$($jws.payload)")
                        $signature = ConvertFrom-Base64Url $jws.signature -AsByteArray
                        $native.VerifyData($data, [byte[]]$signature, [byte[]]@()) | Should -BeTrue
                    }
                    ($jws.protected | ConvertFrom-Base64Url | ConvertFrom-Json).nonce
                }
                if ($native) { $native.Dispose() }
            } $attempts $retryKey
            $nonces | Should -BeExactly @('first-nonce', 'retry-nonce')
        }
    }
}
