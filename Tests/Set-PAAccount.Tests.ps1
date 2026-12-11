Describe "Set-PAAccount" {

    BeforeAll {
        # copy a fake config root to the test drive
        Get-ChildItem "$PSScriptRoot\TestFiles\ConfigRoot\" | Copy-Item -Dest 'TestDrive:\' -Recurse
        $env:POSHACME_HOME = 'TestDrive:\'
        Import-Module (Join-Path $PSScriptRoot '..\Posh-ACME\Posh-ACME.psd1') -Force
    }

    Context "Certificate key preference" {

        BeforeAll {
            InModuleScope Posh-ACME { Import-PAConfig }
        }

        It "Persists the preference and allows it to be unset" {
            Set-PAAccount -ID 'acct1' -NoSwitch -CertKeyLength 'ec-384'

            (Get-PAAccount -ID 'acct1').CertKeyLength | Should -BeExactly 'ec-384'
            $acctFile = Join-Path $TestDrive 'srvr1\acct1\acct.json'
            (Get-Content $acctFile -Raw | ConvertFrom-Json).CertKeyLength | Should -BeExactly 'ec-384'

            Set-PAAccount -ID 'acct1' -NoSwitch -CertKeyLength $null

            (Get-PAAccount -ID 'acct1').CertKeyLength | Should -BeNullOrEmpty
            (Get-Content $acctFile -Raw | ConvertFrom-Json).CertKeyLength | Should -BeNullOrEmpty
        }

        It "Rejects invalid preferences and accepts ML-DSA" {
            { Set-PAAccount -ID 'acct1' -NoSwitch -CertKeyLength 'ec-128' } | Should -Throw
            { Set-PAAccount -ID 'acct1' -NoSwitch -CertKeyLength '3000' } | Should -Throw

            Set-PAAccount -ID 'acct1' -NoSwitch -CertKeyLength 'ml-dsa-65'
            (Get-PAAccount -ID 'acct1').CertKeyLength | Should -BeExactly 'ml-dsa-65'
        }

        It "Does not allow the preference with key rollover" {
            $keyFile = Join-Path $PSScriptRoot 'TestFiles\ConfigRoot\srvr1\acct1\example.com\cert.key'

            { Set-PAAccount -ID 'acct1' -KeyRollover -CertKeyLength 'ec-384' } | Should -Throw
            { Set-PAAccount -ID 'acct1' -KeyRollover -KeyFile $keyFile -CertKeyLength 'ec-384' } |
                Should -Throw
        }
    }

    Context "Key rollover" {

        BeforeAll {
            InModuleScope Posh-ACME { Import-PAConfig }
            Mock -ModuleName Posh-ACME Invoke-ACME {}
        }

        It "Uses an ec-384 key by default" {
            Set-PAAccount -ID 'acct1' -KeyRollover

            $account = Get-PAAccount
            $account.KeyLength | Should -BeExactly 'ec-384'
            $account.alg | Should -BeExactly 'ES384'
        }

        It "Uses the server's account key default" {
            InModuleScope Posh-ACME {
                $script:Dir | Add-Member 'AccountKeyLength' 'ec-256' -Force
            }

            Set-PAAccount -ID 'acct1' -KeyRollover

            $account = Get-PAAccount
            $account.KeyLength | Should -BeExactly 'ec-256'
            $account.alg | Should -BeExactly 'ES256'
        }

        It "Prefers an explicit key length over the server default" {
            InModuleScope Posh-ACME {
                $script:Dir | Add-Member 'AccountKeyLength' 'ec-256' -Force
            }

            Set-PAAccount -ID 'acct1' -KeyRollover -KeyLength 'ec-521'

            $account = Get-PAAccount
            $account.KeyLength | Should -BeExactly 'ec-521'
            $account.alg | Should -BeExactly 'ES512'
        }
    }

    Context "Renaming an account" {

        BeforeAll {
            InModuleScope Posh-ACME { Import-PAConfig }
            $srvrDir = Join-Path $TestDrive 'srvr1'
            $curAcctFile = Join-Path $srvrDir 'current-account.txt'
        }

        It "Leaves the current account alone with -NoSwitch" {
            # acct1 is the current account; rename acct2 instead
            Set-PAAccount -ID 'acct2' -NewName 'renamed2' -NoSwitch

            (Get-Content $curAcctFile).Trim() | Should -BeExactly 'acct1'
            Join-Path $srvrDir 'renamed2' | Should -Exist
        }

        It "Follows the rename when it is the current account" {
            Set-PAAccount -ID 'acct1' -NewName 'renamed1' -NoSwitch

            (Get-Content $curAcctFile).Trim() | Should -BeExactly 'renamed1'
        }
    }
}