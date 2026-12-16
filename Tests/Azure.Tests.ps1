Describe "Connect-AZTenant" {

    BeforeAll {

        . (Join-Path $PSScriptRoot "..\Posh-ACME\Plugins\Azure.ps1")
        . (Join-Path $PSScriptRoot "..\Posh-ACME\Private\MockWrappers.ps1")
        . (Join-Path $PSScriptRoot "..\Posh-ACME\Private\ConvertTo-Base64Url.ps1")
        . (Join-Path $PSScriptRoot "..\Posh-ACME\Private\ConvertFrom-Base64Url.ps1")
        . (Join-Path $PSScriptRoot "..\Posh-ACME\Private\New-Jws.ps1")
        . (Join-Path $PSScriptRoot "..\Posh-ACME\Private\Import-PluginVar.ps1")
        . (Join-Path $PSScriptRoot "..\Posh-ACME\Private\Export-PluginVar.ps1")
        $script:UseBasic = @{UseBasicParsing = $true}

        $fakeTokenText = [ordered]@{
            aud = 'https://management.core.windows.net/'
            exp = [DateTimeOffset]::Parse('2018-07-04T10:00:00Z').ToUnixTimeSeconds() # 1530698400
            tid = '00000000-0000-0000-0000-000000000000'
        } | ConvertTo-Json | ConvertTo-Base64Url

        $fakeAccessToken = "blah.$fakeTokenText.blah"
        $fakeTokenResponse = [pscustomobject]@{
            expires_on   = [DateTimeOffset]::Parse('2018-07-04T10:00:00Z').ToUnixTimeSeconds() # 1530698400
            access_token = $fakeAccessToken
            tenant = '00000000-0000-0000-0000-000000000000'
        }

        Mock Invoke-RestMethod { return $fakeTokenResponse }
        Mock Import-PluginVar { $null }
        Mock Export-PluginVar {}
        Mock ConvertFrom-AccessToken {
            [pscustomobject]@{
                expires_on = $fakeTokenResponse.expires_on
                access_token = $AZAccessToken
                tenant = $fakeTokenResponse.tenant
            }
        }
        Mock Get-DateTimeOffsetNow { return [DateTimeOffset]::Parse('2018-07-04T09:00:00Z') }

    }

    Context "Token param set" {

        BeforeAll {
            $mockedBearer = "Bearer $fakeAccessToken"
        }

        It "Uses the token as-is" -TestCases @(
            @{ curToken = $null }
            @{ curToken = [pscustomobject]@{
                Expires    = [DateTimeOffset]::Parse('2018-07-04T06:00:00Z') # expired before mocked "Now"
                AuthHeader = @{ Authorization = 'Bearer fakeexpiredtoken' }
                Tenant     = '11111111-1111-1111-1111-111111111111'
            }}
        ) {
            # setup an expired cached token
            $script:AZToken = $curToken

            Connect-AZTenant -AZAccessToken $fakeAccessToken

            Should -Invoke Invoke-RestMethod -Times 0 -Exactly -Scope It
            Should -Invoke ConvertFrom-AccessToken -Times 1 -Exactly -Scope It

            $script:AZToken.Tenant | Should -Be '00000000-0000-0000-0000-000000000000'
            $script:AZToken.Expires | Should -Be ([DateTimeOffset]::Parse('2018-07-04T09:55:00Z')) # 5 min prior to actual
            $script:AZToken.AuthHeader.Authorization | Should -BeExactly $mockedBearer
            Should -Invoke ConvertFrom-AccessToken -Times 1 -Exactly -Scope It -ParameterFilter {
                $AZAccessToken -eq $fakeAccessToken
            }
        }

        It "Uses a secure token as-is" {
            $script:AZToken = $null
            $secureToken = ConvertTo-SecureString $fakeAccessToken -AsPlainText -Force

            Connect-AZTenant -AZAccessTokenSecure $secureToken

            $script:AZToken.AuthHeader.Authorization | Should -BeExactly "Bearer $fakeAccessToken"
            Should -Invoke ConvertFrom-AccessToken -Times 1 -Exactly -Scope It -ParameterFilter {
                $AZAccessToken -eq $fakeAccessToken
            }
        }
    }

    Context "IMDS param set" {

        BeforeAll {
            $mockedBearer = "Bearer $fakeAccessToken"
        }

        It "Gets new token if no current or expired" -TestCases @(
            @{ curToken = $null }
            @{ curToken = [pscustomobject]@{
                Expires = [DateTimeOffset]::Parse('2018-07-04T06:00:00Z')
                AuthHeader = @{ Authorization = 'Bearer fakeexpiredtoken' }
                Tenant     = '00000000-0000-0000-0000-000000000000'
            }}
        ) {
            $script:AZToken = $curToken

            Connect-AZTenant -AZUseIMDS

            Should -Invoke Invoke-RestMethod -Times 1 -Exactly -Scope It -ParameterFilter {
                $Uri -eq 'http://169.254.169.254/metadata/identity/oauth2/token'
            }
            Should -Invoke ConvertFrom-AccessToken -Times 1 -Exactly -Scope It

            $script:AZToken.Tenant | Should -Be '00000000-0000-0000-0000-000000000000'
            $script:AZToken.Expires | Should -Be ([DateTimeOffset]::Parse('2018-07-04T09:55:00Z')) # 5 min prior to actual
            $script:AZToken.AuthHeader.Authorization | Should -BeExactly $mockedBearer
        }

        It "Uses existing token if still valid" {
            $script:AZToken = [pscustomobject]@{
                Expires = [DateTimeOffset]::Parse('2018-07-04T10:00:00Z')
                AuthHeader = @{ Authorization = 'Bearer fakeexpiredtoken' }
                Tenant     = '00000000-0000-0000-0000-000000000000'
            }

            Connect-AZTenant -AZUseIMDS

            Should -Invoke Invoke-RestMethod -Times 0 -Exactly -Scope It
            Should -Invoke ConvertFrom-AccessToken -Times 0 -Exactly -Scope It

            $script:AZToken.Tenant | Should -Be '00000000-0000-0000-0000-000000000000'
            $script:AZToken.Expires | Should -Be ([DateTimeOffset]::Parse('2018-07-04T10:00:00Z'))
            $script:AZToken.AuthHeader.Authorization | Should -BeExactly 'Bearer fakeexpiredtoken'
        }

        It "Uses the configured managed identity endpoint and header" {
            $oldEndpoint = $env:IDENTITY_ENDPOINT
            $oldHeader = $env:IDENTITY_HEADER
            try {
                $env:IDENTITY_ENDPOINT = 'https://identity.example.invalid/token'
                $env:IDENTITY_HEADER = 'identity-header'
                $script:AZToken = $null

                Connect-AZTenant -AZUseIMDS -AZArcAgentAPIVersion '2020-06-01'

                Should -Invoke Invoke-RestMethod -Times 1 -Exactly -Scope It -ParameterFilter {
                    $Uri -eq 'https://identity.example.invalid/token' -and
                    $Headers.Metadata -eq 'true' -and
                    $Headers.'X-IDENTITY-HEADER' -eq 'identity-header' -and
                    $Body['api-version'] -eq '2020-06-01'
                }
            } finally {
                $env:IDENTITY_ENDPOINT = $oldEndpoint
                $env:IDENTITY_HEADER = $oldHeader
            }
        }

    }

    Context "Credential param set" {

        BeforeAll {
            $mockedBearer = "Bearer $fakeAccessToken"
            $fakeTenant = '00000000-0000-0000-0000-000000000000'
            $fakePass = "fake+p&ss" | ConvertTo-SecureString -AsPlainText -Force
            $fakeCred = New-Object System.Management.Automation.PSCredential('fake user', $fakePass)
        }

        It "Gets new token if no current, expired current, or new tenant" -TestCases @(
            @{ curToken = $null }
            @{ curToken = [pscustomobject]@{
                Expires = [DateTimeOffset]::Parse('2018-07-04T06:00:00Z')
                AuthHeader = @{ Authorization = 'Bearer fakeexpiredtoken' }
                Tenant     = '00000000-0000-0000-0000-000000000000'
            }}
            @{ curToken = [pscustomobject]@{
                Expires = [DateTimeOffset]::Parse('2018-07-04T10:00:00Z')
                AuthHeader = @{ Authorization = 'Bearer fakeexpiredtoken' }
                Tenant     = '11111111-1111-1111-1111-111111111111'
            }}
        ) {
            $script:AZToken = $curToken

            Connect-AZTenant -AZTenantId $fakeTenant -AZAppCred $fakeCred

            Should -Invoke Invoke-RestMethod -Times 1 -Exactly -Scope It -ParameterFilter {
                $Body.client_id -eq 'fake user' -and $Body.client_secret -eq 'fake+p&ss'
            }
            Should -Invoke ConvertFrom-AccessToken -Times 1 -Exactly -Scope It

            $script:AZToken.Tenant | Should -Be '00000000-0000-0000-0000-000000000000'
            $script:AZToken.Expires | Should -Be ([DateTimeOffset]::Parse('2018-07-04T09:55:00Z')) # 5 min prior to actual
            $script:AZToken.AuthHeader.Authorization | Should -BeExactly $mockedBearer
        }

        It "Uses existing token if still valid" {
            $script:AZToken = [pscustomobject]@{
                Expires = [DateTimeOffset]::Parse('2018-07-04T10:00:00Z')
                AuthHeader = @{ Authorization = 'Bearer fakeexpiredtoken' }
                Tenant     = '00000000-0000-0000-0000-000000000000'
            }

            Connect-AZTenant -AZTenantId $fakeTenant -AZAppCred $fakeCred

            Should -Invoke Invoke-RestMethod -Times 0 -Exactly -Scope It
            Should -Invoke ConvertFrom-AccessToken -Times 0 -Exactly -Scope It

            $script:AZToken.Tenant | Should -Be '00000000-0000-0000-0000-000000000000'
            $script:AZToken.Expires | Should -Be ([DateTimeOffset]::Parse('2018-07-04T10:00:00Z'))
            $script:AZToken.AuthHeader.Authorization | Should -BeExactly 'Bearer fakeexpiredtoken'
        }

        It "Requests a token using a PFX certificate" {
            $rsa = [Security.Cryptography.RSACryptoServiceProvider]::new(2048)
            $request = [Security.Cryptography.X509Certificates.CertificateRequest]::new(
                'CN=Posh-ACME Azure test',
                $rsa,
                [Security.Cryptography.HashAlgorithmName]::SHA256,
                [Security.Cryptography.RSASignaturePadding]::Pkcs1
            )
            $certificate = $request.CreateSelfSigned(
                [DateTimeOffset]::Now.AddDays(-1),
                [DateTimeOffset]::Now.AddDays(1)
            )
            $pfxPassword = 'test-password'
            $pfxPath = Join-Path $TestDrive 'azure-test.pfx'
            [IO.File]::WriteAllBytes($pfxPath, $certificate.Export(
                [Security.Cryptography.X509Certificates.X509ContentType]::Pfx,
                $pfxPassword
            ))
            $securePfxPassword = ConvertTo-SecureString $pfxPassword -AsPlainText -Force
            $script:AZToken = $null
            Mock Invoke-RestMethod {
                $script:capturedAuthRequest = @{ Uri = $Uri; Body = $Body }
                $fakeTokenResponse
            }

            Connect-AZTenant -AZTenantId $fakeTenant -AZAppUsername 'test-client' `
                -AZCertPfx $pfxPath -AZPfxPassSecure $securePfxPassword

            $script:capturedAuthRequest.Uri |
                Should -Be 'https://login.microsoftonline.com/00000000-0000-0000-0000-000000000000/oauth2/token'
            $script:capturedAuthRequest.Body.client_id | Should -Be 'test-client'
            $script:capturedAuthRequest.Body.grant_type | Should -Be 'client_credentials'
            $script:capturedAuthRequest.Body.client_assertion_type |
                Should -Be 'urn:ietf:params:oauth:client-assertion-type:jwt-bearer'
            $assertion = $script:capturedAuthRequest.Body.client_assertion.Split('.')
            $assertion.Count | Should -Be 3
            $message = [Text.Encoding]::ASCII.GetBytes("$($assertion[0]).$($assertion[1])")
            $signature = [byte[]]($assertion[2] | ConvertFrom-Base64Url -AsByteArray)
            $publicKey = [Security.Cryptography.X509Certificates.RSACertificateExtensions]::GetRSAPublicKey($certificate)
            $publicKey.VerifyData(
                $message, $signature, [Security.Cryptography.HashAlgorithmName]::SHA256,
                [Security.Cryptography.RSASignaturePadding]::Pkcs1
            ) | Should -BeTrue
            $script:AZToken.AuthHeader.Authorization | Should -BeExactly "Bearer $fakeAccessToken"
            $publicKey.Dispose()
            $certificate.Dispose()
            $rsa.Dispose()
        }

    }

}

Describe "Azure DNS record operations" {

    BeforeAll {
        . (Join-Path $PSScriptRoot '..\Posh-ACME\Plugins\Azure.ps1')
        . (Join-Path $PSScriptRoot '..\Posh-ACME\Private\MockWrappers.ps1')
        $script:UseBasic = @{UseBasicParsing = $true}
        Mock Connect-AZTenant {}
    }

    BeforeEach {
        $script:AZRecordZones = @{}
        $script:AZToken = [pscustomobject]@{ AuthHeader = @{ Authorization = 'Bearer test' } }
        $script:capturedRequest = $null
        Set-AZEnvironment -AZEnvironment AzureCloud
        Mock Invoke-RestMethod {
            $script:capturedRequest = @{
                Uri = $Uri
                Method = $Method
                Body = $Body
                Headers = $Headers
            }
            [pscustomobject]@{}
        }
        Mock Get-AZZoneId { '/subscriptions/sub-id/resourceGroups/rg/providers/Microsoft.Network/dnszones/example.com' }
    }

    It "Adds a normalized TXT value to a new public record" {
        Mock Get-AZTxtRecord {
            [pscustomobject]@{
                id = '/subscriptions/sub-id/resourceGroups/rg/providers/Microsoft.Network/dnszones/example.com/TXT/_acme-challenge'
                name = '_acme-challenge'
                properties = [pscustomobject]@{ TXTRecords = @() }
            }
        }

        Add-DnsTxt '_acme-challenge.example.com' '"challenge"' 'sub-id' -AZAccessToken 'ignored'

        $script:capturedRequest.Method | Should -Be 'PUT'
        $body = $script:capturedRequest.Body | ConvertFrom-Json
        $body.properties.TXTRecords[0].value | Should -Be 'challenge'
        $body.properties.TTL | Should -Be 10
    }

    It "Does not submit an already-present TXT value" {
        Mock Get-AZTxtRecord {
            [pscustomobject]@{
                id = '/subscriptions/sub-id/resourceGroups/rg/providers/Microsoft.Network/dnszones/example.com/TXT/_acme-challenge'
                name = '_acme-challenge'
                etag = 'etag'
                properties = [pscustomobject]@{
                    TXTRecords = @([pscustomobject]@{ value = @('challenge') })
                }
            }
        }

        Add-DnsTxt '_acme-challenge.example.com' 'challenge' 'sub-id' -AZAccessToken 'ignored'

        Should -Invoke Invoke-RestMethod -Times 0 -Exactly -Scope It
    }

    It "Preserves existing TXT values when adding another" {
        Mock Get-AZTxtRecord {
            [pscustomobject]@{
                id = '/subscriptions/sub-id/resourceGroups/rg/providers/Microsoft.Network/dnszones/example.com/TXT/_acme-challenge'
                name = '_acme-challenge'
                etag = 'etag'
                properties = [pscustomobject]@{
                    TXTRecords = @([pscustomobject]@{ value = @('keep-me') })
                }
            }
        }

        Add-DnsTxt '_acme-challenge.example.com' 'new-value' 'sub-id' -AZAccessToken 'ignored'

        $body = $script:capturedRequest.Body | ConvertFrom-Json
        $body.properties.TXTRecords.value | Should -Contain 'keep-me'
        $body.properties.TXTRecords.value | Should -Contain 'new-value'
    }

    It "Uses the private DNS API version and field casing" {
        Mock Get-AZTxtRecord {
            [pscustomobject]@{
                id = '/subscriptions/sub-id/resourceGroups/rg/providers/Microsoft.Network/privateDnsZones/example.com/TXT/_acme-challenge'
                name = '_acme-challenge'
                properties = [pscustomobject]@{ TXTRecords = @() }
            }
        }
        Set-AZEnvironment -AZEnvironment AzureCloud -AZPrivateDns

        Add-DnsTxt '_acme-challenge.example.com' 'challenge' 'sub-id' -AZAccessToken 'ignored' -AZPrivateDns

        $script:capturedRequest.Uri | Should -Match 'privateDnsZones'
        $script:capturedRequest.Uri | Should -Match 'api-version=2018-09-01'
        $body = $script:capturedRequest.Body | ConvertFrom-Json
        $body.properties.PSObject.Properties.Name | Should -Contain 'ttl'
        $body.properties.PSObject.Properties.Name | Should -Contain 'txtRecords'
    }

    It "Preserves other TXT values when removing one" {
        Mock Get-AZTxtRecord {
            [pscustomobject]@{
                id = '/subscriptions/sub-id/resourceGroups/rg/providers/Microsoft.Network/dnszones/example.com/TXT/_acme-challenge'
                name = '_acme-challenge'
                etag = 'etag'
                properties = [pscustomobject]@{
                    TXTRecords = @(
                        [pscustomobject]@{ value = @('remove-me') }
                        [pscustomobject]@{ value = @('keep-me') }
                    )
                }
            }
        }

        Remove-DnsTxt '_acme-challenge.example.com' 'remove-me' 'sub-id' -AZAccessToken 'ignored'

        $script:capturedRequest.Method | Should -Be 'PUT'
        $body = $script:capturedRequest.Body | ConvertFrom-Json
        $body.properties.TXTRecords.value | Should -Contain 'keep-me'
        $body.properties.TXTRecords.value | Should -Not -Contain 'remove-me'
    }

    It "Deletes a record when removing its last TXT value" {
        Mock Get-AZTxtRecord {
            [pscustomobject]@{
                id = '/subscriptions/sub-id/resourceGroups/rg/providers/Microsoft.Network/dnszones/example.com/TXT/_acme-challenge'
                name = '_acme-challenge'
                etag = 'etag'
                properties = [pscustomobject]@{
                    TXTRecords = @([pscustomobject]@{ value = @('remove-me') })
                }
            }
        }

        Remove-DnsTxt '_acme-challenge.example.com' 'remove-me' 'sub-id' -AZAccessToken 'ignored'

        $script:capturedRequest.Method | Should -Be 'DELETE'
    }

    It "Does not modify a record when the requested value is absent" {
        Mock Get-AZTxtRecord {
            [pscustomobject]@{
                id = '/subscriptions/sub-id/resourceGroups/rg/providers/Microsoft.Network/dnszones/example.com/TXT/_acme-challenge'
                name = '_acme-challenge'
                etag = 'etag'
                properties = [pscustomobject]@{
                    TXTRecords = @([pscustomobject]@{ value = @('keep-me') })
                }
            }
        }

        Remove-DnsTxt '_acme-challenge.example.com' 'not-present' 'sub-id' -AZAccessToken 'ignored'

        Should -Invoke Invoke-RestMethod -Times 0 -Exactly -Scope It
    }

    It "Throws when no zone matches the record name" {
        Mock Get-AZZoneId { $null }

        { Add-DnsTxt '_acme-challenge.example.com' 'challenge' 'sub-id' -AZAccessToken 'ignored' } |
            Should -Throw '*Unable to find Azure hosted zone*'
        Should -Invoke Invoke-RestMethod -Times 0 -Exactly -Scope It
    }
}

Describe "Azure zone discovery and environments" {

    BeforeAll {
        . (Join-Path $PSScriptRoot '..\Posh-ACME\Plugins\Azure.ps1')
        . (Join-Path $PSScriptRoot '..\Posh-ACME\Private\MockWrappers.ps1')
        $script:UseBasic = @{UseBasicParsing = $true}
    }

    BeforeEach {
        $script:AZRecordZones = @{}
        $script:AZToken = [pscustomobject]@{ AuthHeader = @{ Authorization = 'Bearer test' } }
        Set-AZEnvironment -AZEnvironment AzureCloud
    }

    It "Selects the deepest public zone across paginated results" {
        $script:zonePage = 0
        Mock Invoke-RestMethod {
            $script:zonePage++
            if ($script:zonePage -eq 1) {
                [pscustomobject]@{
                    value = @(
                        [pscustomobject]@{
                            name = 'example.com'
                            id = '/zones/example.com'
                            properties = [pscustomobject]@{ zoneType = 'Public' }
                        }
                        [pscustomobject]@{
                            name = 'sub.example.com'
                            id = '/zones/private-sub.example.com'
                            properties = [pscustomobject]@{ zoneType = 'Private' }
                        }
                    )
                    nextLink = 'https://management.azure.com/next'
                }
            } else {
                [pscustomobject]@{
                    value = @([pscustomobject]@{
                        name = 'sub.example.com'
                        id = '/zones/sub.example.com'
                        properties = [pscustomobject]@{ zoneType = 'Public' }
                    })
                    nextLink = $null
                }
            }
        }

        $zoneId = Get-AZZoneId '_acme-challenge.sub.example.com' 'sub-id'

        $zoneId | Should -Be '/zones/sub.example.com'
        Should -Invoke Invoke-RestMethod -Times 2 -Exactly -Scope It
    }

    It "Uses the tagged duplicate zone and rejects ambiguous duplicates" {
        Mock Invoke-RestMethod {
            [pscustomobject]@{
                value = @(
                    [pscustomobject]@{
                        name = 'example.com'
                        id = '/zones/old'
                        properties = [pscustomobject]@{ zoneType = 'Public' }
                        tags = @{}
                    }
                    [pscustomobject]@{
                        name = 'example.com'
                        id = '/zones/live'
                        properties = [pscustomobject]@{ zoneType = 'Public' }
                        tags = @{ poshacme = 'true' }
                    }
                )
                nextLink = $null
            }
        }

        Get-AZZoneId '_acme-challenge.example.com' 'sub-id' | Should -Be '/zones/live'

        $script:AZRecordZones = @{}
        Mock Invoke-RestMethod {
            [pscustomobject]@{
                value = @(
                    [pscustomobject]@{
                        name = 'example.com'
                        id = '/zones/one'
                        properties = [pscustomobject]@{ zoneType = 'Public' }
                        tags = @{ poshacme = 'true' }
                    }
                    [pscustomobject]@{
                        name = 'example.com'
                        id = '/zones/two'
                        properties = [pscustomobject]@{ zoneType = 'Public' }
                        tags = @{ poshacme = 'true' }
                    }
                )
                nextLink = $null
            }
        }

        { Get-AZZoneId '_acme-challenge.example.com' 'sub-id' } |
            Should -Throw '*tagged with ''poshacme''*'

        $script:AZRecordZones = @{}
        Mock Invoke-RestMethod {
            [pscustomobject]@{
                value = @(
                    [pscustomobject]@{
                        name = 'example.com'
                        id = '/zones/one'
                        properties = [pscustomobject]@{ zoneType = 'Public' }
                        tags = @{}
                    }
                    [pscustomobject]@{
                        name = 'example.com'
                        id = '/zones/two'
                        properties = [pscustomobject]@{ zoneType = 'Public' }
                        tags = @{}
                    }
                )
                nextLink = $null
            }
        }

        { Get-AZZoneId '_acme-challenge.example.com' 'sub-id' } |
            Should -Throw '*Please use ''poshacme'' tag*'
    }

    It "Does not reuse a cached zone ID across subscriptions" {
        Mock Invoke-RestMethod {
            if ($Uri -match '/subscriptions/sub-one/') {
                [pscustomobject]@{
                    value = @([pscustomobject]@{
                        name = 'example.com'
                        id = '/zones/sub-one'
                        properties = [pscustomobject]@{ zoneType = 'Public' }
                    })
                    nextLink = $null
                }
            } else {
                [pscustomobject]@{
                    value = @([pscustomobject]@{
                        name = 'example.com'
                        id = '/zones/sub-two'
                        properties = [pscustomobject]@{ zoneType = 'Public' }
                    })
                    nextLink = $null
                }
            }
        }

        $first = Get-AZZoneId '_acme-challenge.example.com' 'sub-one'
        $second = Get-AZZoneId '_acme-challenge.example.com' 'sub-two'
        $firstAgain = Get-AZZoneId '_acme-challenge.example.com' 'sub-one'

        $first | Should -Be '/zones/sub-one'
        $second | Should -Be '/zones/sub-two'
        $firstAgain | Should -Be '/zones/sub-one'
        Should -Invoke Invoke-RestMethod -Times 2 -Exactly -Scope It
    }

    It "Configures every supported Azure cloud environment" -TestCases @(
        @{ Name = 'AzureCloud'; ResourceManagerUrl = 'https://management.azure.com'; ActiveDirectoryUrl = 'https://login.microsoftonline.com' }
        @{ Name = 'AzureUSGovernment'; ResourceManagerUrl = 'https://management.usgovcloudapi.net'; ActiveDirectoryUrl = 'https://login.microsoftonline.us' }
        @{ Name = 'AzureGermanCloud'; ResourceManagerUrl = 'https://management.microsoftazure.de'; ActiveDirectoryUrl = 'https://login.microsoftonline.de' }
        @{ Name = 'AzureChinaCloud'; ResourceManagerUrl = 'https://management.chinacloudapi.cn'; ActiveDirectoryUrl = 'https://login.chinacloudapi.cn' }
    ) {
        Set-AZEnvironment -AZEnvironment $Name

        $script:AZEnvironment.ResourceManagerUrl | Should -Be $ResourceManagerUrl
        $script:AZEnvironment.ActiveDirectoryUrl | Should -Be $ActiveDirectoryUrl
        $script:AZEnvironment.ApiEndpoint | Should -Be 'dnszones'
        $script:AZEnvironment.ApiVersion | Should -Be '2018-05-01'
    }

    It "Configures private DNS API settings" {
        Set-AZEnvironment -AZEnvironment AzureCloud -AZPrivateDns

        $script:AZEnvironment.ApiEndpoint | Should -Be 'privateDnsZones'
        $script:AZEnvironment.ApiVersion | Should -Be '2018-09-01'
    }
}
