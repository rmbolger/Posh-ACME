Describe "Get-DnsPersistAccountDigest" {

    BeforeAll {
        $env:POSHACME_HOME = 'TestDrive:\'
        Import-Module (Join-Path $PSScriptRoot '..\Posh-ACME\Posh-ACME.psd1') -Force

        Get-ChildItem "$PSScriptRoot\TestFiles\ConfigRoot\" | Copy-Item -Dest 'TestDrive:\' -Recurse
        InModuleScope Posh-ACME { Import-PAConfig }
        $account = Get-PAAccount -ID acct1
    }

    It "Rejects non-ASCII input instead of converting it" {
        # Powershell 5.1 doesn't seem to like Unicode domain literals directly, so we construct it using [char] codes
        $unicodeDomain = [string]::Concat('b', [char]0x00FC, 'cher.de.')
        { Get-DnsPersistAccountDigest -Domain $unicodeDomain -Account $account } | Should -Throw '*incompatible characters*'
    }

    It "Lowercases only ASCII letters and removes a single trailing root dot" {
        $dottedUri = Get-DnsPersistAccountDigest -Domain 'XN--FA-HIA.example.' -Account $account
        $plainUri = Get-DnsPersistAccountDigest -Domain 'xn--fa-hia.example' -Account $account
        $otherUri = Get-DnsPersistAccountDigest -Domain 'fass.example' -Account $account

        $dottedUri.Domain | Should -Be 'xn--fa-hia.example'
        $dottedUri.AccountDigest | Should -Be $plainUri.AccountDigest
        $otherUri.AccountDigest | Should -Not -Be $plainUri.AccountDigest
    }

    It "Strips wildcard prefixes" {
        $plainUri = Get-DnsPersistAccountDigest -Domain 'example.com' -Account $account
        $prefixedUri = Get-DnsPersistAccountDigest -Domain '*.Example.com.' -Account $account

        $prefixedUri.Domain | Should -Be '*.example.com'
        $prefixedUri.AccountDigest | Should -Be $plainUri.AccountDigest
    }

    It "Still trims surrounding whitespace before validating a domain" {
        $plain = Get-DnsPersistAccountDigest -Domain 'example.com' -Account $account
        $spaced = Get-DnsPersistAccountDigest -Domain " `texample.com `n" -Account $account
        $spaced.Domain | Should -Be $plain.Domain
        $spaced.AccountDigest | Should -Be $plain.AccountDigest
    }

    It "Uses the IPv4 reverse zone name for the account digest" {
        # draft-ietf-acme-dns-persist-04 section 7.3 IPv4 example
        $actualUri = Get-DnsPersistAccountDigest `
            -Domain '192.0.2.1' `
            -AccountUri 'https://ca.example/acct/123' `
            -KeyThumbprint 'NzbLsXh8uDCcd-6MNwXF4W_7noWXFZAfHkxZsRGC9Xs'

        $actualUri.Domain | Should -Be '1.2.0.192.in-addr.arpa'
        $actualUri.AccountDigest | Should -Be 'sha-256/CnwSwHOHJbE-X_FSkydPTw6dGMovluSdRsY3_tmA-0E'
    }

    It "Uses the IPv6 reverse zone name for the account digest" {
        # draft-ietf-acme-dns-persist-04 section 7.3 IPv6 example
        $actualUri = Get-DnsPersistAccountDigest `
            -Domain '2001:db8::1' `
            -AccountUri 'https://ca.example/acct/123' `
            -KeyThumbprint 'NzbLsXh8uDCcd-6MNwXF4W_7noWXFZAfHkxZsRGC9Xs'

        $actualUri.Domain | Should -Be ('1.' + ('0.' * 23) + '8.b.d.0.1.0.0.2.ip6.arpa')
        $actualUri.AccountDigest | Should -Be 'sha-256/9RLd7iwi0v30KV01dsPwGvSBucGEYgsJhDNCxk8Nb9g'
    }

    It "Rejects IPv4 addresses with leading zeros" {
        { Get-DnsPersistAccountDigest -Domain '192.0.2.01' -Account $account } | Should -Throw '*192.0.2.01*'
    }

    It "Hashes the domain length as a single octet" {
        $accountKeyAuthorization = Get-KeyAuthorization -Token 'test' -Account $account
        $thumbprint = $accountKeyAuthorization.Split('.')[1]
        $hashInput = [Collections.Generic.List[byte]]::new()
        $hashInput.Add([byte]11)
        $hashInput.AddRange([Text.Encoding]::ASCII.GetBytes('example.com'))
        $hashInput.AddRange([Text.Encoding]::ASCII.GetBytes($thumbprint))
        $hashInput.AddRange([Text.Encoding]::ASCII.GetBytes($account.location))
        $sha256 = [Security.Cryptography.SHA256]::Create()
        $expectedHash = [Convert]::ToBase64String($sha256.ComputeHash($hashInput.ToArray())).TrimEnd('=').Replace('+','-').Replace('/','_')
        $expectedDigest = "sha-256/$expectedHash"

        $actualUri = Get-DnsPersistAccountDigest -Domain 'example.com' -Account $account
        $actualUri.Domain | Should -Be 'example.com'
        $actualUri.AccountDigest | Should -Be $expectedDigest
    }

    It "Matches the draft 04 section 10.2 account digest example" {
        $actualUri = Get-DnsPersistAccountDigest `
            -Domain 'example.com' `
            -AccountUri 'https://ca.example/acct/123' `
            -KeyThumbprint 'NzbLsXh8uDCcd-6MNwXF4W_7noWXFZAfHkxZsRGC9Xs'

        $actualUri.AccountDigest | Should -Be 'sha-256/5SQm7n6tPh2-PlLbCKGnViTXX5z19SCN4cPGQHSk-kw'
    }

    It "Matches the draft 04 domain-correlation opt-out example" {
        $actualUri = Get-DnsPersistAccountDigest `
            -Domain 'example.com' `
            -AccountUri 'https://ca.example/acct/123' `
            -KeyThumbprint 'NzbLsXh8uDCcd-6MNwXF4W_7noWXFZAfHkxZsRGC9Xs' `
            -NoDomainCorrelationMitigation

        $actualUri.Domain | Should -Be 'example.com'
        $actualUri.AccountDigest | Should -Be 'sha-256/NpDnSwUthQK8zCgFdefYxAdAVPnygMLbs9US6oO-5ug'
    }

    It "Keeps distinct owners while sharing the opt-out hash across pipeline inputs" {
        $records = @('example.com','*.other.example.com') | Get-DnsPersistAccountDigest `
            -AccountUri 'https://ca.example/acct/123' `
            -KeyThumbprint 'NzbLsXh8uDCcd-6MNwXF4W_7noWXFZAfHkxZsRGC9Xs' `
            -NoDomainCorrelationMitigation

        $records | Should -HaveCount 2
        $records[0].Domain | Should -Be 'example.com'
        $records[1].Domain | Should -Be '*.other.example.com'
        $records[0].AccountDigest | Should -Be $records[1].AccountDigest
    }

    It "Produces matching owner/hash pairs for each domain without the opt-out" {
        $records = @('example.com','other.example.com') | Get-DnsPersistAccountDigest `
            -Account $account

        $records | Should -HaveCount 2
        $records[0].Domain | Should -Be 'example.com'
        $records[1].Domain | Should -Be 'other.example.com'
        $records[0].AccountDigest | Should -Not -Be $records[1].AccountDigest
    }

    It "Rejects invalid normalized domains" -TestCases @(
        @{ Domain = '   '; Reason = 'empty domain' }
        @{ Domain = '.'; Reason = 'no labels' }
        @{ Domain = 'example..com'; Reason = 'empty label' }
        @{ Domain = 'example.com..'; Reason = 'more than one trailing dot' }
        @{ Domain = '-example.com'; Reason = 'label starts with hyphen' }
        @{ Domain = 'example-.com'; Reason = 'label ends with hyphen' }
        @{ Domain = '*'; Reason = 'opt-out hash is not a DNS owner' }
        @{ Domain = ('a' * 64) + '.com'; Reason = 'label longer than 63 octets' }
        @{ Domain = (('a' * 63) + '.' * 1) * 4; Reason = 'domain longer than 253 octets' }
    ) {
        { Get-DnsPersistAccountDigest -Domain $Domain -Account $account } | Should -Throw
    }

}
