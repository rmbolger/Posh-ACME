---
title: CloudFloorDNS
---

# How To Use the CloudFloorDNS DNS Plugin

This plugin works against the [CloudFloorDNS](https://www.cloudfloordns.com) provider. It is assumed that you have already setup an account and created the DNS zone(s) you will be working against. Zones can reside in either the legacy Zone 1 (Static Cloud/Web DNS) or the newer Zone 2 Web DNS area.

## Setup

You will need to have support enable API access for your account if it hasn't been set up already. When enabled, there should be an API section on the "My Account" page in your control panel. Once enabled, create an API user by doing the following:

- Go to [Add API Users](https://panel.cloudfloordns.com/api-add-users.php)
- Enter a username and click `Add User`
- In the Active Users list, click `Generate Key`
- Copy the token value displayed in red under "Save this locally now!". It is not retrievable after leaving this page.

## Using the Plugin

The API username and token value are used with the `CFDnsCredential` PSCredential parameter with the token as the password.

```powershell
$pArgs = @{
    CFDnsCredential = (Get-Credential)
}
New-PACertificate example.com -Plugin CloudFloorDNS -PluginArgs $pArgs
```
