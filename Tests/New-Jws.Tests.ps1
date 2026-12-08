Describe "New-Jws" {

    BeforeAll {
        $env:POSHACME_HOME = 'TestDrive:\'
        Import-Module (Join-Path $PSScriptRoot '..\Posh-ACME\Posh-ACME.psd1') -Force
    }

    Context "Key Validation" {

        It "Does not throw with good RSA Keys" -TestCases @(
            @{ Size = 2048 }
            @{ Size = 2176 }
            @{ Size = 3072 }
            @{ Size = 4096 }
        ) {
            InModuleScope Posh-ACME -Parameters @{Size=$Size} {
                param($Size)

                $keypair = [Security.Cryptography.RSACryptoServiceProvider]::new($Size)
                $header = [ordered]@{
                    alg   = 'RS256'
                    jwk   = $keypair | ConvertTo-Jwk -PublicOnly
                    nonce = 'fakenonce'
                    url   = 'https://example.com'
                }
                { New-Jws -Key $keypair -Header $header -Payload '' } | Should -Not -Throw
            }
        }

        Context 'ML-DSA signatures' {
            It 'Signs <Algorithm> JWS messages with the matching key' -TestCases @(
                @{ Algorithm = 'ML-DSA-44'; SignatureLength = 2420 }
                @{ Algorithm = 'ML-DSA-65'; SignatureLength = 3309 }
                @{ Algorithm = 'ML-DSA-87'; SignatureLength = 4627 }
            ) {
                InModuleScope Posh-ACME -Parameters @{ Algorithm = $Algorithm; SignatureLength = $SignatureLength } {
                    param($Algorithm, $SignatureLength)
                    $key = New-MLDsaKey -Algorithm $Algorithm
                    $header = @{ alg = $Algorithm; kid = 'account'; nonce = 'nonce'; url = 'https://acme.test' }
                    $jws = New-Jws $key $header '{"test":true}' | ConvertFrom-Json
                    $protected = $jws.protected | ConvertFrom-Base64Url | ConvertFrom-Json
                    $protected.alg | Should -BeExactly $Algorithm
                    $signature = ConvertFrom-Base64Url $jws.signature -AsByteArray
                    $signature.Length | Should -Be $SignatureLength

                    $nativeType = 'System.Security.Cryptography.MLDsa' -as [type]
                    if ($null -ne $nativeType -and $nativeType::IsSupported) {
                        $native = $nativeType::ImportFromPem((ConvertTo-PemPrivateKey -Jwk $key))
                        try {
                            $message = [Text.Encoding]::ASCII.GetBytes("$($jws.protected).$($jws.payload)")
                            $native.VerifyData($message, [byte[]]$signature, [byte[]]@()) | Should -BeTrue
                        } finally { $native.Dispose() }
                    }
                }
            }

            It 'Rejects public-only, invalid, and mismatched keys' {
                InModuleScope Posh-ACME {
                    $key = New-MLDsaKey -Algorithm 'ML-DSA-44'
                    $public = ConvertTo-MLDsaKey $key -PublicOnly
                    $header = @{ alg = 'ML-DSA-44'; kid = 'account'; nonce = 'nonce'; url = 'https://acme.test' }
                    { New-Jws $public $header '' } | Should -Throw '*private key*'
                    $header.alg = 'ML-DSA-65'
                    { New-Jws $key $header '' } | Should -Throw '*does not match*'
                    $header.alg = 'ml-dsa-44'
                    { New-Jws $key $header '' } | Should -Throw '*does not match*'
                    $key.priv = 'invalid'
                    { New-Jws $key $header '' -NoHeaderValidation } | Should -Throw
                }
            }
        }

        It "Throws with bad RSA Keys" -TestCases @(
            @{ Size = 1024 }
        ) {
            InModuleScope Posh-ACME -Parameters @{Size=$Size} {
                param($Size)

                $keypair = [Security.Cryptography.RSACryptoServiceProvider]::new($Size)
                $header = [ordered]@{
                    alg   = 'RS256'
                    jwk   = $keypair | ConvertTo-Jwk -PublicOnly
                    nonce = 'fakenonce'
                    url   = 'https://example.com'
                }
                { New-Jws -Key $keypair -Header $header -Payload '' } | Should -Throw
            }
        }

        It "Validates EC Keys" -TestCases @(
            @{ Alg = 'ES256'; Curve = [Security.Cryptography.ECCurve+NamedCurves]::nistP256 }
            @{ Alg = 'ES384'; Curve = [Security.Cryptography.ECCurve+NamedCurves]::nistP384 }
            @{ Alg = 'ES512'; Curve = [Security.Cryptography.ECCurve+NamedCurves]::nistP521 }
        ) {
            InModuleScope Posh-ACME -Parameters @{Alg=$Alg; Curve=$Curve} {
                param($Alg,$Curve)

                $keypair = [Security.Cryptography.ECDsa]::Create($Curve)
                $header = [ordered]@{
                    alg   = $Alg
                    jwk   = $keypair | ConvertTo-Jwk -PublicOnly
                    nonce = 'fakenonce'
                    url   = 'https://example.com'
                }
                { New-Jws -Key $keypair -Header $header -Payload '' } | Should -Not -Throw
            }
        }
    }

    Context "Header validation" {
        It "Validates header parameters" {
            InModuleScope Posh-ACME {

                $rsaKey = [Security.Cryptography.RSACryptoServiceProvider]::new(2048)
                $rsaHeader = [ordered]@{
                    alg   = 'RS256'
                    jwk   = ($rsaKey | ConvertTo-Jwk -PublicOnly)
                    nonce = 'fakenonce'
                    url   ='https://example.com'
                }
                $ecKey = [Security.Cryptography.ECDsa]::Create(
                    [Security.Cryptography.ECCurve+NamedCurves]::nistP256
                )
                $ecHeader = [ordered]@{
                    alg   = 'ES256'
                    jwk   = ($ecKey | ConvertTo-Jwk -PublicOnly)
                    nonce = 'fakenonce'
                    url   = 'https://example.com'
                }
                $hmac = [Security.Cryptography.HMACSHA256]::new((1..64))
                $hmacHeader = [ordered]@{
                    alg = 'HS256'
                    kid = 'xxxxxxxxxxxx'
                    url = 'https://example.com'
                }

                # proper headers should not throw
                { New-Jws $rsaKey $rsaHeader '' } | Should -Not -Throw
                { New-Jws $ecKey $ecHeader '' }   | Should -Not -Throw

                # header mistakes should throw unless -NoHeaderValidation

                # RSA
                $rsaHeader.Remove('alg')
                { New-Jws $rsaKey $rsaHeader '' }                     | Should -Throw
                { New-Jws $rsaKey $rsaHeader '' -NoHeaderValidation } | Should -Not -Throw
                $rsaHeader.alg = 'fake'
                { New-Jws $rsaKey $rsaHeader '' }                     | Should -Throw
                { New-Jws $rsaKey $rsaHeader '' -NoHeaderValidation } | Should -Not -Throw
                $rsaHeader.alg = 'ES256'
                { New-Jws $rsaKey $rsaHeader '' }                     | Should -Throw
                { New-Jws $rsaKey $rsaHeader '' -NoHeaderValidation } | Should -Not -Throw
                $rsaHeader.alg = 'HS256'
                { New-Jws $rsaKey $rsaHeader '' }                     | Should -Throw
                { New-Jws $rsaKey $rsaHeader '' -NoHeaderValidation } | Should -Not -Throw
                $rsaHeader.alg = 'RS256'
                $rsaHeader.kid = 'xxxxxxxxxxxx'
                { New-Jws $rsaKey $rsaHeader '' }                     | Should -Throw
                { New-Jws $rsaKey $rsaHeader '' -NoHeaderValidation } | Should -Not -Throw
                $rsaHeader.Remove('kid')
                $rsaHeader.Remove('jwk')
                { New-Jws $rsaKey $rsaHeader '' }                     | Should -Throw
                { New-Jws $rsaKey $rsaHeader '' -NoHeaderValidation } | Should -Not -Throw
                $rsaHeader.kid = '     '
                { New-Jws $rsaKey $rsaHeader '' }                     | Should -Throw
                { New-Jws $rsaKey $rsaHeader '' -NoHeaderValidation } | Should -Not -Throw
                $rsaHeader.Remove('kid')
                $rsaHeader.jwk = '     '
                { New-Jws $rsaKey $rsaHeader '' }                     | Should -Throw
                { New-Jws $rsaKey $rsaHeader '' -NoHeaderValidation } | Should -Not -Throw
                $rsaHeader.jwk = ($rsaKey | ConvertTo-Jwk -PublicOnly)
                $rsaHeader.Remove('nonce')
                { New-Jws $rsaKey $rsaHeader '' }                     | Should -Throw
                { New-Jws $rsaKey $rsaHeader '' -NoHeaderValidation } | Should -Not -Throw
                $rsaHeader.nonce = '     '
                { New-Jws $rsaKey $rsaHeader '' }                     | Should -Throw
                { New-Jws $rsaKey $rsaHeader '' -NoHeaderValidation } | Should -Not -Throw
                $rsaHeader.nonce = 'fakenonce'
                $rsaHeader.Remove('url')
                { New-Jws $rsaKey $rsaHeader '' }                     | Should -Throw
                { New-Jws $rsaKey $rsaHeader '' -NoHeaderValidation } | Should -Not -Throw
                $rsaHeader.url = '     '
                { New-Jws $rsaKey $rsaHeader '' }                     | Should -Throw
                { New-Jws $rsaKey $rsaHeader '' -NoHeaderValidation } | Should -Not -Throw
                $rsaHeader.url = 'https://example.com'

                # EC
                $ecHeader.Remove('alg')
                { New-Jws $ecKey $ecHeader '' }                     | Should -Throw
                { New-Jws $ecKey $ecHeader '' -NoHeaderValidation } | Should -Not -Throw
                $ecHeader.alg = 'fake'
                { New-Jws $ecKey $ecHeader '' }                     | Should -Throw
                { New-Jws $ecKey $ecHeader '' -NoHeaderValidation } | Should -Not -Throw
                $ecHeader.alg = 'RS256'
                { New-Jws $ecKey $ecHeader '' }                     | Should -Throw
                { New-Jws $ecKey $ecHeader '' -NoHeaderValidation } | Should -Not -Throw
                $ecHeader.alg = 'HS256'
                { New-Jws $ecKey $ecHeader '' }                     | Should -Throw
                { New-Jws $ecKey $ecHeader '' -NoHeaderValidation } | Should -Not -Throw
                $ecHeader.alg = 'ES256'
                $ecHeader.kid = 'xxxxxxxxxxxx'
                { New-Jws $ecKey $ecHeader '' }                     | Should -Throw
                { New-Jws $ecKey $ecHeader '' -NoHeaderValidation } | Should -Not -Throw
                $ecHeader.Remove('kid')
                $ecHeader.Remove('jwk')
                { New-Jws $ecKey $ecHeader '' }                     | Should -Throw
                { New-Jws $ecKey $ecHeader '' -NoHeaderValidation } | Should -Not -Throw
                $ecHeader.kid = '     '
                { New-Jws $ecKey $ecHeader '' }                     | Should -Throw
                { New-Jws $ecKey $ecHeader '' -NoHeaderValidation } | Should -Not -Throw
                $ecHeader.Remove('kid')
                $ecHeader.jwk = '     '
                { New-Jws $ecKey $ecHeader '' }                     | Should -Throw
                { New-Jws $ecKey $ecHeader '' -NoHeaderValidation } | Should -Not -Throw
                $ecHeader.jwk = ($ecKey | ConvertTo-Jwk -PublicOnly)
                $ecHeader.Remove('nonce')
                { New-Jws $ecKey $ecHeader '' }                     | Should -Throw
                { New-Jws $ecKey $ecHeader '' -NoHeaderValidation } | Should -Not -Throw
                $ecHeader.nonce = '     '
                { New-Jws $ecKey $ecHeader '' }                     | Should -Throw
                { New-Jws $ecKey $ecHeader '' -NoHeaderValidation } | Should -Not -Throw
                $ecHeader.nonce = 'fakenonce'
                $ecHeader.Remove('url')
                { New-Jws $ecKey $ecHeader '' }                     | Should -Throw
                { New-Jws $ecKey $ecHeader '' -NoHeaderValidation } | Should -Not -Throw
                $ecHeader.url = '     '
                { New-Jws $ecKey $ecHeader '' }                     | Should -Throw
                { New-Jws $ecKey $ecHeader '' -NoHeaderValidation } | Should -Not -Throw
                $ecHeader.url = 'https://example.com'

                # HMAC
                $hmacHeader.Remove('alg')
                { New-Jws $hmac $hmacHeader '' }                     | Should -Throw
                { New-Jws $hmac $hmacHeader '' -NoHeaderValidation } | Should -Not -Throw
                $hmacHeader.alg = 'fake'
                { New-Jws $hmac $hmacHeader '' }                     | Should -Throw
                { New-Jws $hmac $hmacHeader '' -NoHeaderValidation } | Should -Not -Throw
                $hmacHeader.alg = 'RS256'
                { New-Jws $hmac $hmacHeader '' }                     | Should -Throw
                { New-Jws $hmac $hmacHeader '' -NoHeaderValidation } | Should -Not -Throw
                $hmacHeader.alg = 'ES256'
                { New-Jws $hmac $hmacHeader '' }                     | Should -Throw
                { New-Jws $hmac $hmacHeader '' -NoHeaderValidation } | Should -Not -Throw
            }
        }
    }

    Context "RSA 2048" {
        It "Creates Valid JWS" {
            InModuleScope Posh-ACME {

                $keypair = [Security.Cryptography.RSACryptoServiceProvider]::new(2048)
                $origHeader = [ordered]@{
                    alg   = 'RS256'
                    jwk   = ($keypair | ConvertTo-Jwk -PublicOnly)
                    nonce = 'fakenonce'
                    url   ='https://example.com'
                }
                $origPayload = '{"mykey":"myvalue"}'

                $result = New-Jws $keypair $origHeader $origPayload
                { $result | ConvertFrom-Json } | Should -Not -Throw

                $jws = $result | ConvertFrom-Json
                { $jws.payload   | ConvertFrom-Base64Url }              | Should -Not -Throw
                { $jws.protected | ConvertFrom-Base64Url }              | Should -Not -Throw
                { $jws.signature | ConvertFrom-Base64Url -AsByteArray } | Should -Not -Throw

                $payload = $jws.payload | ConvertFrom-Base64Url
                { $payload | ConvertFrom-Json } | Should -Not -Throw
                $payload | Should -BeExactly $origPayload

                $protected = $jws.protected | ConvertFrom-Base64Url
                { $protected | ConvertFrom-Json } | Should -Not -Throw

                $header = $protected | ConvertFrom-Json
                $header.alg   | Should -BeExactly $origHeader.alg
                $header.nonce | Should -BeExactly $origHeader.nonce
                $header.url   | Should -BeExactly $origHeader.url
                ($header.jwk | ConvertTo-Json -Compress) | Should -BeExactly ($origHeader.jwk | ConvertTo-Json -Compress)

                # verify the signature
                $sigBytes = $jws.signature | ConvertFrom-Base64Url -AsByteArray
                $dataBytes = [Text.Encoding]::ASCII.GetBytes("$($jws.protected).$($jws.payload)")
                $pubKey = ConvertFrom-Jwk ($header.jwk | ConvertTo-Json)
                $HashAlgo = [Security.Cryptography.HashAlgorithmName]::SHA256
                $PaddingType = [Security.Cryptography.RSASignaturePadding]::Pkcs1
                $pubKey.VerifyData($dataBytes,$sigBytes,$HashAlgo,$PaddingType) | Should -BeTrue
            }
        }
    }

    Context "EC P-256" {
        It "Creates Valid JWS" {
            InModuleScope Posh-ACME {

                $keypair = [Security.Cryptography.ECDsa]::Create(
                    [Security.Cryptography.ECCurve+NamedCurves]::nistP256
                )
                $origHeader = [ordered]@{
                    alg   = 'ES256'
                    jwk   = ($keypair | ConvertTo-Jwk -PublicOnly)
                    nonce = 'fakenonce'
                    url   = 'https://example.com'
                }
                $origPayload = '{"mykey":"myvalue"}'

                $result = New-Jws $keypair $origHeader $origPayload
                { $result | ConvertFrom-Json } | Should -Not -Throw

                $jws = $result | ConvertFrom-Json
                { $jws.payload   | ConvertFrom-Base64Url }              | Should -Not -Throw
                { $jws.protected | ConvertFrom-Base64Url }              | Should -Not -Throw
                { $jws.signature | ConvertFrom-Base64Url -AsByteArray } | Should -Not -Throw

                $payload = $jws.payload | ConvertFrom-Base64Url
                { $payload | ConvertFrom-Json } | Should -Not -Throw
                $payload | Should -BeExactly $origPayload

                $protected = $jws.protected | ConvertFrom-Base64Url
                { $protected | ConvertFrom-Json } | Should -Not -Throw

                $header = $protected | ConvertFrom-Json
                $header.alg   | Should -BeExactly $origHeader.alg
                $header.nonce | Should -BeExactly $origHeader.nonce
                $header.url   | Should -BeExactly $origHeader.url
                ($header.jwk | ConvertTo-Json -Compress) | Should -BeExactly ($origHeader.jwk | ConvertTo-Json -Compress)

                # verify the signature
                $sigBytes = $jws.signature | ConvertFrom-Base64Url -AsByteArray
                $dataBytes = [Text.Encoding]::ASCII.GetBytes("$($jws.protected).$($jws.payload)")
                $HashAlgo = [Security.Cryptography.HashAlgorithmName]::SHA256
                $pubKey = ConvertFrom-Jwk ($header.jwk | ConvertTo-Json)
                $pubKey.VerifyData($dataBytes,$sigBytes,$HashAlgo) | Should -BeTrue
            }
        }
    }

    Context "HMAC256" {
        It "Creates Valid JWS" {
            InModuleScope Posh-ACME {

                $hmac = [Security.Cryptography.HMACSHA256]::new((1..64))
                $origHeader = [ordered]@{
                    alg = 'HS256'
                    kid = 'xxxxxxxxxxxx'
                    url = 'https://example.com'
                }
                $origPayload = '{"mykey":"myvalue"}'

                $result = New-Jws $hmac $origHeader $origPayload
                { $result | ConvertFrom-Json } | Should -Not -Throw

                $jws = $result | ConvertFrom-Json
                { $jws.payload | ConvertFrom-Base64Url } | Should -Not -Throw
                { $jws.protected | ConvertFrom-Base64Url } | Should -Not -Throw
                { $jws.signature | ConvertFrom-Base64Url -AsByteArray } | Should -Not -Throw

                $payload = $jws.payload | ConvertFrom-Base64Url
                { $payload | ConvertFrom-Json } | Should -Not -Throw

                $protected = $jws.protected | ConvertFrom-Base64Url
                { $protected | ConvertFrom-Json } | Should -Not -Throw

                $header = $protected | ConvertFrom-Json
                $header.alg | Should -BeExactly $origHeader.alg
                $header.kid | Should -BeExactly $origHeader.kid
                $header.url | Should -BeExactly $origHeader.url

                $jws.signature | Should -BeExactly '9XcxZ0lM4bMYmOo_efT8t4t1zg-tjktyUDHzVxTMmTs'
            }
        }
    }

}
