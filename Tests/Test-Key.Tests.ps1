Describe 'Test-Key' {
    BeforeAll {
        $env:POSHACME_HOME = 'TestDrive:\'
        Import-Module (Join-Path $PSScriptRoot '..\Posh-ACME\Posh-ACME.psd1') -Force
    }

    It 'Accepts RSA, EC and ML-DSA public keys unless private keys are required' {
        InModuleScope Posh-ACME {
            $rsa = [Security.Cryptography.RSACryptoServiceProvider]::new(2048)
            $rsaPublic = [Security.Cryptography.RSACryptoServiceProvider]::new()
            $rsaPublic.ImportParameters($rsa.ExportParameters($false))
            $rsaNative = [Security.Cryptography.RSA]::Create()
            $rsaNative.ImportParameters($rsa.ExportParameters($true))
            $rsaNativePublic = [Security.Cryptography.RSA]::Create()
            $rsaNativePublic.ImportParameters($rsaNative.ExportParameters($false))
            $ec = [Security.Cryptography.ECDsa]::Create([Security.Cryptography.ECCurve+NamedCurves]::nistP256)
            $ecPublic = [Security.Cryptography.ECDsa]::Create()
            $ecPublic.ImportParameters($ec.ExportParameters($false))
            $mlDsa = New-MLDsaKey -Algorithm 'ML-DSA-44'
            $mlDsaPublic = ConvertTo-MLDsaKey -Jwk $mlDsa -PublicOnly

            try {
                foreach ($key in @($rsa, $rsaNative, $ec, $mlDsa)) {
                    Test-Key $key | Should -BeTrue
                    Test-Key $key -PrivateOnly | Should -BeTrue
                    { Test-Key $key -PrivateOnly -ThrowOnFail } | Should -Not -Throw
                }
                foreach ($key in @($rsaPublic, $rsaNativePublic, $ecPublic, $mlDsaPublic)) {
                    Test-Key $key | Should -BeTrue
                    Test-Key $key -PrivateOnly | Should -BeFalse
                    { Test-Key $key -PrivateOnly -ThrowOnFail } | Should -Throw '*private key*'
                }
            } finally {
                $rsa.Dispose()
                $rsaPublic.Dispose()
                $rsaNative.Dispose()
                $rsaNativePublic.Dispose()
                $ec.Dispose()
                $ecPublic.Dispose()
            }
        }
    }

    It 'Rejects invalid ML-DSA keys with or without throwing' {
        InModuleScope Posh-ACME {
            $key = New-MLDsaKey -Algorithm 'ML-DSA-44'
            $key.pub = (New-MLDsaKey -Algorithm 'ML-DSA-44').pub
            Test-Key $key | Should -BeFalse
            { Test-Key $key -ThrowOnFail } | Should -Throw '*does not match*'
            $key.pub = 'A'
            Test-Key $key | Should -BeFalse
            { Test-Key $key -ThrowOnFail } | Should -Throw
            Test-Key 'not a key' | Should -BeFalse
        }
    }

    It 'Rejects public-only raw keys before requesting a nonce' {
        InModuleScope Posh-ACME {
            Mock Get-PAServer { [pscustomobject]@{} }
            Mock Get-Nonce { 'nonce' }
            $rsa = [Security.Cryptography.RSACryptoServiceProvider]::new(2048)
            $public = [Security.Cryptography.RSACryptoServiceProvider]::new()
            $public.ImportParameters($rsa.ExportParameters($false))
            $ec = [Security.Cryptography.ECDsa]::Create([Security.Cryptography.ECCurve+NamedCurves]::nistP256)
            $ecPublic = [Security.Cryptography.ECDsa]::Create()
            $ecPublic.ImportParameters($ec.ExportParameters($false))
            $mlDsa = New-MLDsaKey -Algorithm 'ML-DSA-44'
            $mlDsaPublic = ConvertTo-MLDsaKey -Jwk $mlDsa -PublicOnly
            try {
                foreach ($key in @($public, $ecPublic, $mlDsaPublic)) {
                    { Invoke-ACME @{ alg = 'unused'; url = 'https://acme.test' } '{}' -Key $key } |
                        Should -Throw '*private key*'
                }
                Should -Not -Invoke Get-Nonce
            } finally {
                $rsa.Dispose()
                $public.Dispose()
                $ec.Dispose()
                $ecPublic.Dispose()
            }
        }
    }
}
