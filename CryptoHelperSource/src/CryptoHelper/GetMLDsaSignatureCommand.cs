using System;
using System.Collections;
using System.Management.Automation;
using Org.BouncyCastle.Crypto.Parameters;
using Org.BouncyCastle.Crypto.Signers;

namespace CryptoHelper;

[Cmdlet(VerbsCommon.Get, "MLDsaSignature")]
[OutputType(typeof(byte[]))]
public sealed class GetMLDsaSignatureCommand : PSCmdlet
{
    [Parameter(Mandatory = true)]
    public IDictionary Jwk { get; set; } = new Hashtable();

    [Parameter(Mandatory = true)]
    [AllowEmptyCollection]
    public byte[] Data { get; set; } = Array.Empty<byte>();

    protected override void ProcessRecord()
    {
        MLDsaPrivateKeyParameters key = MLDsaKey.GetPrivateKey(Jwk);
        var signer = new MLDsaSigner(key.Parameters, deterministic: false);
        signer.Init(true, key);
        signer.BlockUpdate(Data, 0, Data.Length);
        WriteObject(signer.GenerateSignature(), false);
    }
}
