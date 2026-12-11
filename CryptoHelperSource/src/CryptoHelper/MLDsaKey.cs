using System;
using System.Collections;
using System.Collections.Specialized;
using Org.BouncyCastle.Asn1.Pkcs;
using Org.BouncyCastle.Crypto.Parameters;
using Org.BouncyCastle.Security;
using Org.BouncyCastle.Utilities;

namespace CryptoHelper;

internal static class MLDsaKey
{
    internal static MLDsaParameters GetParameters(string algorithm) => algorithm switch
    {
        "ML-DSA-44" => MLDsaParameters.ml_dsa_44,
        "ML-DSA-65" => MLDsaParameters.ml_dsa_65,
        "ML-DSA-87" => MLDsaParameters.ml_dsa_87,
        _ => throw new ArgumentException($"Unsupported ML-DSA algorithm: {algorithm}")
    };

    internal static IDictionary FromPrivateKey(MLDsaPrivateKeyParameters key)
    {
        byte[] seed = key.GetSeed()
            ?? throw new ArgumentException("ML-DSA private key must contain the 32-byte seed; expanded-only keys are not supported.");
        return CreateJwk(key.Parameters.Name, key.GetPublicKeyEncoded(), seed);
    }

    internal static IDictionary FromPrivateKeyInfo(PrivateKeyInfo info)
        => FromPrivateKey(ReadPrivateKeyInfo(info));

    internal static MLDsaPrivateKeyParameters ReadPrivateKeyInfo(PrivateKeyInfo info)
    {
        if (info.PrivateKeyAlgorithm.Parameters is not null)
            throw new ArgumentException("ML-DSA private key algorithm parameters must be absent.");

        var key = (MLDsaPrivateKeyParameters)PrivateKeyFactory.CreateKey(info);
        if (key.GetSeed() is null)
            throw new ArgumentException("ML-DSA private key must contain the 32-byte seed; expanded-only keys are not supported.");
        if (info.HasPublicKey && !Arrays.FixedTimeEquals(info.PublicKey.GetOctets(), key.GetPublicKeyEncoded()))
            throw new ArgumentException("ML-DSA private key contains a mismatched public key.");
        return key;
    }

    internal static IDictionary CreateJwk(string algorithm, byte[] publicKey, byte[]? seed)
    {
        var jwk = new OrderedDictionary
        {
            { "alg", algorithm },
            { "kty", "AKP" }
        };
        if (seed is not null)
            jwk.Add("priv", CryptoEncoding.ToBase64Url(seed));
        jwk.Add("pub", CryptoEncoding.ToBase64Url(publicKey));
        return jwk;
    }

    internal static IDictionary Normalize(IDictionary jwk, bool publicOnly)
    {
        if (GetRequiredString(jwk, "kty") != "AKP")
            throw new ArgumentException("Invalid ML-DSA JWK: 'kty' must be 'AKP'.");

        string algorithm = GetRequiredString(jwk, "alg");
        MLDsaParameters parameters = GetParameters(algorithm);
        byte[] publicKey = Decode(jwk, "pub");
        int expectedLength = algorithm switch
        {
            "ML-DSA-44" => 1312,
            "ML-DSA-65" => 1952,
            _ => 2592
        };
        if (publicKey.Length != expectedLength)
            throw new ArgumentException($"Invalid ML-DSA JWK public key length for {algorithm}.");

        byte[]? seed = null;
        if (jwk.Contains("priv"))
        {
            seed = Decode(jwk, "priv");
            if (seed.Length != 32)
                throw new ArgumentException("Invalid ML-DSA JWK: 'priv' must be a 32-byte seed.");
            var key = MLDsaPrivateKeyParameters.FromSeed(parameters, seed);
            if (!Arrays.FixedTimeEquals(publicKey, key.GetPublicKeyEncoded()))
                throw new ArgumentException("Invalid ML-DSA JWK: public key does not match the private seed.");
        }

        return CreateJwk(algorithm, publicKey, publicOnly ? null : seed);
    }

    internal static MLDsaPrivateKeyParameters GetPrivateKey(IDictionary jwk)
    {
        IDictionary normalized = Normalize(jwk, false);
        if (!normalized.Contains("priv"))
            throw new ArgumentException("ML-DSA signing or export requires a private seed.");
        return MLDsaPrivateKeyParameters.FromSeed(
            GetParameters((string)normalized["alg"]!), Decode(normalized, "priv"));
    }

    private static string GetRequiredString(IDictionary jwk, string name)
    {
        if (!jwk.Contains(name) || jwk[name] is not string value || string.IsNullOrEmpty(value))
            throw new ArgumentException($"Invalid ML-DSA JWK: missing or invalid '{name}'.");
        return value;
    }

    private static byte[] Decode(IDictionary jwk, string name)
    {
        string value = GetRequiredString(jwk, name);
        foreach (char c in value)
        {
            if (!((c >= 'A' && c <= 'Z') || (c >= 'a' && c <= 'z') ||
                (c >= '0' && c <= '9') || c == '-' || c == '_'))
                throw new ArgumentException($"Invalid base64url encoding for ML-DSA JWK '{name}'.");
        }
        byte[] decoded = CryptoEncoding.FromBase64Url(value);
        if (CryptoEncoding.ToBase64Url(decoded) != value)
            throw new ArgumentException($"Invalid base64url encoding for ML-DSA JWK '{name}'.");
        return decoded;
    }
}
