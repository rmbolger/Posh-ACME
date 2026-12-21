Describe "New-PAOrder" {

    BeforeAll {
        Get-ChildItem "$PSScriptRoot\TestFiles\ConfigRoot\" | Copy-Item -Dest 'TestDrive:\' -Recurse
        $env:POSHACME_HOME = 'TestDrive:\'
        Import-Module (Join-Path $PSScriptRoot '..\Posh-ACME\Posh-ACME.psd1') -Force
        InModuleScope Posh-ACME { Import-PAConfig }

        $fakeAcct = Get-Content "$PSScriptRoot\TestFiles\ConfigRoot\srvr1\acct1\acct.json" -Raw | ConvertFrom-Json
        $fakeAcct.PSObject.TypeNames.Insert(0,'PoshACME.PAAccount')
        $fakeAcct | Add-Member -NotePropertyName Folder -NotePropertyValue (Join-Path $TestDrive 'srvr1\acct1')
        Mock -ModuleName Posh-ACME Get-PAAccount { return $fakeAcct }
        Mock -ModuleName Posh-ACME Get-PAOrder {}
        Mock -ModuleName Posh-ACME Invoke-ACME {
            [pscustomobject]@{
                Content = @{
                    status = 'pending'
                    expires = '2050-01-01T00:00:00Z'
                    identifiers = @()
                    authorizations = @('https://acme.test/acme/authz/1')
                } | ConvertTo-Json -Depth 5
                Headers = @{ Location = 'https://acme.test/acme/order/1' }
            }
        }
        Mock -ModuleName Posh-ACME Get-PAAuthorization {
            [pscustomobject]@{
                fqdn = 'example.net'
                location = 'https://acme.test/acme/authz/1'
            }
        }
    }

    It "Uses a 3072-bit key by default" {
        $order = New-PAOrder -Domain 'example.net' -Force

        $order.KeyLength | Should -BeExactly '3072'
    }

    It 'rejects incompatible identifiers extracted from a CSR' {
        Mock -ModuleName Posh-ACME Get-CsrDetails {
            [pscustomobject]@{ Domain = @('example.net','bad/name'); KeyLength = '2048' }
        }

        { New-PAOrder -CSRPath 'unused' -Force } | Should -Throw
        Should -Invoke -ModuleName Posh-ACME Get-PAOrder -Times 0 -Exactly
        Should -Invoke -ModuleName Posh-ACME Invoke-ACME -Times 0 -Exactly
    }

    It 'Accepts ML-DSA certificate keys by length or PEM import' {
        $order = New-PAOrder -Domain 'example.net' -KeyLength 'ml-dsa-44' -Force
        $order.KeyLength | Should -BeExactly 'ml-dsa-44'

        $keyFile = Join-Path $TestDrive 'mldsa-cert-key.pem'
        InModuleScope Posh-ACME -Parameters @{ KeyFile = $keyFile } {
            param($KeyFile)
            $key = New-MLDsaKey -Algorithm 'ML-DSA-44'
            ConvertTo-PemPrivateKey -Jwk $key | Set-Content $KeyFile -NoNewline
        }
        $order = New-PAOrder -Domain 'example.net' -KeyFile $keyFile -Force
        $order.KeyLength | Should -BeExactly 'ml-dsa-44'
        Test-Path (Join-Path $order.Folder 'cert.key') | Should -BeTrue
    }

    It 'Uses an ML-DSA certificate key default' {
        $oldLength = $fakeAcct.CertKeyLength
        try {
            $fakeAcct | Add-Member 'CertKeyLength' 'ml-dsa-44' -Force
            $order = New-PAOrder -Domain 'example.net' -Force
            $order.KeyLength | Should -BeExactly 'ml-dsa-44'
        } finally {
            $fakeAcct | Add-Member 'CertKeyLength' $oldLength -Force
        }
    }

    It "Uses the server's certificate key default when specified" {
        InModuleScope Posh-ACME {
            $script:Dir | Add-Member 'CertKeyLength' '4096' -Force
        }

        $order = New-PAOrder -Domain 'example.net' -Force

        $order.KeyLength | Should -BeExactly '4096'
    }

    It "Prefers an explicit key length over the server default" {
        InModuleScope Posh-ACME {
            $script:Dir | Add-Member 'CertKeyLength' '4096' -Force
        }

        $order = New-PAOrder -Domain 'example.net' -KeyLength '2048' -Force

        $order.KeyLength | Should -BeExactly '2048'
    }

    It "Prefers the account default over the server default" {
        InModuleScope Posh-ACME {
            $script:Dir | Add-Member 'CertKeyLength' '4096' -Force
        }
        $fakeAcct | Add-Member 'CertKeyLength' 'ec-384' -Force

        $order = New-PAOrder -Domain 'example.net' -Force

        $order.KeyLength | Should -BeExactly 'ec-384'
    }

    It "Prefers an explicit key length over the account default" {
        InModuleScope Posh-ACME {
            $script:Dir | Add-Member 'CertKeyLength' '4096' -Force
        }
        $fakeAcct | Add-Member 'CertKeyLength' 'ec-384' -Force

        $order = New-PAOrder -Domain 'example.net' -KeyLength '2048' -Force

        $order.KeyLength | Should -BeExactly '2048'
    }
}

