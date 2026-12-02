Describe "Set-PAOrder" {

    BeforeAll {
        # copy a fake config root to the test drive
        Get-ChildItem "$PSScriptRoot\TestFiles\ConfigRoot\" | Copy-Item -Dest 'TestDrive:\' -Recurse
        $env:POSHACME_HOME = 'TestDrive:\'
        Import-Module (Join-Path $PSScriptRoot '..\Posh-ACME\Posh-ACME.psd1') -Force
    }

    Context "Changing Profile" {

        BeforeAll {
            InModuleScope Posh-ACME { Import-PAConfig }
            Mock -ModuleName Posh-ACME Get-PAProfile {
                'profile1','profile2','profile3','profile4' | ForEach-Object { [pscustomobject]@{ Profile = $_ } }
            }
            Mock -ModuleName Posh-ACME Get-PACertificate { [pscustomobject]@{ Subject = 'CN=example.com' } }
            Mock -ModuleName Posh-ACME Export-PACertFiles {}
        }

        It "Doesn't re-export the cert files by itself" {
            Set-PAOrder -Name 'example.com' -Profile 'profile1'
            Should -Invoke Export-PACertFiles -ModuleName Posh-ACME -Times 0 -Exactly
        }

        It "Doesn't prevent re-exporting the cert files for <Setting>" -TestCases @(
            @{ Setting = 'FriendlyName';   Params = @{ FriendlyName = 'new friendly name'; Profile = 'profile2' } }
            @{ Setting = 'PfxPass';        Params = @{ PfxPass = 'newpass';                Profile = 'profile3' } }
            @{ Setting = 'PreferredChain'; Params = @{ PreferredChain = 'Some Root CA';    Profile = 'profile4' } }
        ) {
            Set-PAOrder -Name 'example.com' @Params
            Should -Invoke Export-PACertFiles -ModuleName Posh-ACME -Times 1 -Exactly
        }
    }

    Context "Editing a CSR-based order" {

        BeforeAll {
            InModuleScope Posh-ACME {
                $order = Get-PAOrder -Name 'altname'
                $order | Add-Member 'CSRBase64Url' 'test-csr' -Force
                Update-PAOrder $order -SaveOnly
            }
            Mock -ModuleName Posh-ACME Get-PACertificate { [pscustomobject]@{ Subject = 'CN=example.com' } }
            Mock -ModuleName Posh-ACME Export-PACertFiles {}
        }

        It "Warns and ignores <Setting> without rewriting certificate files" -TestCases @(
            @{ Setting = 'Subject'; Params = @{ Subject = 'CN=changed.example.com' } }
            @{ Setting = 'FriendlyName'; Params = @{ FriendlyName = 'changed name' } }
            @{ Setting = 'PfxPass'; Params = @{ PfxPass = 'changed password' } }
            @{ Setting = 'PfxPassSecure'; Params = @{ PfxPassSecure = (ConvertTo-SecureString 'changed password' -AsPlainText -Force) } }
            @{ Setting = 'UseModernPfxEncryption'; Params = @{ UseModernPfxEncryption = $true } }
            @{ Setting = 'UsePfxDerEncoding'; Params = @{ UsePfxDerEncoding = $true } }
            @{ Setting = 'Install'; Params = @{ Install = $true } }
            @{ Setting = 'OCSPMustStaple'; Params = @{ OCSPMustStaple = $true } }
            @{ Setting = 'AlwaysNewKey'; Params = @{ AlwaysNewKey = $true } }
            @{ Setting = 'AlwaysNewKey'; Params = @{ AlwaysNewKey = $false } }
        ) {
            $before = Get-PAOrder -Name 'altname' | ConvertTo-Json -Depth 10
            Set-PAOrder -Name 'altname' -NoSwitch @Params -WarningVariable warnings -WarningAction SilentlyContinue
            $after = Get-PAOrder -Name 'altname' | ConvertTo-Json -Depth 10

            $after | Should -BeExactly $before
            $warnings.Count | Should -Be 1
            $warnings[0].Message | Should -Match "altname.*$Setting"
            Should -Invoke Export-PACertFiles -ModuleName Posh-ACME -Times 0 -Exactly
        }

        It "Applies common settings while ignoring generated-key settings" {
            Set-PAOrder -Name 'altname' -NoSwitch -Subject 'CN=changed.example.com' -DnsSleep 42 -WarningVariable warnings -WarningAction SilentlyContinue
            $order = Get-PAOrder -Name 'altname'

            $order.DnsSleep | Should -Be 42
            $order.Subject | Should -BeNullOrEmpty
            $warnings[0].Message | Should -Match 'Subject'
        }

        It "Warns about both password parameters without changing the order" {
            $securePass = ConvertTo-SecureString 'secure password' -AsPlainText -Force
            $before = Get-PAOrder -Name 'altname' | ConvertTo-Json -Depth 10
            Set-PAOrder -Name 'altname' -NoSwitch -PfxPass 'plain password' -PfxPassSecure $securePass -WarningVariable warnings -WarningAction SilentlyContinue
            $after = Get-PAOrder -Name 'altname' | ConvertTo-Json -Depth 10

            $after | Should -BeExactly $before
            $csrWarning = $warnings | Where-Object { $_.Message -match 'CSR-based' }
            $csrWarning.Message | Should -Match 'PfxPass'
            $csrWarning.Message | Should -Match 'PfxPassSecure'
            Should -Invoke Export-PACertFiles -ModuleName Posh-ACME -Times 0 -Exactly
        }

        It "Only ignores generated-key settings for CSR orders in a mixed pipeline" {
            @([pscustomobject]@{ Name = 'altname' }, [pscustomobject]@{ Name = 'example.com' }) |
                Set-PAOrder -NoSwitch -AlwaysNewKey -DnsSleep 43 -WarningVariable warnings -WarningAction SilentlyContinue

            $csrOrder = Get-PAOrder -Name 'altname'
            $generatedOrder = Get-PAOrder -Name 'example.com'
            $csrOrder.AlwaysNewKey | Should -BeFalse
            $generatedOrder.AlwaysNewKey | Should -BeTrue
            $csrOrder.DnsSleep | Should -Be 43
            $generatedOrder.DnsSleep | Should -Be 43
            $warnings.Count | Should -Be 1
            $warnings[0].Message | Should -Match 'altname.*AlwaysNewKey'
        }
    }

    Context "Staging a replacement CSR" {

        BeforeAll {
            InModuleScope Posh-ACME { Import-PAConfig }
            $csrFile = Join-Path $PSScriptRoot 'TestFiles\ec-256-wildcardCN-multiSANs.csr'
            $keyMismatchFile = Join-Path $PSScriptRoot 'TestFiles\rsa-4096-soloCN-noSANs-ocsp.csr'
            $invalidFile = Join-Path $PSScriptRoot 'TestFiles\invalid.csr'
            $csrDest = Join-Path $TestDrive 'srvr1\acct1\altname\request.csr'
            $expectedCsr = ((Get-Content $csrFile -Raw) -replace "`r`n", "`n").Trim()
        }

        BeforeEach {
            InModuleScope Posh-ACME {
                $order = Get-PAOrder -Name 'altname'
                $order.MainDomain = '*.example.com'
                $order.SANs = @('example.com', '*.sub1.example.com')
                $order.KeyLength = 'ec-256'
                $order.Plugin = @('Route53', 'Cloudflare', 'Route53')
                $order.DnsAlias = @('first.example.net', 'second.example.net', 'third.example.net')
                $order | Add-Member 'CSRBase64Url' 'original-csr' -Force
                Update-PAOrder $order -SaveOnly
            }
            Set-Content -Path $csrDest -Value 'original CSR file'
        }

        It "Stages a matching CSR with <LineEnding> line endings without changing the order" -TestCases @(
            @{ LineEnding = 'LF'; NewLine = "`n" }
            @{ LineEnding = 'CRLF'; NewLine = "`r`n" }
        ) {
            $inputFile = Join-Path $TestDrive 'replacement.csr'
            [IO.File]::WriteAllText($inputFile, $expectedCsr.Replace("`n", $NewLine))
            $before = Get-PAOrder -Name 'altname' | ConvertTo-Json -Depth 10
            Set-PAOrder -Name 'altname' -NoSwitch -CSRPath $inputFile

            (Get-PAOrder -Name 'altname' | ConvertTo-Json -Depth 10) | Should -BeExactly $before
            (Get-Content $csrDest -Raw).Trim() | Should -BeExactly $expectedCsr
        }

        It "Accepts a raw PEM string with <LineEnding> line endings and an existing destination as input" -TestCases @(
            @{ LineEnding = 'LF'; NewLine = "`n" }
            @{ LineEnding = 'CRLF'; NewLine = "`r`n" }
        ) {
            $csr = $expectedCsr.Replace("`n", $NewLine)
            Set-PAOrder -Name 'altname' -NoSwitch -CSRPath $csr
            Set-PAOrder -Name 'altname' -NoSwitch -CSRPath $csrDest

            (Get-Content $csrDest -Raw).Trim() | Should -BeExactly $expectedCsr
        }

        It "Creates the cached CSR if it does not exist" {
            Remove-Item $csrDest
            Set-PAOrder -Name 'altname' -NoSwitch -CSRPath $csrFile
            (Get-Content $csrDest -Raw).Trim() | Should -BeExactly $expectedCsr
        }

        It "Stages the CSR alongside changes to common settings" {
            Set-PAOrder -Name 'altname' -NoSwitch -CSRPath $csrFile -DnsSleep 17
            (Get-PAOrder -Name 'altname').DnsSleep | Should -Be 17
            (Get-Content $csrDest -Raw).Trim() | Should -BeExactly $expectedCsr
        }

        It "Reports an error if writing the replacement fails" {
            Mock -ModuleName Posh-ACME Export-Pem { throw 'write failed' }
            { Set-PAOrder -Name 'altname' -NoSwitch -CSRPath $csrFile } | Should -Throw '*write failed*'
        }

        It "Rejects the same names in a different order" {
            InModuleScope Posh-ACME {
                $order = Get-PAOrder -Name 'altname'
                $order.SANs = @('*.sub1.example.com', 'example.com')
                Update-PAOrder $order -SaveOnly
            }
            $before = Get-PAOrder -Name 'altname' | ConvertTo-Json -Depth 10
            { Set-PAOrder -Name 'altname' -NoSwitch -CSRPath $csrFile -ErrorAction Stop } |
                Should -Throw '*order*New-PAOrder*'
            (Get-PAOrder -Name 'altname' | ConvertTo-Json -Depth 10) | Should -BeExactly $before
            (Get-Content $csrDest -Raw).Trim() | Should -BeExactly 'original CSR file'
        }

        It "Rejects changed names without applying other settings" {
            $before = Get-PAOrder -Name 'altname' | ConvertTo-Json -Depth 10
            $otherCsr = Join-Path $PSScriptRoot 'TestFiles\ec-256-san-with-ip.csr'
            { Set-PAOrder -Name 'altname' -NoSwitch -CSRPath $otherCsr -DnsSleep 5 -ErrorAction Stop } |
                Should -Throw '*New-PAOrder*'

            (Get-PAOrder -Name 'altname' | ConvertTo-Json -Depth 10) | Should -BeExactly $before
            (Get-Content $csrDest -Raw).Trim() | Should -BeExactly 'original CSR file'
        }

        It "Rejects a changed key type or size and suggests New-PAOrder" -TestCases @(
            @{ ExistingKeyLength = 'ec-256' }
            @{ ExistingKeyLength = '2048' }
        ) {
            InModuleScope Posh-ACME {
                $order = Get-PAOrder -Name 'altname'
                $order.MainDomain = 'example.com'
                $order.SANs = @()
                $order.KeyLength = $ExistingKeyLength
                Update-PAOrder $order -SaveOnly
            } -Parameters @{ ExistingKeyLength = $ExistingKeyLength }
            { Set-PAOrder -Name 'altname' -NoSwitch -CSRPath $keyMismatchFile -ErrorAction Stop } |
                Should -Throw '*key type or size*New-PAOrder*'
            (Get-Content $csrDest -Raw).Trim() | Should -BeExactly 'original CSR file'
        }

        It "Rejects invalid CSRs without replacing the existing file" {
            { Set-PAOrder -Name 'altname' -NoSwitch -CSRPath $invalidFile -ErrorAction Stop } | Should -Throw
            (Get-Content $csrDest -Raw).Trim() | Should -BeExactly 'original CSR file'
        }

        It "Rejects generated-key orders and suggests New-PAOrder" {
            { Set-PAOrder -Name 'example.com' -NoSwitch -CSRPath $csrFile -ErrorAction Stop } |
                Should -Throw '*New-PAOrder*'
        }

        It "Uses the staged CSR and original domain order when renewing" {
            Set-PAOrder -Name 'altname' -NoSwitch -CSRPath $csrFile
            $serverForRenewal = Get-PAServer
            Mock -ModuleName Posh-ACME Update-PAOrder {}
            Mock -ModuleName Posh-ACME Get-PAServer { $serverForRenewal }
            Mock -ModuleName Posh-ACME Get-PAPluginArgs { @{} }
            Mock -ModuleName Posh-ACME Invoke-ACME { throw 'stop-new-order' }

            { Submit-Renewal -Name 'altname' -Force } | Should -Throw '*stop-new-order*'
            Should -Invoke Invoke-ACME -ModuleName Posh-ACME -Times 1 -Exactly -ParameterFilter {
                (($PayloadJson | ConvertFrom-Json).identifiers.value -join ',') -eq '*.example.com,example.com,*.sub1.example.com'
            }
        }

        It "Still waits for the existing renewal window" {
            InModuleScope Posh-ACME {
                $order = Get-PAOrder -Name 'altname'
                $order.RenewAfter = '9999-12-31T23:59:59Z'
                Update-PAOrder $order -SaveOnly
            }
            Set-PAOrder -Name 'altname' -NoSwitch -CSRPath $csrFile
            Mock -ModuleName Posh-ACME New-PACertificate {}
            Submit-Renewal -Name 'altname' -WarningVariable warnings -WarningAction SilentlyContinue
            $warnings.Message | Should -Match 'not recommended for renewal yet'
            Should -Invoke New-PACertificate -ModuleName Posh-ACME -Times 0 -Exactly
            (Get-Content $csrDest -Raw).Trim() | Should -BeExactly $expectedCsr
        }

        It "Keeps the original CSR for finalizing an in-progress order" {
            InModuleScope Posh-ACME {
                $order = Get-PAOrder -Name 'altname'
                $order.status = 'ready'
                Update-PAOrder $order -SaveOnly
            }
            Set-PAOrder -Name 'altname' -NoSwitch -CSRPath $csrFile
            Mock -ModuleName Posh-ACME Invoke-ACME { throw 'stop-finalize' }

            { Get-PAOrder -Name 'altname' | Submit-OrderFinalize } | Should -Throw '*stop-finalize*'
            Should -Invoke Invoke-ACME -ModuleName Posh-ACME -Times 1 -Exactly -ParameterFilter {
                ($PayloadJson | ConvertFrom-Json).csr -eq 'original-csr'
            }
        }
    }
}
