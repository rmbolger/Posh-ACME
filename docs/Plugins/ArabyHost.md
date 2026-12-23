---
title: ArabyHost
---

# How To Use the ArabyHost DNS Plugin

This plugin works against [ArabyHost](https://arabyhost.com/en/domain-reseller/), a domain and hosting provider in Egypt. It uses the [domain API](https://arabyhost.com/en/domain-reseller/docs/), so it is for domains registered through that API which keep their DNS records at ArabyHost. A domain that uses other nameservers is answered with a `dns_not_active` error and nothing on it is changed.

## Setup

- Open **Domain API** in the [ArabyHost panel](https://panel.arabyhost.com/) and create a key. It starts with `ahdp_` and is shown only once.
- It is recommended to hold the key to the address of the machine that runs Posh-ACME. The key can also order and renew domains from the account's prepaid balance, so keep it as safe as a password.

## Using the Plugin

The API key is passed as a SecureString in the `ArabyHostKey` parameter.

```powershell
$pArgs = @{
    ArabyHostKey = (Read-Host 'ArabyHost API Key' -AsSecureString)
}
New-PACertificate example.com -Plugin ArabyHost -PluginArgs $pArgs -DnsSleep 900
```

!!! note
    Most changes reach the nameservers within a few minutes, but some take about 10. That is why the example waits 15 minutes with `-DnsSleep` instead of the default 2.
