# Changing Key Types and Sizes

Posh-ACME uses separate private keys for your ACME account and for each certificate. This guide explains how to inspect and change both without creating a new account or losing the names on an existing certificate.

## Why change keys?

In its December 3, 2026 [cryptographic algorithm plans and recommendations](https://letsencrypt.org/2026/12/03/crypto-algorithms), Let's Encrypt recommends that ACME clients default to **P-384** for ECDSA end-entity certificates and **RSA 3072** for RSA end-entity certificates. The recommendations are based on recent industry news that existing classical encryption types may have newly discovered flaws which make them weaker than previously known.

## Key types and defaults

| Key         | Purpose                                | Current default | Parameter                                                                                       |
| ---         | ---                                    | ---             | ---                                                                                             |     
| Account     | Authenticates ACME requests to the CA  | `ec-384`        | `-KeyLength` on `New-PAAccount` and `Set-PAAccount`; `-AccountKeyLength` on `New-PACertificate` |
| Certificate | Identifies your service to its clients | `3072` (RSA)    | `-CertKeyLength` on `New-PACertificate`; `-KeyLength` on `New-PAOrder`                          |

These are the current module defaults. You may also override the module defaults at the server or account level:

```powershell
# override the account key default for the current server
Set-PAServer -AccountKeyLength '4096'

# override the certificate key default for the current server
Set-PAServer -CertKeyLength 'ec-384'

# override the certificate key default for the current account only
Set-PAAccount -CertKeyLength 'ec-384'

# unset previous overrides
Set-PAServer -AccountKeyLength $null -CertKeyLength $null
Set-PAAccount -CertKeyLength $null
```

Use the overrides or key type explicitly in your commands when you need predictable behavior across versions. When the defaults change, it will not automatically upgrade any existing account or certificate keys.

Posh-ACME accepts `ec-256`, `ec-384`, and `ec-521` for EC curves, and RSA sizes `2048`, `3072`, and `4096`. The CA may accept a smaller subset; for example, [Let's Encrypt supports](https://letsencrypt.org/docs/integration-guide/#supported-key-algorithms) P-256 and P-384 and RSA 2048, 3072, and 4096. Check your CA's current policy and test compatibility with your applications and clients before deploying.

For account keys, Posh-ACME also accepts `ml-dsa-44`, `ml-dsa-65`, and `ml-dsa-87` when the ACME server supports the corresponding ML-DSA algorithm. ML-DSA certificate keys are not currently supported.

## Find your current keys

Run these commands under the same OS user and Posh-ACME configuration used for issuance and renewal. Select the appropriate ACME server first, then inspect its accounts:

```powershell
Get-PAServer
Get-PAAccount -List | Select-Object id,status,KeyLength
```

If needed, select the server with `Set-PAServer -Name 'SERVER_NAME'` and select an account using its ID from the list:

```powershell
Set-PAAccount -ID 'ACCOUNT_ID'
Get-PAOrder -List | Select-Object Name, MainDomain, SANs, KeyLength, CertExpires
```

Orders belong to an account, and accounts belong to a server. Repeat for each server and account you manage.

## Change an existing account key

Select the correct server and account, then perform an ACME key rollover:

```powershell
Set-PAAccount -ID 'ACCOUNT_ID'
Set-PAAccount -KeyRollover -KeyLength 'ec-384'
Get-PAAccount
```

You may also perform a key rollover on many accounts at once like this:

```powershell
Get-PAAccount -List -Refresh | ?{ $_.status -eq 'valid' } | Set-PAAccount -KeyRollover -KeyLength 'ec-384'
```

If you have additional devices using the same ACME account, you'll need to update their copy of the account key as well. The easiest way to do that is to copy `acct.json` from the rolled account folder `(Get-PAAccount).Folder` and overwrite the same file on the other devices.

!!! note
    Account key rollovers do not change or invalidate any existing certificates. They only change how the communication between Posh-ACME and the CA is authenticated.

!!! warning
    If you use pre-published `dns-persist-01` records, update them for the new account key as described in [Using Persistent DNS Challenges](Using-Persistent-DNS-Challenges.md). Otherwise, future renewal validations may fail.

!!! warning
    If you make backups of your Posh-ACME configuration, make a new backup soon after a key rollover. Once the CA accepts the rollover, the account key in the old backups will be rejected.

Unfortunately, not all CA ACME implementations support key rollover functionality. Notable free CAs that don't work are ZeroSSL and SSL.com. In those cases, your only option is to create a new account with the desired key type/size and re-create any certs you need under the new account.

    
## Replace an existing certificate key

Select the correct server and account, then find the order. The following example preserves everything about the previous certificate while requesting a new P-384 certificate:

```powershell
$order = Get-PAOrder -Name 'ORDER_NAME'
if (-not $order) { throw 'Order not found in the current account.' }
$names = @($order.MainDomain) + @($order.SANs)
New-PACertificate -Name $order.Name -Domain $names -CertKeyLength 'ec-384'
```

Use `'3072'` for RSA 3072 instead if appropriate. When the specified type or size differs from the existing order, Posh-ACME creates a new order and a new private key, even outside the normal renewal window. Existing order settings and saved plugin arguments are reused where applicable, but validation may be required again. Manual validation requires interaction, and CA rate limits still apply. Review custom automation and test against your CA's staging service where possible.

Once issuance succeeds, inspect the result:

```powershell
Get-PAOrder -Name 'ORDER_NAME'
Get-PACertificate -Name 'ORDER_NAME'
```

The order's new key type is used by subsequent `Submit-Renewal` calls.

!!! warning
    Issuance updates files in the Posh-ACME order folder and may back up the old files there. Protect those backups as private-key material. Deploy the new certificate **and matching private key** to every server or appliance, update bindings and reload services as needed, and verify what clients actually receive. `-Install` imports into the Windows certificate store; it does not necessarily update application bindings. Keep the old deployment available until the replacement is verified.

If an order was created using an external CSR, its key is controlled by the system that generated the CSR. Generate a new key and CSR there, then submit that CSR with `New-PACertificate -CSRPath ... -Name 'ORDER_NAME'`.
