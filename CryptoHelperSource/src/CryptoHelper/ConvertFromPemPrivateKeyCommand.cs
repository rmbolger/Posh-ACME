using System;
using System.Collections;
using System.IO;
using System.Management.Automation;
using System.Security.Cryptography;
using Org.BouncyCastle.Asn1.Nist;
using Org.BouncyCastle.Asn1.Pkcs;
using Org.BouncyCastle.Asn1.Sec;
using Org.BouncyCastle.Asn1.X509;
using Org.BouncyCastle.Asn1.X9;
using Org.BouncyCastle.Crypto.Parameters;
using Org.BouncyCastle.Math.EC.Multiplier;
using Org.BouncyCastle.Security;
using Org.BouncyCastle.Utilities.IO.Pem;

namespace CryptoHelper;

[Cmdlet(VerbsData.ConvertFrom, "PemPrivateKey")]
[OutputType(typeof(AsymmetricAlgorithm), typeof(IDictionary))]
public sealed class ConvertFromPemPrivateKeyCommand : PSCmdlet
{
    [Parameter(Mandatory = true, Position = 0, ValueFromPipeline = true)]
    public string Pem { get; set; } = string.Empty;

    protected override void ProcessRecord()
    {
        // PemReader will parse the PKCS#8 (RSA, EC, ML-DSA), PKCS#1 (RSA),
        // and SEC1 (EC) private keys that we want to support.
        using var reader = new PemReader(new StringReader(Pem));
        PemObject? pem = reader.ReadPemObject();
        if (pem is null)
            throw new ArgumentException("The PEM input must contain a supported RSA, EC, or ML-DSA private key.", nameof(Pem));

        // Reject encrypted keys
        foreach (PemHeader header in pem.Headers)
        {
            if (header.Name == "Proc-Type" && header.Value == "4,ENCRYPTED")
                throw new ArgumentException("Encrypted PEM private keys are not supported.", nameof(Pem));
        }

        PrivateKeyInfo info;
        if (pem.Type == "PRIVATE KEY")
        {
            // Check for ML-DSA keys by their OID
            info = PrivateKeyInfo.GetInstance(pem.Content);
            var oid = info.PrivateKeyAlgorithm.Algorithm;
            if (oid.Equals(NistObjectIdentifiers.id_ml_dsa_44) ||
                oid.Equals(NistObjectIdentifiers.id_ml_dsa_65) ||
                oid.Equals(NistObjectIdentifiers.id_ml_dsa_87))
            {
                // Return the JWK dictionary representation of the key
                WriteObject(MLDsaKey.FromPrivateKeyInfo(info));
                return;
            }
        }
        else if (pem.Type == "RSA PRIVATE KEY")
        {
            // Prepare the RSA key info for the PrivateKeyFactory
            var rsa = RsaPrivateKeyStructure.GetInstance(pem.Content);
            info = new PrivateKeyInfo(new AlgorithmIdentifier(PkcsObjectIdentifiers.RsaEncryption), rsa);
        }
        else if (pem.Type == "EC PRIVATE KEY")
        {
            // Prepare the EC key info for the PrivateKeyFactory
            var ec = ECPrivateKeyStructure.GetInstance(pem.Content);
            var algorithm = new AlgorithmIdentifier(X9ObjectIdentifiers.IdECPublicKey, ec.Parameters);
            if (ec.PublicKey is not null)
            {
                // Match the OpenSSL PEM reader's validation of a supplied public point.
                PublicKeyFactory.CreateKey(new SubjectPublicKeyInfo(algorithm, ec.PublicKey));
            }
            info = new PrivateKeyInfo(algorithm, ec);
        }
        else
        {
            throw new ArgumentException("The PEM input must contain a supported RSA, EC, or ML-DSA private key.", nameof(Pem));
        }

        // Create and return .NET native RSA/EC key objects
        AsymmetricAlgorithm key = PrivateKeyFactory.CreateKey(info) switch
        {
            RsaPrivateCrtKeyParameters rsaPrivate => ConvertRsa(rsaPrivate),
            ECPrivateKeyParameters ecPrivate => ConvertEc(ecPrivate),
            _ => throw new ArgumentException("The PEM input must contain a supported RSA, EC, or ML-DSA private key.", nameof(Pem))
        };

        WriteObject(key);
    }

    private static RSA ConvertRsa(RsaPrivateCrtKeyParameters privateKey)
    {
        RSA rsa = RSA.Create();
        // RSAParameters requires D to be the same length as Modulus and the rest of the
        // private params to be half that length. But like the EC D value, calling
        // ToByteArrayUnsigned() on the BouncyCastle values drops any leading zero bytes
        // which makes ImportParameters throw "Bad Data". BouncyCastle's own converter
        // takes care of the padding for us.
        rsa.ImportParameters(DotNetUtilities.ToRSAParameters(privateKey));
        return rsa;
    }

    private static ECDsa ConvertEc(ECPrivateKeyParameters privateKey)
    {
        var multiplier = new FixedPointCombMultiplier();
        var publicPoint = multiplier.Multiply(privateKey.Parameters.G, privateKey.D).Normalize();
        byte[] x = publicPoint.AffineXCoord.GetEncoded();
        byte[] y = publicPoint.AffineYCoord.GetEncoded();
        byte[] d = privateKey.D.ToByteArrayUnsigned();
        if (d.Length > x.Length)
        {
            throw new ArgumentException("The EC private key has an invalid scalar length.", nameof(privateKey));
        }

        // For named curves (which is all we're currently using), D must have the same
        // length as X/Y params. But D doesn't have a GetEncoded() method which takes care
        // of padding the byte array like X/Y. So we must ensure the correct padding manually.
        byte[] paddedD = new byte[x.Length];
        Buffer.BlockCopy(d, 0, paddedD, paddedD.Length - d.Length, d.Length);

        var parameters = new ECParameters
        {
            Q = new ECPoint { X = x, Y = y },
            D = paddedD,
            Curve = GetCurve(privateKey.Parameters.Curve.FieldSize)
        };

        ECDsa ecdsa = ECDsa.Create();
        ecdsa.ImportParameters(parameters);
        return ecdsa;
    }

    private static ECCurve GetCurve(int fieldSize)
    {
        return fieldSize switch
        {
            256 => ECCurve.NamedCurves.nistP256,
            384 => ECCurve.NamedCurves.nistP384,
            521 => ECCurve.NamedCurves.nistP521,
            _ => throw new ArgumentException($"Unsupported curve field size: {fieldSize}", nameof(fieldSize))
        };
    }
}
