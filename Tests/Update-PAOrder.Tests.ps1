Describe "Update-PAOrder" {

    BeforeAll {
        $env:POSHACME_HOME = 'TestDrive:\'
        Import-Module (Join-Path $PSScriptRoot '..\Posh-ACME\Posh-ACME.psd1') -Force
    }

    Context "ARI request failures" {
        BeforeAll {
            if (-not ('TestAriErrorResponse' -as [type])) {
                Add-Type -TypeDefinition @'
using System;
using System.IO;
using System.Net;
using System.Text;

public sealed class TestAriErrorResponse : WebResponse
{
    private readonly string body;
    public HttpStatusCode StatusCode { get { return HttpStatusCode.NotFound; } }
    public TestAriErrorResponse(string body) { this.body = body; }
    public override Stream GetResponseStream()
    {
        var stream = new MemoryStream(Encoding.UTF8.GetBytes(body));
        stream.Position = stream.Length;
        return stream;
    }
}
'@
            }
            Mock -ModuleName Posh-ACME Get-PAServer {
                [pscustomobject]@{ renewalInfo = 'https://acme.test/renewal-info'; DisableARI = $false }
            }
            Mock -ModuleName Posh-ACME Get-PACertificate { [pscustomobject]@{ ARIId = $MainDomain } }
            Mock -ModuleName Posh-ACME Get-DateTimeOffsetNow {
                [DateTimeOffset]::Parse('2030-01-01T00:00:00Z')
            }
            Mock -ModuleName Posh-ACME Write-Warning {}
            Mock -ModuleName Posh-ACME Invoke-WebRequest {
                $body = '{"type":"urn:ietf:params:acme:error:malformed","detail":"Unknown issuer","status":404}'
                if ($Uri -like '*/desktop.example.com') {
                    $response = [TestAriErrorResponse]::new($body)
                    throw [Net.WebException]::new('HTTP 404', $null, [Net.WebExceptionStatus]::ProtocolError, $response)
                }
                if ($Uri -like '*/core.example.com') {
                    $record = [Management.Automation.ErrorRecord]::new(
                        [Exception]::new('HTTP 404'), 'HttpFailure',
                        [Management.Automation.ErrorCategory]::InvalidOperation, $null)
                    $record.ErrorDetails = [Management.Automation.ErrorDetails]::new($body)
                    throw $record
                }
                if ($Uri -like '*/invalid.example.com') {
                    $record = [Management.Automation.ErrorRecord]::new(
                        [Exception]::new('HTTP failure'), 'HttpFailure',
                        [Management.Automation.ErrorCategory]::InvalidOperation, $null)
                    $record.ErrorDetails = [Management.Automation.ErrorDetails]::new('not JSON')
                    throw $record
                }
                throw [TimeoutException]::new('request timed out')
            }
        }

        It "Reports ACME problem details from <Source> without writing an error" -TestCases @(
            @{ Source = 'desktop.example.com' }
            @{ Source = 'core.example.com' }
        ) {
            InModuleScope Posh-ACME -Parameters @{ Source = $Source } {
                param($Source)
                $order = [pscustomobject]@{
                    PSTypeName = 'PoshACME.PAOrder'
                    MainDomain = $Source
                    RenewAfter = '2098-12-01T00:00:00Z'
                }
                Invoke-ARICheck -Order $order -ErrorAction Stop
                $order.RenewAfter | Should -Be '2098-12-01T00:00:00Z'
                $order.ARIRetryAfter | Should -Be '2030-01-01T06:00:00Z'
            }
            Should -Invoke Write-Warning -ModuleName Posh-ACME -Times 1 -Exactly -ParameterFilter {
                $Message -like '*Unknown issuer*' -and $Message -like '*6 hour(s)*'
            }
        }

        It "Reports the original exception when the response is not a problem document" {
            InModuleScope Posh-ACME {
                $order = [pscustomobject]@{
                    PSTypeName = 'PoshACME.PAOrder'
                    MainDomain = 'invalid.example.com'
                }
                Invoke-ARICheck -Order $order -ErrorAction Stop
                $order.ARIRetryAfter | Should -Be '2030-01-01T06:00:00Z'
            }
            Should -Invoke Write-Warning -ModuleName Posh-ACME -Times 1 -Exactly -ParameterFilter {
                $Message -like '*HTTP failure*'
            }
        }

        It "Reports timeout details and retains the temporary retry interval" {
            InModuleScope Posh-ACME {
                $order = [pscustomobject]@{
                    PSTypeName = 'PoshACME.PAOrder'
                    MainDomain = 'timeout.example.com'
                }
                Invoke-ARICheck -Order $order -ErrorAction Stop
                $order.ARIRetryAfter | Should -Be '2030-01-01T01:00:00Z'
            }
            Should -Invoke Write-Warning -ModuleName Posh-ACME -Times 1 -Exactly -ParameterFilter {
                $Message -like '*request timed out*' -and $Message -like '*1 hour(s)*'
            }
        }
    }

    Context "ARI check with multiple orders in the pipeline" {

        BeforeAll {
            Mock -ModuleName Posh-ACME Get-PAAccount { [pscustomobject]@{ alg = 'ES256'; location = 'https://acme.test/acme/acct/1' } }
            Mock -ModuleName Posh-ACME Get-PAServer { [pscustomobject]@{ renewalInfo = 'https://acme.test/acme/renewal-info'; DisableARI = $false } }
            Mock -ModuleName Posh-ACME Get-PACertificate { [pscustomobject]@{ ARIId = $MainDomain } }
            Mock -ModuleName Posh-ACME Get-DateTimeOffsetNow {
                [DateTimeOffset]::Parse('2030-01-01T00:00:00Z')
            }
            Mock -ModuleName Posh-ACME Invoke-WebRequest {
                if ($Uri -like '*/a.example.com') {
                    [pscustomobject]@{
                        Content = '{"suggestedWindow":{"start":"2098-06-01T00:00:00Z","end":"2098-06-02T00:00:00Z"}}'
                        Headers = @{ 'Retry-After' = '3600' }
                    }
                } elseif ($Uri -like '*/invalid.example.com') {
                    [pscustomobject]@{
                        Content = '{"suggestedWindow":{"start":"2098-06-02T00:00:00Z","end":"2098-06-01T00:00:00Z"}}'
                        Headers = @{ 'Retry-After' = '3600' }
                    }
                } elseif ($Uri -like '*/missing-retry.example.com') {
                    [pscustomobject]@{
                        Content = '{"suggestedWindow":{"start":"2098-06-01T00:00:00Z","end":"2098-06-02T00:00:00Z"}}'
                        Headers = @{}
                    }
                } elseif ($Uri -like '*/date-retry.example.com') {
                    [pscustomobject]@{
                        Content = '{"suggestedWindow":{"start":"2098-06-01T00:00:00Z","end":"2098-06-02T00:00:00Z"}}'
                        Headers = @{ 'Retry-After' = 'Tue, 01 Jan 2030 00:30:00 GMT' }
                    }
                } elseif ($Uri -like '*/short-retry.example.com') {
                    [pscustomobject]@{
                        Content = '{"suggestedWindow":{"start":"2098-06-01T00:00:00Z","end":"2098-06-02T00:00:00Z"}}'
                        Headers = @{ 'Retry-After' = '30' }
                    }
                } elseif ($Uri -like '*/long-retry.example.com') {
                    [pscustomobject]@{
                        Content = '{"suggestedWindow":{"start":"2098-06-01T00:00:00Z","end":"2098-06-02T00:00:00Z"}}'
                        Headers = @{ 'Retry-After' = '90000' }
                    }
                } elseif ($Uri -like '*/timeout.example.com') {
                    throw [System.TimeoutException]::new('request timed out')
                } else {
                    throw 'ARI request failed'
                }
            }
            Mock -ModuleName Posh-ACME Write-Warning {}
        }

        It "Doesn't reuse the previous order's renewal window when the ARI request fails" {
            InModuleScope Posh-ACME {
                $orders = 'a.example.com','b.example.com' | ForEach-Object {
                    [pscustomobject]@{
                        PSTypeName  = 'PoshACME.PAOrder'
                        Name        = $_
                        MainDomain  = $_
                        Folder      = "TestDrive:\$_"
                        expires     = '2020-01-01T00:00:00Z'
                        CertExpires = '2099-01-01T00:00:00Z'
                        RenewAfter  = '2098-12-01T00:00:00Z'
                        PfxPass     = 'poshacme'
                    }
                }

                $orders | Update-PAOrder -ErrorAction SilentlyContinue

                $orders[0].RenewAfter | Should -Be '2098-06-01T00:00:00Z'
                $orders[1].RenewAfter | Should -Be '2098-12-01T00:00:00Z'
                $orders[0].ARIRetryAfter | Should -Be '2030-01-01T01:00:00Z'
                $orders[1].ARIRetryAfter | Should -Be '2030-01-01T06:00:00Z'
            }
        }

        It "Doesn't check ARI again before the stored Retry-After time" {
            InModuleScope Posh-ACME {
                $order = [pscustomobject]@{
                    PSTypeName    = 'PoshACME.PAOrder'
                    Name          = 'a.example.com'
                    MainDomain    = 'a.example.com'
                    Folder        = 'TestDrive:\a.example.com'
                    expires       = '2020-01-01T00:00:00Z'
                    CertExpires   = '2099-01-01T00:00:00Z'
                    RenewAfter    = '2098-12-01T00:00:00Z'
                    ARIRetryAfter = '2030-01-01T00:30:00Z'
                    PfxPass       = 'poshacme'
                }

                $order | Update-PAOrder
                $order.RenewAfter | Should -Be '2098-12-01T00:00:00Z'
                Should -Invoke Invoke-WebRequest -ModuleName Posh-ACME -Times 0
            }
        }

        It "Skips ARI when disabled or no renewalInfo endpoint is advertised" {
            InModuleScope Posh-ACME {
                Mock -ModuleName Posh-ACME Get-PAServer {
                    [pscustomobject]@{
                        renewalInfo = 'https://acme.test/acme/renewal-info'
                        DisableARI  = $true
                    }
                }
                $disabledOrder = [pscustomobject]@{
                    PSTypeName  = 'PoshACME.PAOrder'
                    Name        = 'disabled.example.com'
                    MainDomain  = 'disabled.example.com'
                    Folder      = 'TestDrive:\disabled.example.com'
                    expires     = '2020-01-01T00:00:00Z'
                    CertExpires = '2099-01-01T00:00:00Z'
                    RenewAfter  = '2098-12-01T00:00:00Z'
                    PfxPass     = 'poshacme'
                }
                $disabledOrder | Update-PAOrder

                Mock -ModuleName Posh-ACME Get-PAServer {
                    [pscustomobject]@{ DisableARI = $false }
                }
                $unsupportedOrder = [pscustomobject]@{
                    PSTypeName  = 'PoshACME.PAOrder'
                    Name        = 'unsupported.example.com'
                    MainDomain  = 'unsupported.example.com'
                    Folder      = 'TestDrive:\unsupported.example.com'
                    expires     = '2020-01-01T00:00:00Z'
                    CertExpires = '2099-01-01T00:00:00Z'
                    RenewAfter  = '2098-12-01T00:00:00Z'
                    PfxPass     = 'poshacme'
                }
                $unsupportedOrder | Update-PAOrder

                Should -Invoke Invoke-WebRequest -ModuleName Posh-ACME -Times 0
            }
        }

        It "Rejects invalid suggested windows and schedules a long-term retry" {
            InModuleScope Posh-ACME {
                $order = [pscustomobject]@{
                    PSTypeName  = 'PoshACME.PAOrder'
                    Name        = 'invalid.example.com'
                    MainDomain  = 'invalid.example.com'
                    Folder      = 'TestDrive:\invalid.example.com'
                    expires     = '2020-01-01T00:00:00Z'
                    CertExpires = '2099-01-01T00:00:00Z'
                    RenewAfter  = '2098-12-01T00:00:00Z'
                    PfxPass     = 'poshacme'
                }

                $order | Update-PAOrder
                $order.RenewAfter | Should -Be '2098-12-01T00:00:00Z'
                $order.ARIRetryAfter | Should -Be '2030-01-01T06:00:00Z'
            }
        }

        It "Requires a valid Retry-After header before accepting the renewal window" {
            InModuleScope Posh-ACME {
                $order = [pscustomobject]@{
                    PSTypeName  = 'PoshACME.PAOrder'
                    Name        = 'missing-retry.example.com'
                    MainDomain  = 'missing-retry.example.com'
                    Folder      = 'TestDrive:\missing-retry.example.com'
                    expires     = '2020-01-01T00:00:00Z'
                    CertExpires = '2099-01-01T00:00:00Z'
                    RenewAfter  = '2098-12-01T00:00:00Z'
                    PfxPass     = 'poshacme'
                }

                $order | Update-PAOrder
                $order.RenewAfter | Should -Be '2098-12-01T00:00:00Z'
                $order.ARIRetryAfter | Should -Be '2030-01-01T06:00:00Z'
            }
        }

        It "Uses a one-hour cooldown for temporary request failures" {
            InModuleScope Posh-ACME {
                $order = [pscustomobject]@{
                    PSTypeName  = 'PoshACME.PAOrder'
                    Name        = 'timeout.example.com'
                    MainDomain  = 'timeout.example.com'
                    Folder      = 'TestDrive:\timeout.example.com'
                    expires     = '2020-01-01T00:00:00Z'
                    CertExpires = '2099-01-01T00:00:00Z'
                    RenewAfter  = '2098-12-01T00:00:00Z'
                    PfxPass     = 'poshacme'
                }

                $order | Update-PAOrder -ErrorAction SilentlyContinue
                $order.ARIRetryAfter | Should -Be '2030-01-01T01:00:00Z'
            }
        }

        It "Parses HTTP-date Retry-After values and clamps intervals" {
            InModuleScope Posh-ACME {
                $cases = @(
                    @{ MainDomain = 'date-retry.example.com'; ExpectedRetryAfter = '2030-01-01T00:30:00Z' }
                    @{ MainDomain = 'short-retry.example.com'; ExpectedRetryAfter = '2030-01-01T00:01:00Z' }
                    @{ MainDomain = 'long-retry.example.com'; ExpectedRetryAfter = '2030-01-02T00:00:00Z' }
                )
                foreach ($case in $cases) {
                    $order = [pscustomobject]@{
                        PSTypeName  = 'PoshACME.PAOrder'
                        Name        = $case.MainDomain
                        MainDomain  = $case.MainDomain
                        Folder      = "TestDrive:\$($case.MainDomain)"
                        expires     = '2020-01-01T00:00:00Z'
                        CertExpires = '2099-01-01T00:00:00Z'
                        RenewAfter  = '2098-12-01T00:00:00Z'
                        PfxPass     = 'poshacme'
                    }

                    $order | Update-PAOrder
                    $order.ARIRetryAfter | Should -Be $case.ExpectedRetryAfter
                }
            }
        }
    }
}
