Describe "New-PAAccount" {

    BeforeAll {
        Get-ChildItem "$PSScriptRoot\TestFiles\ConfigRoot\" | Copy-Item -Dest 'TestDrive:\' -Recurse
        $env:POSHACME_HOME = 'TestDrive:\'
        Import-Module (Join-Path $PSScriptRoot '..\Posh-ACME\Posh-ACME.psd1') -Force
        InModuleScope Posh-ACME { Import-PAConfig }

        Mock -ModuleName Posh-ACME Get-PAAccount -ParameterFilter { $List } {}
        Mock -ModuleName Posh-ACME Invoke-ACME {
            [pscustomobject]@{
                Content = '{"status":"valid"}'
                Headers = @{ Location = 'https://acme.test/acme/acct/33333' }
            }
        }
    }

    It "Generates an ec-384 account key by default" {
        $account = New-PAAccount -Force

        $account.KeyLength | Should -BeExactly 'ec-384'
        $account.alg | Should -BeExactly 'ES384'
        $account.key.crv | Should -BeExactly 'P-384'
        $account.CertKeyLength | Should -BeNullOrEmpty
    }

    It "Uses the server's account key default when specified" {
        InModuleScope Posh-ACME {
            $script:Dir | Add-Member 'AccountKeyLength' 'ec-521' -Force
        }

        $account = New-PAAccount -Force

        $account.KeyLength | Should -BeExactly 'ec-521'
        $account.alg | Should -BeExactly 'ES512'
        $account.key.crv | Should -BeExactly 'P-521'
    }

    It "Prefers an explicit key length over the server default" {
        InModuleScope Posh-ACME {
            $script:Dir | Add-Member 'AccountKeyLength' 'ec-521' -Force
        }

        $account = New-PAAccount -Force -KeyLength 'ec-256'

        $account.KeyLength | Should -BeExactly 'ec-256'
        $account.alg | Should -BeExactly 'ES256'
    }

    It "Clears the cached order when creating a new account" {
        'acct1' | Out-File 'TestDrive:\srvr1\current-account.txt' -Force
        'example.com' | Out-File 'TestDrive:\srvr1\acct1\current-order.txt' -Force

        InModuleScope Posh-ACME { Import-PAConfig -Level Account }
        (Get-PAOrder).Name | Should -BeExactly 'example.com'

        $account = New-PAAccount -Force

        $account.id | Should -BeExactly '33333'
        Get-PAOrder | Should -BeNullOrEmpty
    }

    It "Persists the certificate key preference and accepts null" {
        $account = New-PAAccount -Force -CertKeyLength 'ec-384'
        $acctFile = Join-Path $TestDrive 'srvr1\33333\acct.json'

        $account.CertKeyLength | Should -BeExactly 'ec-384'
        (Get-PAAccount -ID '33333').CertKeyLength | Should -BeExactly 'ec-384'
        (Get-Content $acctFile -Raw | ConvertFrom-Json).CertKeyLength | Should -BeExactly 'ec-384'

        $account = New-PAAccount -Force -CertKeyLength $null

        $account.CertKeyLength | Should -BeNullOrEmpty
        (Get-PAAccount -ID '33333').CertKeyLength | Should -BeNullOrEmpty
        (Get-Content $acctFile -Raw | ConvertFrom-Json).CertKeyLength | Should -BeNullOrEmpty

        $account = New-PAAccount -Force -CertKeyLength ''

        $account.CertKeyLength | Should -BeNullOrEmpty
        (Get-PAAccount -ID '33333').CertKeyLength | Should -BeNullOrEmpty
    }

    It "Rejects invalid and accepts ML-DSA certificate key preferences" {
        { New-PAAccount -Force -CertKeyLength 'ec-128' } | Should -Throw
        { New-PAAccount -Force -CertKeyLength '3000' } | Should -Throw

        $account = New-PAAccount -Force -CertKeyLength 'ml-dsa-44'
        $account.CertKeyLength | Should -BeExactly 'ml-dsa-44'
        (Get-PAAccount -ID '33333').CertKeyLength | Should -BeExactly 'ml-dsa-44'
    }
}
