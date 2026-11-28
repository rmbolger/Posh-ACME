Describe "Get-PACertificate ARI ID" {

    BeforeAll {
        $env:POSHACME_HOME = 'TestDrive:\'
        Import-Module (Join-Path $PSScriptRoot '..\Posh-ACME\Posh-ACME.psd1') -Force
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
}
