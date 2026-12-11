Describe 'New-Csr' {
    BeforeAll {
        $modulePath = Join-Path $PSScriptRoot '../../Posh-ACME/CryptoHelper/CryptoHelper.psd1'
        Import-Module $modulePath -Force -ErrorAction Stop
        $mldsaType = 'System.Security.Cryptography.MLDsa' -as [type]
        $hasNativeMLDsa = $null -ne $mldsaType -and $mldsaType::IsSupported
    }

    It 'Generates and reuses an <KeyLength> key for signed CSRs' -TestCases @(
        @{ KeyLength = 'ml-dsa-44'; Oid = '2.16.840.1.101.3.4.3.17' }
        @{ KeyLength = 'ml-dsa-65'; Oid = '2.16.840.1.101.3.4.3.18' }
        @{ KeyLength = 'ml-dsa-87'; Oid = '2.16.840.1.101.3.4.3.19' }
    ) {
        $identifiers = @(
            @{ type = 'dns'; value = 'example.com' }
            @{ type = 'ip'; value = '192.0.2.1' }
        )
        $result = New-Csr -KeyLength $KeyLength -Subject 'CN=example.com' `
            -Identifiers $identifiers -OCSPMustStaple $true
        $result.PrivateKeyPem | Should -Match '^-----BEGIN PRIVATE KEY-----'
        $key = ConvertFrom-PemPrivateKey $result.PrivateKeyPem
        $key.alg | Should -BeExactly $KeyLength.ToUpperInvariant()
        $details = Get-CsrDetail $result.RequestPem
        $details.KeyLength | Should -BeExactly $KeyLength
        $details.Domain | Should -BeExactly @('example.com', '192.0.2.1')
        $details.OCSPMustStaple | Should -BeTrue

        $reused = New-Csr -KeyLength $KeyLength.ToUpperInvariant() -Subject 'CN=example.com' `
            -PrivateKeyPem $result.PrivateKeyPem
        $reused.PrivateKeyPem | Should -BeNullOrEmpty
        (Get-CsrDetail $reused.RequestPem).KeyLength | Should -BeExactly $KeyLength

        if ($hasNativeMLDsa) {
            foreach ($request in $result, $reused) {
                $base64 = $request.Base64Url.Replace('-', '+').Replace('_', '/')
                $base64 = $base64.PadRight($base64.Length + ((4 - $base64.Length % 4) % 4), '=')
                $der = [Convert]::FromBase64String($base64)
                $reader = [System.Formats.Asn1.AsnReader]::new(
                    [ReadOnlyMemory[byte]]::new($der), [System.Formats.Asn1.AsnEncodingRules]::DER)
                $outer = $reader.ReadSequence()
                $info = $outer.ReadSequence()
                $null = $info.ReadInteger()
                $null = $info.ReadEncodedValue()
                $spki = $info.ReadSequence()
                $publicAlgorithm = $spki.ReadSequence()
                $publicAlgorithm.ReadObjectIdentifier() | Should -BeExactly $Oid
                $publicAlgorithm.HasData | Should -BeFalse
                $signatureAlgorithm = $outer.ReadSequence()
                $signatureAlgorithm.ReadObjectIdentifier() | Should -BeExactly $Oid
                $signatureAlgorithm.HasData | Should -BeFalse
                # LoadSigningRequest verifies the CSR signature by default.
                $parsed = [Security.Cryptography.X509Certificates.CertificateRequest]::LoadSigningRequest(
                    $der, [Security.Cryptography.HashAlgorithmName]::SHA256,
                    [Security.Cryptography.X509Certificates.CertificateRequestLoadOptions]::UnsafeLoadCertificateExtensions,
                    $null)
                $publicKey = [Convert]::ToBase64String($parsed.PublicKey.EncodedKeyValue.RawData).
                    TrimEnd('=').Replace('+', '-').Replace('/', '_')
                $publicKey | Should -BeExactly $key.pub
                $usage = $parsed.CertificateExtensions | Where-Object { $_.Oid.Value -eq '2.5.29.15' }
                $usage.KeyUsages | Should -Be ([Security.Cryptography.X509Certificates.X509KeyUsageFlags]::DigitalSignature)
            }

            $native = $mldsaType::ImportFromPem($result.PrivateKeyPem)
            try {
                $external = [Security.Cryptography.X509Certificates.CertificateRequest]::new('CN=external.example', $native)
                $externalDetails = Get-CsrDetail $external.CreateSigningRequestPem() -WarningAction SilentlyContinue
                $externalDetails.KeyLength | Should -BeExactly $KeyLength
                $externalDetails.Domain | Should -BeExactly 'external.example'
            } finally { $native.Dispose() }
        }
    }

    It 'Rejects ML-DSA keys that do not match the requested algorithm' {
        $key = New-MLDsaKey 'ML-DSA-44' | ConvertTo-PemPrivateKey
        { New-Csr -KeyLength 'ml-dsa-65' -Subject '' -PrivateKeyPem $key } |
            Should -Throw '*does not match*'
        { New-Csr -KeyLength '2048' -Subject '' -PrivateKeyPem $key } |
            Should -Throw '*does not match*'
        $rsaKey = (New-Csr -KeyLength '2048' -Subject '').PrivateKeyPem
        { New-Csr -KeyLength 'ml-dsa-44' -Subject '' -PrivateKeyPem $rsaKey } |
            Should -Throw '*does not match*'
        { New-Csr -KeyLength 'ml-dsa-99' -Subject '' } |
            Should -Throw '*Unsupported ML-DSA*'
    }

    It 'Generates <KeyLength> private keys and signed CSRs' -TestCases @(
        @{ KeyLength = '2048'; PemHeader = '-----BEGIN PRIVATE KEY-----' }
        @{ KeyLength = 'ec-256'; PemHeader = '-----BEGIN EC PRIVATE KEY-----' }
    ) {
        $identifiers = @(
            @{ type = 'dns'; value = 'example.com' }
            @{ type = 'ip'; value = '192.0.2.1' }
        )

        $result = New-Csr -KeyLength $KeyLength -Subject 'CN=example.com' `
            -Identifiers $identifiers -OCSPMustStaple $true
        $details = $result.RequestPem | Get-CsrDetail

        $result.PrivateKeyPem | Should -Match "^$([regex]::Escape($PemHeader))"
        $result.Base64Url | Should -Not -BeNullOrEmpty
        $details.KeyLength | Should -BeExactly $KeyLength
        $details.Domain | Should -BeExactly @('example.com', '192.0.2.1')
        $details.OCSPMustStaple | Should -BeTrue
    }

    It 'Rejects unsupported EC key sizes' {
        { New-Csr -KeyLength 'ec-192' -Subject 'CN=example.com' } |
            Should -Throw '*Unsupported EC key size*'
    }

    It 'Rejects invalid private-key PEM' {
        { New-Csr -KeyLength 'ec-256' -Subject 'CN=example.com' -PrivateKeyPem 'not a PEM key' } |
            Should -Throw '*supported RSA, EC, or ML-DSA private key*'
    }
}
