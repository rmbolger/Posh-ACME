using System;
using System.Collections;
using System.Management.Automation;
using System.Security.Cryptography;
using Org.BouncyCastle.Crypto.Parameters;

namespace CryptoHelper;

[Cmdlet(VerbsCommon.New, "MLDsaKey")]
[OutputType(typeof(IDictionary))]
public sealed class NewMLDsaKeyCommand : PSCmdlet
{
    [Parameter(Mandatory = true, Position = 0)]
    public string Algorithm { get; set; } = string.Empty;

    [Parameter]
    public byte[]? Seed { get; set; }

    protected override void ProcessRecord()
    {
        MLDsaParameters parameters = MLDsaKey.GetParameters(Algorithm);
        byte[] seed = Seed is null ? new byte[32] : (byte[])Seed.Clone();
        if (Seed is null)
        {
            using var random = RandomNumberGenerator.Create();
            random.GetBytes(seed);
        }
        var key = MLDsaPrivateKeyParameters.FromSeed(parameters, seed);
        WriteObject(MLDsaKey.FromPrivateKey(key));
    }
}
