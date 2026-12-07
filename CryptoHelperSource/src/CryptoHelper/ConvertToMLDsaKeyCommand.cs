using System.Collections;
using System.Management.Automation;

namespace CryptoHelper;

[Cmdlet(VerbsData.ConvertTo, "MLDsaKey")]
[OutputType(typeof(IDictionary))]
public sealed class ConvertToMLDsaKeyCommand : PSCmdlet
{
    [Parameter(Mandatory = true, Position = 0, ValueFromPipeline = true)]
    public IDictionary Jwk { get; set; } = new Hashtable();

    [Parameter]
    public SwitchParameter PublicOnly { get; set; }

    protected override void ProcessRecord()
    {
        WriteObject(MLDsaKey.Normalize(Jwk, PublicOnly));
    }
}
