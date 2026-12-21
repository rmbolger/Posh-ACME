Describe "New-PACertificate" {

    BeforeAll {
        # copy a fake config root to the test drive
        Get-ChildItem "$PSScriptRoot\TestFiles\ConfigRoot\" | Copy-Item -Dest 'TestDrive:\' -Recurse
        $env:POSHACME_HOME = 'TestDrive:\'
        Import-Module (Join-Path $PSScriptRoot '..\Posh-ACME\Posh-ACME.psd1') -Force
    }

    Context "Debug output" {

        BeforeAll {
            InModuleScope Posh-ACME { Import-PAConfig }
            Mock -ModuleName Posh-ACME Update-PAOrder {}
            # stop as soon as the order would be created or changed
            Mock -ModuleName Posh-ACME New-PAOrder { throw 'stop' }
            Mock -ModuleName Posh-ACME Set-PAOrder { throw 'stop' }
        }

        It "Doesn't write plugin arg values when <Case>" -TestCases @(
            @{ Case = 'creating an order'; Status = 'invalid'; RenewAfter = $null;                  Message = 'New order params' }
            @{ Case = 'reusing an order';  Status = 'valid';   RenewAfter = '2099-01-01T00:00:00Z'; Message = 'Set order params' }
        ) {
            $orderFile = Join-Path $TestDrive 'srvr1\acct1\example.com\order.json'
            $order = Get-Content $orderFile -Raw | ConvertFrom-Json
            $order.status = $Status
            $order.RenewAfter = $RenewAfter
            $order | ConvertTo-Json -Depth 5 | Out-File $orderFile

            # debug preference only reaches module functions when it's set inside the module
            $log = InModuleScope Posh-ACME {
                $DebugPreference = 'Continue'
                & {
                    try { New-PACertificate 'example.com' -Plugin Route53 -PluginArgs @{ R53SecretKeyInsecure = 'Hunter2Sentinel' } }
                    catch { "CAUGHT: $_" }
                } 5>&1 | Out-String
            }
            $log | Should -Match $Message
            $log | Should -Not -Match 'Hunter2Sentinel'
        }
    }

    Context "New account creation" {

        BeforeAll {
            InModuleScope Posh-ACME { Import-PAConfig }
            $fakeServer = [pscustomobject]@{
                location = 'https://acme.test/directory'
                IgnoreContact = $false
            }
            Mock -ModuleName Posh-ACME Get-PAServer { return $fakeServer }
            Mock -ModuleName Posh-ACME Get-PAAccount {}
            Mock -ModuleName Posh-ACME New-PAAccount { throw 'stop-new-account' }
        }

        It "Only passes account parameters to New-PAAccount" {
            $certParams = @{
                Domain           = 'example.net'
                Name             = 'myorder'
                CertKeyLength    = 'ec-256'
                Contact          = 'admin@example.net'
                AccountKeyLength = 'ec-521'
                AcceptTOS        = $true
            }
            { New-PACertificate @certParams } | Should -Throw 'stop-new-account'

            Should -Invoke New-PAAccount -ModuleName Posh-ACME -Times 1 -Exactly -ParameterFilter {
                -not $ID -and
                -not $CertKeyLength -and
                $Contact -eq 'admin@example.net' -and
                $KeyLength -eq 'ec-521' -and
                $AcceptTOS
            }
        }
    }

    Context "Default key lengths" {

        BeforeAll {
            InModuleScope Posh-ACME { Import-PAConfig }
            $fakeAcct = Get-Content "$PSScriptRoot\TestFiles\ConfigRoot\srvr1\acct1\acct.json" -Raw | ConvertFrom-Json
            $fakeAcct.PSObject.TypeNames.Insert(0,'PoshACME.PAAccount')
            $fakeServer = [pscustomobject]@{
                location = 'https://acme.test/directory'
                IgnoreContact = $false
            }

            Mock -ModuleName Posh-ACME Get-PAServer { return $fakeServer }
        }

        It 'Passes an ML-DSA certificate key length to the new order' {
            Mock -ModuleName Posh-ACME Get-PAAccount { return $fakeAcct }
            Mock -ModuleName Posh-ACME Get-PAOrder {}
            Mock -ModuleName Posh-ACME New-PAOrder { throw 'stop-new-order' }

            { New-PACertificate 'example.net' -CertKeyLength 'ml-dsa-44' } |
                Should -Throw '*stop-new-order*'
            Should -Invoke New-PAOrder -ModuleName Posh-ACME -Times 1 -Exactly -ParameterFilter {
                $KeyLength -eq 'ml-dsa-44'
            }
        }

        It "Uses ec-384 for a newly created account by default" {
            Mock -ModuleName Posh-ACME Get-PAAccount {
                if ($List) { return @() }
                return $fakeAcct
            }
            Mock -ModuleName Posh-ACME New-PAAccount { throw 'stop-new-account' }

            $log = InModuleScope Posh-ACME {
                $DebugPreference = 'Continue'
                try { New-PACertificate 'example.net' -Verbose }
                catch { }
            } 4>&1 | Out-String

            $log | Should -Match 'Creating a new ec-384 account'
            Should -Invoke New-PAAccount -ModuleName Posh-ACME -Times 1 -Exactly
        }

        It "Uses a 3072-bit certificate key by default" {
            Mock -ModuleName Posh-ACME Get-PAAccount { return $fakeAcct }
            Mock -ModuleName Posh-ACME Get-PAOrder {}
            Mock -ModuleName Posh-ACME New-PAOrder { throw 'stop-new-order' }

            { New-PACertificate 'example.net' } | Should -Throw '*stop-new-order*'

            Should -Invoke New-PAOrder -ModuleName Posh-ACME -Times 1 -Exactly -ParameterFilter {
                $KeyLength -eq '3072'
            }
        }

        It "Uses the server's certificate key default" {
            $fakeServer | Add-Member 'CertKeyLength' '4096' -Force
            Mock -ModuleName Posh-ACME Get-PAAccount { return $fakeAcct }
            Mock -ModuleName Posh-ACME Get-PAOrder {}
            Mock -ModuleName Posh-ACME New-PAOrder { throw 'stop-new-order' }

            { New-PACertificate 'example.net' } | Should -Throw '*stop-new-order*'

            Should -Invoke New-PAOrder -ModuleName Posh-ACME -Times 1 -Exactly -ParameterFilter {
                $KeyLength -eq '4096'
            }
        }

        It "Prefers an explicit certificate key length over the server default" {
            $fakeServer | Add-Member 'CertKeyLength' '4096' -Force
            Mock -ModuleName Posh-ACME Get-PAAccount { return $fakeAcct }
            Mock -ModuleName Posh-ACME Get-PAOrder {}
            Mock -ModuleName Posh-ACME New-PAOrder { throw 'stop-new-order' }

            { New-PACertificate 'example.net' -CertKeyLength '2048' } | Should -Throw '*stop-new-order*'

            Should -Invoke New-PAOrder -ModuleName Posh-ACME -Times 1 -Exactly -ParameterFilter {
                $KeyLength -eq '2048'
            }
        }

        It "Prefers the account's certificate key default over the server default" {
            $fakeAcct | Add-Member 'CertKeyLength' 'ec-384' -Force
            $fakeServer | Add-Member 'CertKeyLength' '4096' -Force
            Mock -ModuleName Posh-ACME Get-PAAccount { return $fakeAcct }
            Mock -ModuleName Posh-ACME Get-PAOrder {}
            Mock -ModuleName Posh-ACME New-PAOrder { throw 'stop-new-order' }

            { New-PACertificate 'example.net' } | Should -Throw '*stop-new-order*'

            Should -Invoke New-PAOrder -ModuleName Posh-ACME -Times 1 -Exactly -ParameterFilter {
                $KeyLength -eq 'ec-384'
            }
        }

        It "Prefers an explicit certificate key length over the account default" {
            $fakeAcct | Add-Member 'CertKeyLength' 'ec-384' -Force
            $fakeServer | Add-Member 'CertKeyLength' '4096' -Force
            Mock -ModuleName Posh-ACME Get-PAAccount { return $fakeAcct }
            Mock -ModuleName Posh-ACME Get-PAOrder {}
            Mock -ModuleName Posh-ACME New-PAOrder { throw 'stop-new-order' }

            { New-PACertificate 'example.net' -CertKeyLength '2048' } | Should -Throw '*stop-new-order*'

            Should -Invoke New-PAOrder -ModuleName Posh-ACME -Times 1 -Exactly -ParameterFilter {
                $KeyLength -eq '2048'
            }
        }
    }
}
