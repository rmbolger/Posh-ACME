---
title: Dreamhost
---

# How To Use the Dreamhost DNS Plugin

This plugin works against the [Dreamhost](https://www.dreamhost.com/) [v1 API](https://developers.dreamhost.com/). It is assumed that you already have web hosting through Dreamhost and are using Dreamhost to manage DNS for your domain(s).

!!! warning
    The legacy DreamHost API is deprecated and its API keys do not work with the new API. If you previously used this plugin, you must create a new API key as described below.

## Setup

We need to generate the API key that will be used to update DNS records. Open the [API Keys dashboard](https://panel.dreamhost.com/?tree=api.dashboard) page, and generate a new API key with `dns:read` and `dns:write` permissions. It is recommended to name this API key something memorable like "Posh-ACME". Take note of your new API key.

## Using the Plugin

You will use the previously generated API key with the `DreamhostApiKeySecure` SecureString parameter.

!!! warning
    The `DreamhostApiKey` parameter is deprecated and will be removed in the next major module version. If you are using it, please migrate to the Secure parameter set.

```powershell
$pArgs = @{
    DreamhostApiKeySecure = (Read-Host 'Key' -AsSecureString)
}
New-PACertificate example.com -Plugin Dreamhost -PluginArgs $pArgs
```
