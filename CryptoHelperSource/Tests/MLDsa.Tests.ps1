Describe 'CryptoHelper ML-DSA' {
    BeforeAll {
        $modulePath = Join-Path $PSScriptRoot '..\..\Posh-ACME\CryptoHelper\CryptoHelper.psd1'
        Import-Module $modulePath -Force -ErrorAction Stop

        function ConvertFrom-TestBase64Url([string]$Value) {
            $base64 = $Value.Replace('-', '+').Replace('_', '/')
            $base64 = $base64.PadRight($base64.Length + ((4 - $base64.Length % 4) % 4), '=')
            [Convert]::FromBase64String($base64)
        }

        function ConvertTo-TestBase64Url([byte[]]$Value) {
            [Convert]::ToBase64String($Value).TrimEnd('=').Replace('+', '-').Replace('/', '_')
        }

        function New-TestDer([byte]$Tag, [byte[]]$Value) {
            $length = $Value.Length
            if ($length -lt 128) {
                $lengthBytes = [byte[]]@($length)
            } elseif ($length -lt 256) {
                $lengthBytes = [byte[]]@(0x81, $length)
            } else {
                $lengthBytes = [byte[]]@(0x82, ($length -shr 8), ($length -band 0xff))
            }
            return ,([byte[]](@($Tag) + $lengthBytes + $Value))
        }

        function New-TestMLDsaPem([byte[]]$PrivateChoice, [byte[]]$PublicKey) {
            $version = if ($PublicKey) { 1 } else { 0 }
            $oid = [byte[]]@(0x06, 0x09, 0x60, 0x86, 0x48, 0x01, 0x65, 0x03, 0x04, 0x03, 0x11)
            $content = [byte[]]((New-TestDer 0x02 ([byte[]]@($version))) +
                (New-TestDer 0x30 $oid) + (New-TestDer 0x04 $PrivateChoice))
            if ($PublicKey) {
                $content += New-TestDer 0x81 ([byte[]](@(0) + $PublicKey))
            }
            $der = New-TestDer 0x30 $content
            return "-----BEGIN PRIVATE KEY-----`n$([Convert]::ToBase64String($der))`n-----END PRIVATE KEY-----"
        }

        $mldsaType = 'System.Security.Cryptography.MLDsa' -as [type]
        $hasNativeMLDsa = $null -ne $mldsaType -and $mldsaType::IsSupported
    }

    It 'Generates <Algorithm> keys matching the RFC 9964 zero-seed thumbprint' -TestCases @(
        @{ Algorithm = 'ML-DSA-44'; PublicLength = 1312; Thumbprint = 'T4xl70S7MT6Zeq6r9V9fPJGVn76wfnXJ21-gyo0Gu6o' }
        @{ Algorithm = 'ML-DSA-65'; PublicLength = 1952; Thumbprint = 'Suiu29qbfuaBaR4Ats-c6XQBePB_OpAxAwcTR_0KXVM' }
        @{ Algorithm = 'ML-DSA-87'; PublicLength = 2592; Thumbprint = 'tRn1JNIkgMsABVQBlXeDHxAIcclh-2IX0UdDEzPt5XU' }
    ) {
        $key = New-MLDsaKey -Algorithm $Algorithm -Seed ([byte[]]::new(32))
        $key | Should -BeOfType 'System.Collections.IDictionary'
        $key.priv | Should -BeExactly 'AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA'
        (ConvertFrom-TestBase64Url $key.pub).Length | Should -Be $PublicLength
        $public = ConvertTo-MLDsaKey $key -PublicOnly
        @($public.Keys) | Should -BeExactly @('alg', 'kty', 'pub')
        $json = ConvertTo-Json -InputObject $public -Compress
        $sha = [Security.Cryptography.SHA256]::Create()
        try {
            ConvertTo-TestBase64Url ($sha.ComputeHash([Text.Encoding]::UTF8.GetBytes($json))) |
                Should -BeExactly $Thumbprint
        } finally { $sha.Dispose() }
    }

    It 'Signs and round-trips <Algorithm> keys through PKCS#8' -TestCases @(
        @{ Algorithm = 'ML-DSA-44'; SignatureLength = 2420 }
        @{ Algorithm = 'ML-DSA-65'; SignatureLength = 3309 }
        @{ Algorithm = 'ML-DSA-87'; SignatureLength = 4627 }
    ) {
        $key = New-MLDsaKey -Algorithm $Algorithm
        $secondKey = New-MLDsaKey -Algorithm $Algorithm
        $key.priv | Should -Not -BeExactly $secondKey.priv
        $pem = ConvertTo-PemPrivateKey -Jwk $key
        $pem | Should -Match '^-----BEGIN PRIVATE KEY-----'
        $imported = ConvertFrom-PemPrivateKey -Pem $pem
        $imported.alg | Should -BeExactly $Algorithm
        $imported.pub | Should -BeExactly $key.pub
        $imported.priv | Should -BeExactly $key.priv

        $data = [Text.Encoding]::ASCII.GetBytes('protected.payload')
        $signature = Get-MLDsaSignature -Jwk $imported -Data $data
        ($signature -is [byte[]]) | Should -BeTrue
        $signature.Length | Should -Be $SignatureLength
        if ($hasNativeMLDsa) {
            $native = $mldsaType::ImportFromPem($pem)
            try {
                (ConvertTo-TestBase64Url $native.ExportMLDsaPublicKey()) | Should -BeExactly $key.pub
                $native.VerifyData($data, $signature, [byte[]]@()) | Should -BeTrue
                $data[0] = $data[0] -bxor 1
                $native.VerifyData($data, $signature, [byte[]]@()) | Should -BeFalse
                $emptySignature = Get-MLDsaSignature -Jwk $imported -Data ([byte[]]@())
                $native.VerifyData([byte[]]@(), $emptySignature, [byte[]]@()) | Should -BeTrue
            } finally { $native.Dispose() }
        }
    }

    It 'Warns and exports PKCS#8 for <Algorithm> when legacy format is requested' -TestCases @(
        @{ Algorithm = 'ML-DSA-44' }
        @{ Algorithm = 'ML-DSA-65' }
        @{ Algorithm = 'ML-DSA-87' }
    ) {
        $key = New-MLDsaKey -Algorithm $Algorithm
        $expected = ConvertTo-PemPrivateKey -Jwk $key
        $actual = ConvertTo-PemPrivateKey -Jwk $key -LegacyFormat -WarningVariable exportWarning -WarningAction SilentlyContinue
        @($exportWarning).Count | Should -Be 1
        $exportWarning[0].Message | Should -Match 'legacy PEM format.*PKCS#8'
        $actual | Should -BeExactly $expected
        $imported = ConvertFrom-PemPrivateKey -Pem $actual
        $imported.pub | Should -BeExactly $key.pub
        $imported.priv | Should -BeExactly $key.priv
    }

    It 'Rejects invalid JWKs and unsupported signing or export' {
        $key = New-MLDsaKey 'ML-DSA-44'
        $other = New-MLDsaKey 'ML-DSA-44'
        $public = ConvertTo-MLDsaKey $key -PublicOnly
        { Get-MLDsaSignature -Jwk $public -Data ([byte[]]@(1)) } | Should -Throw '*requires a private seed*'
        { New-MLDsaKey 'ML-DSA-99' } | Should -Throw '*Unsupported ML-DSA*'
        { New-MLDsaKey 'ML-DSA-44' -Seed ([byte[]]::new(31)) } | Should -Throw

        $bad = @{ kty = 'AKP'; alg = $key.alg; pub = $other.pub; priv = $key.priv }
        { ConvertTo-MLDsaKey $bad } | Should -Throw '*does not match*'
        { Get-MLDsaSignature -Jwk $bad -Data ([byte[]]@(1)) } | Should -Throw '*does not match*'
        { ConvertTo-PemPrivateKey -Jwk $bad } | Should -Throw '*does not match*'
        $bad.priv = 'AA'
        { ConvertTo-MLDsaKey $bad } | Should -Throw '*32-byte seed*'
        $bad.priv = $key.priv + '='
        { ConvertTo-MLDsaKey $bad } | Should -Throw '*base64url*'
        $bad.priv = $key.priv
        $bad.pub = 'AA'
        { ConvertTo-MLDsaKey $bad } | Should -Throw '*public key length*'
        $bad.pub = $key.pub
        $bad.alg = 'ML-DSA-65'
        { ConvertTo-MLDsaKey $bad } | Should -Throw '*public key length*'
    }

    It 'Rejects a PKCS#8 key with a mismatched public key' {
        $key = New-MLDsaKey 'ML-DSA-44'
        $other = New-MLDsaKey 'ML-DSA-44'
        $seed = ConvertFrom-TestBase64Url $key.priv
        $pem = New-TestMLDsaPem (New-TestDer 0x80 $seed) (ConvertFrom-TestBase64Url $other.pub)
        { ConvertFrom-PemPrivateKey $pem } | Should -Throw '*mismatched public key*'
        { New-Csr -KeyLength 'ml-dsa-44' -Subject '' -PrivateKeyPem $pem } |
            Should -Throw '*mismatched public key*'
    }

    It 'Accepts consistent seed-and-expanded PKCS#8 and rejects expanded-only or inconsistent keys' -Skip:(-not ('System.Security.Cryptography.MLDsa' -as [type])) {
        if (-not $hasNativeMLDsa) { Set-ItResult -Skipped -Because 'Native ML-DSA is unavailable'; return }
        $key = New-MLDsaKey 'ML-DSA-44'
        $seed = ConvertFrom-TestBase64Url $key.priv
        $native = $mldsaType::ImportFromPem((ConvertTo-PemPrivateKey -Jwk $key))
        try { $expanded = $native.ExportMLDsaPrivateKey() } finally { $native.Dispose() }
        $both = New-TestDer 0x30 ([byte[]]((New-TestDer 0x04 $seed) + (New-TestDer 0x04 $expanded)))
        $imported = ConvertFrom-PemPrivateKey (New-TestMLDsaPem $both $null)
        $imported.pub | Should -BeExactly $key.pub
        $imported.priv | Should -BeExactly $key.priv
        $request = New-Csr -KeyLength 'ml-dsa-44' -Subject 'CN=example.com' `
            -PrivateKeyPem (New-TestMLDsaPem $both $null)
        (Get-CsrDetail $request.RequestPem).KeyLength | Should -BeExactly 'ml-dsa-44'
        $expandedOnly = New-TestMLDsaPem (New-TestDer 0x04 $expanded) $null
        { ConvertFrom-PemPrivateKey $expandedOnly } | Should -Throw '*expanded-only*'
        { New-Csr -KeyLength 'ml-dsa-44' -Subject '' -PrivateKeyPem $expandedOnly } |
            Should -Throw '*expanded-only*'
        $expanded[0] = $expanded[0] -bxor 1
        $both = New-TestDer 0x30 ([byte[]]((New-TestDer 0x04 $seed) + (New-TestDer 0x04 $expanded)))
        { ConvertFrom-PemPrivateKey (New-TestMLDsaPem $both $null) } | Should -Throw
        { New-Csr -KeyLength 'ml-dsa-44' -Subject '' -PrivateKeyPem (New-TestMLDsaPem $both $null) } |
            Should -Throw
    }
}
