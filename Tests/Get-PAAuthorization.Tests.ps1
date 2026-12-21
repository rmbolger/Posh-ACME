Describe "Get-PAAuthorization" {

    BeforeAll {
        $env:POSHACME_HOME = 'TestDrive:\'
        Import-Module (Join-Path $PSScriptRoot '..\Posh-ACME\Posh-ACME.psd1') -Force

        $fakeAcct = Get-Content "$PSScriptRoot\TestFiles\ConfigRoot\srvr1\acct1\acct.json" -Raw | ConvertFrom-Json
        $fakeAcct.PSObject.TypeNames.Insert(0,'PoshACME.PAAccount')
        Mock -ModuleName Posh-ACME Get-PAAccount { return $fakeAcct }
    }

    Context "No expires property in authz response" {
        It "Does not throw" {
            $fakeAuthzNoExpires = @{
                identifier = @{ type='dns'; value='example.com' }
                status = 'pending'
                challenges = @(
                    @{ type='http-01'; status='pending'; url='https://acme.example.com/chal/1' }
                    @{ type='dns-01'; status='pending'; url='https://acme.example.com/chal/2' }
                    @{ type='tls-alpn-01'; status='pending'; url='https://acme.example.com/chal/3' }
                )
            } | ConvertTo-Json -Depth 5
            Mock -ModuleName Posh-ACME Invoke-ACME { [pscustomobject]@{ Content = $fakeAuthzNoExpires; Headers = @{} } }

            InModuleScope Posh-ACME {
                { Get-PAAuthorization 'https://acme.example.com/authz/1' } | Should -Not -Throw
            }
        }
    }

    Context "No status property in authz challenges" {
        It "Handles gracefully" {

            $fakeAuthzNoChallengeStatus = @{
                identifier = @{ type='dns'; value='example.com' }
                status = 'pending'
                expires = '2050-09-09T15:43:33Z'
                challenges = @(
                    @{ type='http-01'; url='https://acme.example.com/chal/1' }
                    @{ type='dns-01'; url='https://acme.example.com/chal/2' }
                    @{ type='tls-alpn-01'; url='https://acme.example.com/chal/3' }
                )
            } | ConvertTo-Json -Depth 5

            Mock -ModuleName Posh-ACME Invoke-ACME { return [pscustomobject]@{ Content = $fakeAuthzNoChallengeStatus; Headers = @{} } }
            Mock -ModuleName Posh-ACME Write-Warning {}

            InModuleScope Posh-ACME {
                { Get-PAAuthorization 'https://acme.example.com/authz/1' } | Should -Not -Throw

                Should -Invoke Write-Warning

                $auth = Get-PAAuthorization 'https://acme.example.com/authz/1'

                $auth.challenges[0].status | Should -Be 'pending'
                $auth.challenges[1].status | Should -Be 'pending'
                $auth.challenges[2].status | Should -Be 'pending'
            }

        }
    }

    Context "Authorization identifiers" {
        It "Rejects invalid identifier values from the server" -TestCases @(
            @{ Value = '../outside' }
            @{ Value = "example.com`n" }
            @{ Value = ([string][char]0x212A) }
            @{ Value = '' }
            @{ Value = $null }
            @{ Value = 123 }
        ) {
            param($Value)
            $fakeAuthz = @{
                identifier = @{ type='dns'; value=$Value }
                status = 'pending'
                challenges = @()
            } | ConvertTo-Json -Depth 5
            Mock -ModuleName Posh-ACME Invoke-ACME { [pscustomobject]@{ Content = $fakeAuthz; Headers = @{} } }

            { Get-PAAuthorization 'https://acme.example.com/authz/1' } | Should -Throw '*invalid authorization identifier*'
        }

        It "Accepts a valid wildcard authorization identifier" {
            $fakeAuthz = @{
                identifier = @{ type='dns'; value='xn--bcher-kva.example' }
                wildcard = $true
                status = 'pending'
                challenges = @()
            } | ConvertTo-Json -Depth 5
            Mock -ModuleName Posh-ACME Invoke-ACME { [pscustomobject]@{ Content = $fakeAuthz; Headers = @{} } }

            (Get-PAAuthorization 'https://acme.example.com/authz/1').fqdn |
                Should -BeExactly '*.xn--bcher-kva.example'
        }
    }

    Context "Challenge tokens" {
        It "Rejects an invalid token on any challenge type" -TestCases @(
            @{ Type = 'http-01'; Token = '../outside' }
            @{ Type = 'dns-01'; Token = '..\outside' }
            @{ Type = 'dns-account-01'; Token = "valid`n" }
            @{ Type = 'unknown-01'; Token = 'invalid=' }
            @{ Type = 'unknown-01'; Token = ([string][char]0x212A) }
            @{ Type = 'http-01'; Token = $null }
            @{ Type = 'http-01'; Token = '' }
            @{ Type = 'http-01'; Token = 123 }
        ) {
            param($Type, $Token)

            $fakeAuthz = @{
                identifier = @{ type='dns'; value='example.com' }
                status = 'pending'
                challenges = @(
                    @{ type='http-01'; status='pending'; token='valid_token-123' }
                    @{ type=$Type; status='pending'; token=$Token }
                )
            } | ConvertTo-Json -Depth 5
            Mock -ModuleName Posh-ACME Invoke-ACME { [pscustomobject]@{ Content = $fakeAuthz; Headers = @{} } }

            { Get-PAAuthorization 'https://acme.example.com/authz/1' } | Should -Throw '*challenge token*'
        }

        It "Accepts valid tokens and challenge types without a token field" {
            $fakeAuthz = @{
                identifier = @{ type='dns'; value='example.com' }
                status = 'pending'
                challenges = @(
                    @{ type='http-01'; status='pending'; token='Abc_123-XYZ' }
                    @{ type='unknown-01'; status='pending'; token='another_token' }
                    @{ type='dns-persist-01'; status='pending' }
                )
            } | ConvertTo-Json -Depth 5
            Mock -ModuleName Posh-ACME Invoke-ACME { [pscustomobject]@{ Content = $fakeAuthz; Headers = @{} } }

            $auth = Get-PAAuthorization 'https://acme.example.com/authz/1'
            $auth.HTTP01Token | Should -BeExactly 'Abc_123-XYZ'
            $auth.challenges[1].token | Should -BeExactly 'another_token'
        }

        It "Stops challenge validation before publishing when an authorization has an invalid token" {
            $fakeAuthz = @{
                identifier = @{ type='dns'; value='example.com' }
                status = 'pending'
                challenges = @(@{ type='http-01'; status='pending'; token='../victim' })
            } | ConvertTo-Json -Depth 5
            Mock -ModuleName Posh-ACME Invoke-ACME { [pscustomobject]@{ Content = $fakeAuthz; Headers = @{} } }
            Mock -ModuleName Posh-ACME Get-PAOrder { [pscustomobject]@{ Name = 'test-order' } }
            Mock -ModuleName Posh-ACME Publish-Challenge {}
            Mock -ModuleName Posh-ACME Send-ChallengeAck {}
            $order = [pscustomobject]@{
                PSTypeName = 'PoshACME.PAOrder'
                Name = 'test-order'
                status = 'pending'
                authorizations = @('https://acme.example.com/authz/1')
                Plugin = @('WebRoot')
            }

            { $order | Submit-ChallengeValidation } | Should -Throw '*challenge token*'
            Should -Invoke -ModuleName Posh-ACME Publish-Challenge -Times 0 -Exactly
            Should -Invoke -ModuleName Posh-ACME Send-ChallengeAck -Times 0 -Exactly
        }
    }

}
