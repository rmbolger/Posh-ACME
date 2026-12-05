Describe "New-PAAccount" {

    BeforeAll {
        Get-ChildItem "$PSScriptRoot\TestFiles\ConfigRoot\" | Copy-Item -Dest 'TestDrive:\' -Recurse
        $env:POSHACME_HOME = 'TestDrive:\'
        Import-Module (Join-Path $PSScriptRoot '..\Posh-ACME\Posh-ACME.psd1') -Force
        InModuleScope Posh-ACME { Import-PAConfig }

        Mock -ModuleName Posh-ACME Get-PAAccount {}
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
}
