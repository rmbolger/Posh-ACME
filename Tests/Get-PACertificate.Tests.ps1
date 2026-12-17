Describe 'Get-PACertificate' {

    BeforeAll {
        $previousHome = $env:POSHACME_HOME
        $configRoot = 'TestDrive:\PACertificateConfig'
        New-Item -Path $configRoot -ItemType Directory | Out-Null
        Get-ChildItem (Join-Path $PSScriptRoot 'TestFiles/ConfigRoot') |
            Copy-Item -Destination $configRoot -Recurse
        $env:POSHACME_HOME = $configRoot
        Import-Module (Join-Path $PSScriptRoot '../Posh-ACME/Posh-ACME.psd1') -Force
    }

    AfterAll {
        Remove-Module Posh-ACME -ErrorAction Ignore
        $env:POSHACME_HOME = $previousHome
    }

    It "Matches the RFC 9773 Appendix A certificate identifier" {
        InModuleScope Posh-ACME {
            Mock -ModuleName Posh-ACME Get-PAAccount { [pscustomobject]@{} }
            Mock -ModuleName Posh-ACME Get-PAOrder {
                [pscustomobject]@{
                    PSTypeName = 'PoshACME.PAOrder'
                    Folder     = 'TestDrive:\ari-vector'
                    PfxPass    = $null
                    KeyLength  = 256
                }
            }

            New-Item -ItemType Directory -Path 'TestDrive:\ari-vector' -Force | Out-Null
            @'
-----BEGIN CERTIFICATE-----
MIIBQzCB66ADAgECAgUAh2VDITAKBggqhkjOPQQDAjAVMRMwEQYDVQQDEwpFeGFt
cGxlIENBMCIYDzAwMDEwMTAxMDAwMDAwWhgPMDAwMTAxMDEwMDAwMDBaMBYxFDAS
BgNVBAMTC2V4YW1wbGUuY29tMFkwEwYHKoZIzj0CAQYIKoZIzj0DAQcDQgAEeBZu
7cbpAYNXZLbbh8rNIzuOoqOOtmxA1v7cRm//AwyMwWxyHz4zfwmBhcSrf47NUAFf
qzLQ2PPQxdTXREYEnKMjMCEwHwYDVR0jBBgwFoAUaYhba4dGQEHhs3uEe6CuLN4B
yNQwCgYIKoZIzj0EAwIDRwAwRAIge09+S5TZAlw5tgtiVvuERV6cT4mfutXIlwTb
+FYN/8oCIClDsqBklhB9KAelFiYt9+6FDj3z4KGVelYM5MdsO3pK
-----END CERTIFICATE-----
'@ | Set-Content 'TestDrive:\ari-vector\cert.cer'

            $cert = Get-PACertificate -Name 'example.com'
            $cert.ARIId | Should -BeExactly 'aYhba4dGQEHhs3uEe6CuLN4ByNQ.AIdlQyE'
        }
    }
    It 'Builds certificate details using CryptoHelper' {
        $certificate = Get-PACertificate -MainDomain 'example.com'
        $certificate.Subject | Should -BeExactly 'CN=example.com'
        $certificate.IsMTC | Should -BeOfType [bool]
        $certificate.IsMTC | Should -BeFalse
        $certificate.Thumbprint | Should -BeExactly '47D51C8D00859491824D57F50BB35DEE07D2E029'
        $certificate.ARIId | Should -BeExactly 'zLv6VMSCAzhtm2UPIvh5pkMrGZM.HLlxoKGfUSg'
        $certificate.Serial | Should -BeExactly '2069810438473732392'
        $certificate.AllSANs | Should -BeExactly @('example.com')
    }

    It 'Identifies an MTC regardless of the order key length' {
        $folder = Join-Path $TestDrive 'mtc-oid'
        New-Item -ItemType Directory -Path $folder | Out-Null
        Copy-Item (Join-Path $PSScriptRoot 'TestFiles/mtc-oid.cer') (Join-Path $folder 'cert.cer')
        InModuleScope Posh-ACME -Parameters @{ Folder = $folder } {
            param($Folder)
            Mock Get-PAAccount { [pscustomobject]@{} }
            Mock Get-PAOrder {
                [pscustomobject]@{
                    PSTypeName = 'PoshACME.PAOrder'
                    Folder = $Folder
                    KeyLength = 'ec-256'
                }
            }
            $certificate = Get-PACertificate -Name 'example.com'
            $certificate.IsMTC | Should -BeOfType [bool]
            $certificate.IsMTC | Should -BeTrue
            $certificate.KeyLength | Should -BeExactly 'ec-256'
        }
    }
}
