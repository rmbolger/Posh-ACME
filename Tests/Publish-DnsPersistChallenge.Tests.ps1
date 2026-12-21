Describe "Publish-DnsPersistChallenge" {

    BeforeAll {
        $env:POSHACME_HOME = 'TestDrive:\'
        Import-Module (Join-Path $PSScriptRoot '..\Posh-ACME\Posh-ACME.psd1') -Force
        Get-ChildItem "$PSScriptRoot\TestFiles\ConfigRoot\" | Copy-Item -Dest 'TestDrive:\' -Recurse
        InModuleScope Posh-ACME { Import-PAConfig -NoRefresh }

        $unicodeDomain = [string]::Concat('b', [char]0x00FC, 'cher.de.')
        $account = Get-PAAccount -ID acct1
        $pluginArgs = @{ ManualNonInteractive = $true }
    }

    It "Uses the A-label for an account object's record owner and hash" {
        $expectedDigest = (Get-DnsPersistAccountDigest -Domain 'xn--bcher-kva.de' -Account $account).AccountDigest
        $output = Publish-DnsPersistChallenge -Domain 'xn--bcher-kva.de.' -Account $account `
            -IssuerDomainName 'authority.example' -Plugin Manual -PluginArgs $pluginArgs 6>&1 | Out-String

        ($output -replace '\s+', '') | Should -Match ([regex]::Escape("_validation-persist.xn--bcher-kva.de->`"authority.example;accountdigest=$expectedDigest`""))
    }

    It "Uses the ip-validation label and reverse zone for IP identifiers" {
        $expectedDigest = (Get-DnsPersistAccountDigest -Domain '1.2.0.192.in-addr.arpa' -Account $account).AccountDigest
        $output = Publish-DnsPersistChallenge -Domain '192.0.2.1' -Account $account `
            -IssuerDomainName 'authority.example' -Plugin Manual -PluginArgs $pluginArgs 6>&1 | Out-String

        ($output -replace '\s+', '') | Should -Match ([regex]::Escape("_ip-validation-persist.1.2.0.192.in-addr.arpa->`"authority.example;accountdigest=$expectedDigest`""))
    }

    It "Omits the wildcard policy for IP identifiers" {
        $output = Publish-DnsPersistChallenge -Domain '192.0.2.1' -Account $account `
            -IssuerDomainName 'authority.example' -Plugin Manual -PluginArgs $pluginArgs -AllowWildcard 6>&1 | Out-String

        ($output -replace '\s+', '') | Should -Match '_ip-validation-persist\.1\.2\.0\.192\.in-addr\.arpa->"authority\.example;accountdigest=[^";]+"'
        ($output -replace '\s+', '') | Should -Not -Match 'policy=wildcard'
    }

    It "Uses the A-label for explicit account details and wildcard policy" {
        $accountUri = 'https://ca.example/acct/123'
        $thumbprint = 'NzbLsXh8uDCcd-6MNwXF4W_7noWXFZAfHkxZsRGC9Xs'
        $expectedDigest = Get-DnsPersistAccountDigest -Domain 'xn--bcher-kva.de' -AccountUri $accountUri `
            -KeyThumbprint $thumbprint
        $expectedDigest = $expectedDigest.AccountDigest
        $output = Publish-DnsPersistChallenge -Domain '*.xn--bcher-kva.de.' -AccountUri $accountUri `
            -KeyThumbprint $thumbprint -IssuerDomainName 'authority.example' `
            -Plugin Manual -PluginArgs $pluginArgs 6>&1 | Out-String

        ($output -replace '\s+', '') | Should -Match ([regex]::Escape("_validation-persist.xn--bcher-kva.de->`"authority.example;accountdigest=$expectedDigest;policy=wildcard`""))
    }

    It "Normalizes an advanced record owner without changing its supplied account digest" {
        $digest = 'sha-256/external'
        $output = Publish-DnsPersistChallenge -Domain 'xn--bcher-kva.de.' -AccountDigest $digest `
            -IssuerDomainName 'authority.example' -Plugin Manual -PluginArgs $pluginArgs 6>&1 | Out-String

        ($output -replace '\s+', '') | Should -Match ([regex]::Escape("_validation-persist.xn--bcher-kva.de->`"authority.example;accountdigest=$digest`""))
    }

    It "Uses accounturi on the wire when LegacyWireFormat is specified" {
        $output = Publish-DnsPersistChallenge -Domain 'example.com' -AccountDigest 'https://ca.example/acct/123' `
            -LegacyWireFormat -IssuerDomainName 'authority.example' -Plugin Manual -PluginArgs $pluginArgs 6>&1 | Out-String

        ($output -replace '\s+', '') | Should -Match '_validation-persist\.example\.com->"authority\.example;accounturi=https://ca\.example/acct/123"'
    }

    It "Normalizes order authorization names before publishing" {
        Mock -ModuleName Posh-ACME Get-PAAuthorization {
            [pscustomobject]@{
                fqdn = 'xn--bcher-kva.de.'
                challenges = @([pscustomobject]@{ type = 'dns-persist-01'; issuerDomainNames = @('authority.example') })
            }
        }
        $order = [pscustomobject]@{ PSTypeName = 'PoshACME.PAOrder'; Plugin = @('Manual'); authorizations = @('https://ca.example/authz/1') }
        $expectedDigest = (Get-DnsPersistAccountDigest -Domain 'xn--bcher-kva.de').AccountDigest
        $output = Publish-DnsPersistChallenge -Order $order `
            -Plugin Manual -PluginArgs $pluginArgs 6>&1 | Out-String

        ($output -replace '\s+', '') | Should -Match ([regex]::Escape("_validation-persist.xn--bcher-kva.de->`"authority.example;accountdigest=$expectedDigest`""))
    }

    It "Rejects Unicode domain names instead of converting them" {
        { Publish-DnsPersistChallenge -Domain $unicodeDomain -AccountDigest 'sha-256/external' `
            -IssuerDomainName 'authority.example' -Plugin Manual -PluginArgs $pluginArgs 6>&1 } | Should -Throw '*incompatible characters*'
    }

    It "Rejects a domain with more than one trailing dot" {
        { Publish-DnsPersistChallenge -Domain 'example.com..' -AccountDigest 'sha-256/external' `
            -IssuerDomainName 'authority.example' -Plugin Manual -PluginArgs $pluginArgs 6>&1 } | Should -Throw '*trailing dot*'
    }

    It "Publishes normalized owners with a shared opt-out hash from the helper" {
        $records = @('example.com','*.other.example.com') | Get-DnsPersistAccountDigest `
            -Account $account -NoDomainCorrelationMitigation
        $output = $records | Publish-DnsPersistChallenge -IssuerDomainName 'authority.example' `
            -Plugin Manual -PluginArgs $pluginArgs 6>&1 | Out-String

        $compact = $output -replace '\s+', ''
        $uri = $records[0].AccountDigest
        $compact | Should -Match ([regex]::Escape("_validation-persist.example.com->`"authority.example;accountdigest=$uri`""))
        $compact | Should -Match ([regex]::Escape("_validation-persist.other.example.com->`"authority.example;accountdigest=$uri;policy=wildcard`""))
    }

    It "Skips wildcard order auths with NoAutoWildcard while publishing other auths" {
        Mock -ModuleName Posh-ACME Get-PAAuthorization {
            @('*.example.com','www.example.com') | ForEach-Object {
                [pscustomobject]@{
                    fqdn = $_
                    challenges = @([pscustomobject]@{ type = 'dns-persist-01'; issuerDomainNames = @('authority.example') })
                }
            }
        }
        $order = [pscustomobject]@{ PSTypeName = 'PoshACME.PAOrder'; Plugin = @('Manual'); authorizations = @('https://ca.example/authz/1') }
        $output = Publish-DnsPersistChallenge -Order $order `
            -Plugin Manual -PluginArgs $pluginArgs -NoAutoWildcard 3>&1 6>&1 | Out-String

        $output | Should -Match 'Skipping \*\.example\.com'
        $output | Should -Match '_validation-persist\.www\.example\.com ->'
        $output | Should -Not -Match '_validation-persist\.example\.com ->'
    }

    It "Automatically adds wildcard policy for wildcard order auths" {
        Mock -ModuleName Posh-ACME Get-PAAuthorization {
            [pscustomobject]@{
                fqdn = '*.example.com'
                challenges = @([pscustomobject]@{ type = 'dns-persist-01'; issuerDomainNames = @('authority.example') })
            }
        }
        $order = [pscustomobject]@{ PSTypeName = 'PoshACME.PAOrder'; Plugin = @('Manual'); authorizations = @('https://ca.example/authz/1') }
        $output = Publish-DnsPersistChallenge -Order $order `
            -Plugin Manual -PluginArgs $pluginArgs 6>&1 | Out-String

        ($output -replace '\s+', '') | Should -Match '_validation-persist\.example\.com->"authority\.example;accountdigest=[^";]+;policy=wildcard"'
    }

    It "Publishes a wildcard order auth when AllowWildcard overrides NoAutoWildcard" {
        Mock -ModuleName Posh-ACME Get-PAAuthorization {
            [pscustomobject]@{
                fqdn = '*.example.com'
                challenges = @([pscustomobject]@{ type = 'dns-persist-01'; issuerDomainNames = @('authority.example') })
            }
        }
        $order = [pscustomobject]@{ PSTypeName = 'PoshACME.PAOrder'; Plugin = @('Manual'); authorizations = @('https://ca.example/authz/1') }
        $output = Publish-DnsPersistChallenge -Order $order `
            -Plugin Manual -PluginArgs $pluginArgs -NoAutoWildcard -AllowWildcard 6>&1 | Out-String

        $output | Should -Match '_validation-persist\.example\.com ->'
        $output | Should -Match 'policy=wildcard'
    }

    It "Keeps separate records for different issuers at the same owner" {
        Mock -ModuleName Posh-ACME Get-PAAuthorization {
            @('authority.example','other.example') | ForEach-Object {
                [pscustomobject]@{
                    fqdn = 'example.com'
                    challenges = @([pscustomobject]@{ type = 'dns-persist-01'; issuerDomainNames = @($_) })
                }
            }
        }
        $order = [pscustomobject]@{ PSTypeName = 'PoshACME.PAOrder'; Plugin = @('Manual'); authorizations = @('https://ca.example/authz/1') }
        $output = Publish-DnsPersistChallenge -Order $order `
            -Plugin Manual -PluginArgs $pluginArgs 6>&1 | Out-String

        ([regex]::Matches($output, '_validation-persist\.example\.com ->')).Count | Should -Be 2
        $compact = $output -replace '\s+', ''
        $compact | Should -Match 'authority\.example;accountdigest='
        $compact | Should -Match 'other\.example;accountdigest='
    }

    It "Uses directory metadata for pre-provisioning defaults" {
        Mock -ModuleName Posh-ACME Get-PAServer {
            [pscustomobject]@{ meta = [pscustomobject]@{ issuerDomainNames = @('z.example','a.example') } }
        }
        $output = Publish-DnsPersistChallenge -Domain 'example.com' -AccountUri 'https://ca.example/acct/123' `
            -KeyThumbprint 'NzbLsXh8uDCcd-6MNwXF4W_7noWXFZAfHkxZsRGC9Xs' `
            -Plugin Manual -PluginArgs $pluginArgs 6>&1 | Out-String

        ($output -replace '\s+', '') | Should -Match '_validation-persist\.example\.com->"a\.example;accountdigest=sha-256/'
    }

    It "Rejects missing directory metadata before publishing" {
        Mock -ModuleName Posh-ACME Get-PAServer { [pscustomobject]@{ meta = [pscustomobject]@{} } }
        $details = @{
            Domain = 'example.com'
            AccountUri = 'https://ca.example/acct/123'
            KeyThumbprint = 'NzbLsXh8uDCcd-6MNwXF4W_7noWXFZAfHkxZsRGC9Xs'
            Plugin = 'Manual'
            PluginArgs = $pluginArgs
        }

        { Publish-DnsPersistChallenge @details } | Should -Throw '*IssuerDomainName*'
        $details.IssuerDomainName = 'authority.example'
        { Publish-DnsPersistChallenge @details 6>&1 | Out-Null } | Should -Not -Throw
    }

    It "Skips order auths with missing challenges or issuer names" {
        Mock -ModuleName Posh-ACME Get-PAAuthorization {
            @(
                [pscustomobject]@{ fqdn = 'missing.example.com'; challenges = @() }
                [pscustomobject]@{ fqdn = 'bad.example.com'; challenges = @([pscustomobject]@{ type = 'dns-persist-01'; issuerDomainNames = @() }) }
            )
        }
        $order = [pscustomobject]@{ PSTypeName = 'PoshACME.PAOrder'; Plugin = @('Manual'); authorizations = @('https://ca.example/authz/1') }
        $output = Publish-DnsPersistChallenge -Order $order `
            -Plugin Manual -PluginArgs $pluginArgs 3>&1 6>&1 | Out-String

        $output | Should -Match 'contains no dns-persist-01 challenge'
        $output | Should -Match 'Unable to determine issuer domain name'
        $output | Should -Not -Match '_validation-persist\.'
    }

    It "Queues exact TXT values for one plugin save with a shared expiration" {
        $digest = 'sha-256/external'
        $expiration = [DateTimeOffset]::Parse('2027-04-01T00:00:00Z')
        $output = Publish-DnsPersistChallenge -Domain 'example.com','www.example.com' `
            -AccountDigest $digest -IssuerDomainName 'authority.example' `
            -Plugin Manual -PluginArgs $pluginArgs -AllowWildcard -PersistUntil $expiration 6>&1 | Out-String

        $records = $output -replace '\s+', ''
        $records | Should -Match ([regex]::Escape("_validation-persist.example.com->`"authority.example;accountdigest=$digest;policy=wildcard;persistUntil=1806537600`""))
        $records | Should -Match ([regex]::Escape("_validation-persist.www.example.com->`"authority.example;accountdigest=$digest;policy=wildcard;persistUntil=1806537600`""))
        ([regex]::Matches($output, 'Please create the following TXT records:')).Count | Should -Be 1
    }

    It "Uses the domain-correlation opt-out when pre-provisioning from an account" {
        Mock -ModuleName Posh-ACME Get-DnsPersistAccountDigest { [pscustomobject]@{ AccountDigest = 'sha-256/shared' } }
        $output = Publish-DnsPersistChallenge -Domain 'example.com' -Account $account `
            -IssuerDomainName 'authority.example' `
            -NoDomainCorrelationMitigation -Plugin Manual -PluginArgs $pluginArgs 6>&1 | Out-String

        Should -Invoke Get-DnsPersistAccountDigest -Exactly 1 -ModuleName Posh-ACME -ParameterFilter { $Domain -eq 'example.com' -and $NoDomainCorrelationMitigation }
        ($output -replace '\s+', '') | Should -Match '_validation-persist\.example\.com->"authority\.example;accountdigest=sha-256/shared"'
    }

    It "Uses the domain-correlation opt-out with explicit account details" {
        Mock -ModuleName Posh-ACME Get-DnsPersistAccountDigest { [pscustomobject]@{ AccountDigest = 'sha-256/shared' } }
        $output = Publish-DnsPersistChallenge -Domain 'www.example.com' `
            -AccountUri 'https://ca.example/acct/123' -KeyThumbprint 'thumbprint' `
            -IssuerDomainName 'authority.example' `
            -NoDomainCorrelationMitigation -Plugin Manual -PluginArgs $pluginArgs 6>&1 | Out-String

        Should -Invoke Get-DnsPersistAccountDigest -Exactly 1 -ModuleName Posh-ACME -ParameterFilter { $Domain -eq 'www.example.com' -and $NoDomainCorrelationMitigation }
        ($output -replace '\s+', '') | Should -Match '_validation-persist\.www\.example\.com->"authority\.example;accountdigest=sha-256/shared"'
    }

    It "Uses the domain-correlation opt-out for order challenges" {
        Mock -ModuleName Posh-ACME Get-PAAuthorization {
            [pscustomobject]@{
                fqdn = 'order.example.com'
                challenges = @([pscustomobject]@{ type = 'dns-persist-01'; issuerDomainNames = @('authority.example') })
            }
        }
        Mock -ModuleName Posh-ACME Get-DnsPersistAccountDigest { [pscustomobject]@{ AccountDigest = 'sha-256/shared' } }
        $order = [pscustomobject]@{ PSTypeName = 'PoshACME.PAOrder'; Plugin = @('Manual'); authorizations = @('https://ca.example/authz/1') }
        $output = Publish-DnsPersistChallenge -Order $order `
            -Plugin Manual -PluginArgs $pluginArgs -NoDomainCorrelationMitigation 6>&1 | Out-String

        Should -Invoke Get-DnsPersistAccountDigest -Exactly 1 -ModuleName Posh-ACME -ParameterFilter { $Domain -eq 'order.example.com' -and $NoDomainCorrelationMitigation }
        ($output -replace '\s+', '') | Should -Match '_validation-persist\.order\.example\.com->"authority\.example;accountdigest=sha-256/shared"'
    }

    It "Rejects the domain-correlation switch with a caller-supplied account digest" {
        {
            Publish-DnsPersistChallenge -Domain 'example.com' -AccountDigest 'https://ca.example/hash/external' `
                -IssuerDomainName 'authority.example' -NoDomainCorrelationMitigation -Plugin Manual
        } | Should -Throw
    }

    It "Serializes published challenges and appends them to the cache" {
        $cachePath = 'TestDrive:\PersistedChallenges.json'
        $existing = [pscustomobject]@{
            fqdn = 'keep.example.com'
            issuer = 'other-authority.example'
            accountDigest = 'sha-256/existing'
            legacyWireFormat = $false
            addWildcard = $false
            persistUntil = $null
            fromAcctUri = ''
            fromAcctThumb = ''
        }
        ConvertTo-Json -InputObject @($existing) -Depth 5 | Set-Content $cachePath

        $accountUri = 'https://ca.example/acct/persist'
        $thumbprint = 'NzbLsXh8uDCcd-6MNwXF4W_7noWXFZAfHkxZsRGC9Xs'
        $expiration = [DateTimeOffset]::Parse('2027-04-01T00:00:00Z')
        $expectedDigest = Get-DnsPersistAccountDigest -Domain 'persist.example.com' -AccountUri $accountUri `
            -KeyThumbprint $thumbprint
        $expectedDigest = $expectedDigest.AccountDigest

        Publish-DnsPersistChallenge -Domain '*.persist.example.com' -AccountUri $accountUri `
            -KeyThumbprint $thumbprint -IssuerDomainName 'authority.example' `
            -Plugin Manual -PluginArgs $pluginArgs -AllowWildcard -PersistUntil $expiration 6>&1 | Out-Null

        $records = Get-Content $cachePath -Raw | ConvertFrom-Json
        $records = @($records)
        $records | Should -HaveCount 2
        ($records | Where-Object fqdn -eq 'keep.example.com').issuer | Should -Be 'other-authority.example'

        $record = $records | Where-Object fqdn -eq 'persist.example.com'
        $record | Should -Not -BeNullOrEmpty
        $record.issuer | Should -Be 'authority.example'
        $record.accountDigest | Should -Be $expectedDigest
        $record.addWildcard | Should -BeTrue
        $record.persistUntil | Should -Be '1806537600'
        $record.fromAcctUri | Should -Be $accountUri
        $record.fromAcctThumb | Should -Be $thumbprint
    }

    It "Does not append an already cached challenge" {
        $cachePath = 'TestDrive:\PersistedChallenges.json'
        $record = [pscustomobject]@{
            fqdn = 'persist.example.com'
            issuer = 'authority.example'
            accountDigest = 'https://ca.example/hash/existing'
            legacyWireFormat = $false
            addWildcard = $false
            persistUntil = $null
            fromAcctUri = ''
            fromAcctThumb = ''
        }
        ConvertTo-Json -InputObject @($record) -Depth 5 | Set-Content $cachePath

        Publish-DnsPersistChallenge -Domain 'persist.example.com' `
            -AccountDigest 'https://ca.example/hash/existing' -IssuerDomainName 'authority.example' `
            -Plugin Manual -PluginArgs $pluginArgs 6>&1 | Out-Null

        $records = Get-Content $cachePath -Raw | ConvertFrom-Json
        $records = @($records)
        $records | Should -HaveCount 1
        $records[0].fqdn | Should -Be 'persist.example.com'
        $records[0].accountDigest | Should -Be 'https://ca.example/hash/existing'
    }

    It "Appends an IP challenge when a DNS challenge with the same reverse name is cached" {
        $cachePath = 'TestDrive:\PersistedChallenges.json'
        $reverseName = '1.2.0.192.in-addr.arpa'
        $record = [pscustomobject]@{
            fqdn = $reverseName
            issuer = 'authority.example'
            accountDigest = 'sha-256/reverse'
            legacyWireFormat = $false
            addWildcard = $false
            persistUntil = $null
            fromAcctUri = ''
            fromAcctThumb = ''
        }
        ConvertTo-Json -InputObject @($record) -Depth 5 | Set-Content $cachePath

        Publish-DnsPersistChallenge -Domain '192.0.2.1' -AccountDigest 'https://ca.example/hash/reverse' `
            -IssuerDomainName 'authority.example' -Plugin Manual -PluginArgs $pluginArgs 6>&1 | Out-Null

        $records = @((Get-Content $cachePath -Raw | ConvertFrom-Json))
        $records | Should -HaveCount 2
        ($records | Where-Object fqdn -eq '192.0.2.1') | Should -Not -BeNullOrEmpty
    }

    Context "Test-PersistUntilExpiry" {
        BeforeEach {
            $script:expiryCache = 'TestDrive:\PersistedChallenges.json'
        }

        It "Warns when a cached record expires within the next hour" {
            $record = [pscustomobject]@{
                fqdn = 'soon.example.com'
                issuer = 'authority.example'
                accountDigest = 'sha-256/soon'
                legacyWireFormat = $false
                addWildcard = $false
                persistUntil = [DateTimeOffset]::UtcNow.AddMinutes(30).ToUnixTimeSeconds()
                fromAcctUri = ''
                fromAcctThumb = ''
            }
            ConvertTo-Json -InputObject @($record) -Depth 5 | Set-Content $script:expiryCache

            InModuleScope Posh-ACME {
                Test-PersistUntilExpiry -Identifier '*.soon.example.com' -IssuerDomainName 'authority.example' -WarningVariable warnings 3>$null
                "$warnings" | Should -Match 'cached dns-persist-01 record for soon.example.com'
            }
        }

        It "Does not warn when the cached record is valid beyond the next hour" {
            $record = [pscustomobject]@{
                fqdn = 'later.example.com'
                issuer = 'authority.example'
                accountDigest = 'sha-256/later'
                legacyWireFormat = $false
                addWildcard = $false
                persistUntil = [DateTimeOffset]::UtcNow.AddDays(2).ToUnixTimeSeconds()
                fromAcctUri = ''
                fromAcctThumb = ''
            }
            ConvertTo-Json -InputObject @($record) -Depth 5 | Set-Content $script:expiryCache

            InModuleScope Posh-ACME {
                Test-PersistUntilExpiry -Identifier 'later.example.com' -IssuerDomainName 'authority.example' -WarningVariable warnings 3>$null
                "$warnings" | Should -BeNullOrEmpty
            }
        }

        It "Does not warn when the issuer differs" {
            $record = [pscustomobject]@{
                fqdn = 'other.example.com'
                issuer = 'authority.example'
                accountDigest = 'sha-256/other'
                legacyWireFormat = $false
                addWildcard = $false
                persistUntil = [DateTimeOffset]::UtcNow.AddMinutes(30).ToUnixTimeSeconds()
                fromAcctUri = ''
                fromAcctThumb = ''
            }
            ConvertTo-Json -InputObject @($record) -Depth 5 | Set-Content $script:expiryCache

            InModuleScope Posh-ACME {
                Test-PersistUntilExpiry -Identifier 'other.example.com' -IssuerDomainName 'different.example' -WarningVariable warnings 3>$null
                "$warnings" | Should -BeNullOrEmpty
            }
        }

        It "Matches IP identifiers against the lowercased cached value" {
            $record = [pscustomobject]@{
                fqdn = '2001:db8::1'
                issuer = 'authority.example'
                accountDigest = 'sha-256/ip'
                legacyWireFormat = $false
                addWildcard = $false
                persistUntil = [DateTimeOffset]::UtcNow.AddMinutes(30).ToUnixTimeSeconds()
                fromAcctUri = ''
                fromAcctThumb = ''
            }
            ConvertTo-Json -InputObject @($record) -Depth 5 | Set-Content $script:expiryCache

            InModuleScope Posh-ACME {
                Test-PersistUntilExpiry -Identifier '2001:DB8::1' -IssuerDomainName 'authority.example' -WarningVariable warnings 3>$null
                "$warnings" | Should -Match 'cached dns-persist-01 record for 2001:db8::1'
            }
        }
    }

    It "Retains each piped record's expiration" {
        Remove-Item 'TestDrive:\PersistedChallenges.json' -ErrorAction Ignore
        $inputRecords = @(
            [pscustomobject]@{ Domain='one.example.com'; AccountDigest='https://ca.example/hash/one'; IssuerDomainName='authority.example'; PersistUntil=[DateTimeOffset]::Parse('2026-12-25Z') }
            [pscustomobject]@{ Domain='two.example.com'; AccountDigest='https://ca.example/hash/two'; IssuerDomainName='authority.example'; PersistUntil=[DateTimeOffset]::Parse('2026-04-01Z') }
            [pscustomobject]@{ Domain='three.example.com'; AccountDigest='https://ca.example/hash/three'; IssuerDomainName='authority.example'; PersistUntil=$null }
        )

        $output = $inputRecords | Publish-DnsPersistChallenge -Plugin Manual -PluginArgs $pluginArgs 6>&1 | Out-String

        $compact = $output -replace '\s+', ''
        $compact | Should -Match ([regex]::Escape('_validation-persist.one.example.com->"authority.example;accountdigest=https://ca.example/hash/one;persistUntil=1798156800"'))
        $compact | Should -Match ([regex]::Escape('_validation-persist.two.example.com->"authority.example;accountdigest=https://ca.example/hash/two;persistUntil=1775001600"'))
        $compact | Should -Match ([regex]::Escape('_validation-persist.three.example.com->"authority.example;accountdigest=https://ca.example/hash/three"'))
        $records = Get-Content 'TestDrive:\PersistedChallenges.json' -Raw | ConvertFrom-Json
        @($records) | Should -HaveCount 3
        ($records | Where-Object fqdn -eq 'one.example.com').persistUntil | Should -Be '1798156800'
        ($records | Where-Object fqdn -eq 'two.example.com').persistUntil | Should -Be '1775001600'
        ($records | Where-Object fqdn -eq 'three.example.com').persistUntil | Should -BeNullOrEmpty
    }

    It "Publishes every piped cached record, including literal duplicates" {
        $cachePath = 'TestDrive:\PersistedChallenges.json'
        @(
            [pscustomobject]@{ fqdn='restore.example.com'; issuer='authority.example'; hashAcctUri='https://ca.example/hash/first'; addWildcard=$false; persistUntil=$null }
            [pscustomobject]@{ fqdn='restore.example.com'; issuer='authority.example'; hashAcctUri='https://ca.example/hash/first'; addWildcard=$false; persistUntil=$null }
            [pscustomobject]@{ fqdn='restore.example.com'; issuer='authority.example'; hashAcctUri='https://ca.example/hash/first'; addWildcard=$true; persistUntil=$null }
            [pscustomobject]@{ fqdn='restore.example.com'; issuer='authority.example'; hashAcctUri='https://ca.example/hash/second'; addWildcard=$false; persistUntil='1806537600' }
            [pscustomobject]@{ fqdn='restore.example.com'; issuer='authority.example'; hashAcctUri='https://ca.example/hash/second'; addWildcard=$true; persistUntil='1806537600' }
            [pscustomobject]@{ fqdn='restore.example.com'; issuer='authority.example'; hashAcctUri='https://ca.example/hash/second'; addWildcard=$false; persistUntil='2208988800' }
            [pscustomobject]@{ fqdn='restore.example.com'; issuer='other.example'; hashAcctUri='https://ca.example/hash/third'; addWildcard=$false; persistUntil=$null }
        ) | ConvertTo-Json -Depth 5 | Set-Content $cachePath

        $output = Get-PublishedPersistChallenge | Publish-DnsPersistChallenge `
            -Plugin Manual -PluginArgs $pluginArgs 6>&1 | Out-String

        ([regex]::Matches($output, '_validation-persist\.restore\.example\.com ->')).Count | Should -Be 7
        $compact = $output -replace '\s+', ''
        ([regex]::Matches($compact, [regex]::Escape('authority.example;accounturi=https://ca.example/hash/first"'))).Count | Should -Be 2
        $compact | Should -Match ([regex]::Escape('authority.example;accounturi=https://ca.example/hash/first;policy=wildcard"'))
        $compact | Should -Match ([regex]::Escape('authority.example;accounturi=https://ca.example/hash/second;persistUntil=1806537600"'))
        $compact | Should -Match ([regex]::Escape('authority.example;accounturi=https://ca.example/hash/second;policy=wildcard;persistUntil=1806537600"'))
        $compact | Should -Match ([regex]::Escape('authority.example;accounturi=https://ca.example/hash/second;persistUntil=2208988800"'))
        $compact | Should -Match ([regex]::Escape('other.example;accounturi=https://ca.example/hash/third"'))
        $migrated = Get-Content $cachePath -Raw | ConvertFrom-Json
        @($migrated | Where-Object { $_.legacyWireFormat -eq $true }) | Should -HaveCount 7
        @($migrated | Where-Object { $_.PSObject.Properties['hashAcctUri'] }) | Should -HaveCount 0
    }
}
