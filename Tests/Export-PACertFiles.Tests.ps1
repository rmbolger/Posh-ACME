Describe "Export-PACertFiles" {

    BeforeAll {
        # copy a fake config root to the test drive
        Get-ChildItem "$PSScriptRoot\TestFiles\ConfigRoot\" | Copy-Item -Dest 'TestDrive:\' -Recurse
        $env:POSHACME_HOME = 'TestDrive:\'
        Import-Module (Join-Path $PSScriptRoot '..\Posh-ACME\Posh-ACME.psd1') -Force
    }

    Context "No account" {
        It "Throws" {
            Mock -ModuleName Posh-ACME Get-PAAccount {}
            InModuleScope Posh-ACME {
                { Export-PACertFiles } | Should -Throw "*No ACME account*"
            }
        }
    }

    Context "No current order" {
        # pretend there's no current order
        BeforeAll {
            Mock Write-Warning {}
            InModuleScope Posh-ACME {
                Import-PAConfig
                $script:Order = $null
            }
        }

        It "No params - Throws" {
            InModuleScope Posh-ACME {
                { Export-PACertFiles } | Should -Throw "*No ACME order*"
            }
        }
    }

    Context "Standalone certificate response" {
        BeforeAll {
            $fixtureRoot = Join-Path $PSScriptRoot 'TestFiles\ConfigRoot\srvr1\acct1\example.com'
            $orderFolder = Join-Path $TestDrive 'standalone'
            New-Item -ItemType Directory -Path $orderFolder -Force | Out-Null
            Copy-Item (Join-Path $fixtureRoot 'cert.key') (Join-Path $orderFolder 'cert.key')
            InModuleScope Posh-ACME {
                $script:Dir = @{ nonce = 'test-nonce' }
            }
            Mock -ModuleName Posh-ACME Get-PAAccount {
                [pscustomobject]@{
                    PSTypeName = 'PoshACME.PAAccount'
                    alg = 'ES256'
                    location = 'https://acme.test/account'
                }
            }
            Mock -ModuleName Posh-ACME Invoke-ACME {
                $pem = Get-Content 'TestDrive:\srvr1\acct1\example.com\cert.cer' -Raw
                [pscustomobject]@{ Content = [Text.Encoding]::ASCII.GetBytes($pem); Headers = @{} }
            }
            Mock -ModuleName Posh-ACME Get-AlternateLinks { 'https://acme.test/alternate' }
        }

        It "Does not copy the leaf into primary or alternate chains" {
            InModuleScope Posh-ACME -Parameters @{ OrderFolder = $orderFolder } {
                param($OrderFolder)
                $order = [pscustomobject]@{
                    PSTypeName = 'PoshACME.PAOrder'
                    Folder = $OrderFolder
                    expires = '2099-01-01T00:00:00Z'
                    certificate = 'https://acme.test/certificate'
                    MainDomain = 'example.com'
                    SANs = @()
                    FriendlyName = 'example.com'
                    PfxPass = 'test-password'
                }
                Export-PACertFiles $order -ErrorAction Stop
            }

            (Get-Item (Join-Path $orderFolder 'chain0.cer')).Length | Should -Be 0
            (Get-Item (Join-Path $orderFolder 'chain1.cer')).Length | Should -Be 0
            (Get-Item (Join-Path $orderFolder 'chain.cer')).Length | Should -Be 0
            $fullchain = Get-Content (Join-Path $orderFolder 'fullchain.cer') -Raw
            ([regex]::Matches($fullchain, '-----BEGIN CERTIFICATE-----')).Count | Should -Be 1
            (Get-Item (Join-Path $orderFolder 'fullchain.pfx')).Length | Should -BeGreaterThan 0
        }
    }

    Context "Expired Order" {

        # An expired order should use cached cert/chain files and our test
        # chain0.cer and chain1.cer are copies of the new default chains
        # in Staging that highlight issue #315:
        # https://github.com/rmbolger/Posh-ACME/issues/315
        #
        # chain0 = (STAGING) Pretend Pear X1 <- (STAGING) Doctored Durian Root CA X3
        # chain1 = (STAGING) Pretend Pear X1

        BeforeAll {
            Mock -ModuleName Posh-ACME Write-Warning {}
            Mock -ModuleName Posh-ACME Copy-Item {}
            Mock -ModuleName Posh-ACME Export-Pem {}
            Mock -ModuleName Posh-ACME Export-CertPfx {}
            InModuleScope Posh-ACME {
                Import-PAConfig
                $script:Order.expires = [DateTime]::Now.AddDays(-1).ToString('yyyy-MM-ddTHH:mm:ssZ', [Globalization.CultureInfo]::InvariantCulture)
            }
        }

        It "Uses chain0 when no PreferredChain" {
            InModuleScope Posh-ACME {
                $script:Order | Add-Member PreferredChain $null -Force
                { Export-PACertFiles } | Should -Not -Throw
            }
            Should -Invoke Write-Warning -ModuleName Posh-ACME -Times 1 -Exactly -ParameterFilter {
                $Message -like 'Order has expired. Unable to re-download cert/chain files. Using cached copies.'
            }
            Should -Invoke Copy-Item -ModuleName Posh-ACME -Times 1 -Exactly -ParameterFilter {
                $Path -like '*chain0.cer' -and $Destination -like '*chain.cer'
            }
            Should -Invoke Export-Pem -ModuleName Posh-ACME -Times 1 -Exactly -ParameterFilter {
                $OutputFile -like '*fullchain.cer'
            }
            Should -Invoke Export-CertPfx -ModuleName Posh-ACME -Times 2 -Exactly
        }

        It "Uses chain0 when PreferredChain (STAGING) Doctored Durian Root CA X3" {
            InModuleScope Posh-ACME {
                $script:Order | Add-Member PreferredChain "(STAGING) Doctored Durian Root CA X3" -Force
                { Export-PACertFiles } | Should -Not -Throw
            }
            Should -Invoke Write-Warning -ModuleName Posh-ACME -Times 1 -Exactly -ParameterFilter {
                $Message -like 'Order has expired. Unable to re-download cert/chain files. Using cached copies.'
            }
            Should -Invoke Copy-Item -ModuleName Posh-ACME -Times 1 -Exactly -ParameterFilter {
                $Path -like '*chain0.cer' -and $Destination -like '*chain.cer'
            }
            Should -Invoke Export-Pem -ModuleName Posh-ACME -Times 1 -Exactly -ParameterFilter {
                $OutputFile -like '*fullchain.cer'
            }
            Should -Invoke Export-CertPfx -ModuleName Posh-ACME -Times 2 -Exactly
        }

        It "Uses chain1 when PreferredChain (STAGING) Pretend Pear X1" {
            InModuleScope Posh-ACME {
                $script:Order | Add-Member PreferredChain "(STAGING) Pretend Pear X1" -Force
                { Export-PACertFiles } | Should -Not -Throw
            }
            Should -Invoke Write-Warning -ModuleName Posh-ACME -Times 1 -Exactly -ParameterFilter {
                $Message -like 'Order has expired. Unable to re-download cert/chain files. Using cached copies.'
            }
            Should -Invoke Copy-Item -ModuleName Posh-ACME -Times 1 -Exactly -ParameterFilter {
                $Path -like '*chain1.cer' -and $Destination -like '*chain.cer'
            }
            Should -Invoke Export-Pem -ModuleName Posh-ACME -Times 1 -Exactly -ParameterFilter {
                $OutputFile -like '*fullchain.cer'
            }
            Should -Invoke Export-CertPfx -ModuleName Posh-ACME -Times 2 -Exactly
        }

        It "Matches any issuer CN in a certificate" {
            Mock -ModuleName Posh-ACME Get-ChainIssuers {
                [pscustomobject]@{
                    issuer = @('Another CA', 'Preferred CA')
                    filePath = 'TestDrive:\srvr1\acct1\example.com\chain1.cer'
                    index = 0
                }
            }
            InModuleScope Posh-ACME {
                $script:Order | Add-Member PreferredChain 'Preferred CA' -Force
                Export-PACertFiles
            }
            Should -Invoke Copy-Item -ModuleName Posh-ACME -Times 1 -Exactly -ParameterFilter {
                $Path -like '*chain1.cer' -and $Destination -like '*chain.cer'
            }
        }

        It "Uses the default chain when a certificate has no issuer CN" {
            Mock -ModuleName Posh-ACME Get-ChainIssuers {
                [pscustomobject]@{
                    issuer = @()
                    filePath = 'TestDrive:\srvr1\acct1\example.com\chain1.cer'
                    index = 0
                }
            }
            InModuleScope Posh-ACME {
                $script:Order | Add-Member PreferredChain 'Preferred CA' -Force
                Export-PACertFiles
            }
            Should -Invoke Copy-Item -ModuleName Posh-ACME -Times 1 -Exactly -ParameterFilter {
                $Path -like '*chain0.cer' -and $Destination -like '*chain.cer'
            }
        }

    }

}