Describe "New-PAOrder overwrite confirmation" {

    BeforeAll {
        # copy a fake config root to the test drive
        Get-ChildItem "$PSScriptRoot\TestFiles\ConfigRoot\" | Copy-Item -Dest 'TestDrive:\' -Recurse
        $env:POSHACME_HOME = 'TestDrive:\'
        $modulePath = Join-Path $PSScriptRoot '..\Posh-ACME\Posh-ACME.psd1'
        Import-Module $modulePath -Force

        # ShouldContinue can't be mocked, so run New-PAOrder in a runspace with no
        # host, where a confirmation prompt throws instead of waiting for input.
        function Invoke-NewPAOrderNoHost([string[]]$Domain) {
            $ps = [powershell]::Create().AddScript({
                param($ModulePath, $ConfigRoot, $Domain)
                $env:POSHACME_HOME = $ConfigRoot
                Import-Module $ModulePath
                # stop before anything is sent to the server
                & (Get-Module Posh-ACME) { function script:Invoke-ACME { throw 'Invoke-ACME called' } }
                try { New-PAOrder $Domain -KeyLength 2048 } catch { $_.Exception.Message }
            }).AddArgument($modulePath).AddArgument($TestDrive).AddArgument($Domain)
            $ps.Invoke()
            $ps.Dispose()
        }

        function Set-OrderState($Status, $RenewAfter) {
            $orderFile = Join-Path $TestDrive 'srvr1\acct1\example.com\order.json'
            $order = Get-Content $orderFile -Raw | ConvertFrom-Json
            $order.status = $Status
            $order.RenewAfter = $RenewAfter
            $order | ConvertTo-Json -Depth 5 | Out-File $orderFile
        }
    }

    It "Asks before overwriting an identical order that is <Desc>" -TestCases @(
        @{ Desc = 'still in progress';   Status = 'ready'; RenewAfter = $null }
        @{ Desc = 'not due for renewal'; Status = 'valid'; RenewAfter = '2099-01-01T00:00:00Z' }
    ) {
        Set-OrderState $Status $RenewAfter
        Invoke-NewPAOrderNoHost 'example.com' | Should -BeLike '*prompts the user*'
    }

    It "Does not ask when a valid order has no renewal date yet" {
        Set-OrderState 'valid' $null
        Invoke-NewPAOrderNoHost 'example.com' | Should -Be 'Invoke-ACME called'
    }

    It "Does not ask when the domains are different" {
        Set-OrderState 'ready' $null
        Invoke-NewPAOrderNoHost 'example.com','www.example.com' | Should -Be 'Invoke-ACME called'
    }
}
