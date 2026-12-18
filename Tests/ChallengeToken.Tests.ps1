Describe "Challenge token validation" {
    BeforeAll {
        $env:POSHACME_HOME = 'TestDrive:\'
        Import-Module (Join-Path $PSScriptRoot '..\Posh-ACME\Posh-ACME.psd1') -Force
        $account = [pscustomobject]@{ PSTypeName = 'PoshACME.PAAccount'; status = 'valid' }
        . (Join-Path $PSScriptRoot '..\Posh-ACME\Plugins\WebRoot.ps1')
    }

    It "<Command> rejects unsafe tokens before invoking a plugin" -TestCases @(
        @{ Command = 'Publish-Challenge'; Token = '../../../victim' }
        @{ Command = 'Unpublish-Challenge'; Token = '..\..\victim' }
        @{ Command = 'Publish-Challenge'; Token = "valid`n" }
        @{ Command = 'Unpublish-Challenge'; Token = 'bad*token' }
        @{ Command = 'Publish-Challenge'; Token = ([string][char]0x212A) }
    ) {
        param($Command, $Token)

        $params = @{
            Domain = 'example.com'
            Account = $account
            Token = $Token
            Plugin = 'WebRoot'
            PluginArgs = @{ WRPath = $TestDrive }
        }
        { & $Command @params } | Should -Throw '*Token*'
        Test-Path (Join-Path $TestDrive '.well-known') | Should -BeFalse
    }

    It "WebRoot rejects traversal on <Command> with WRExactPath=<Exact>" -TestCases @(
        @{ Command = 'Add-HttpChallenge'; Exact = $false; Token = '../../../victim' }
        @{ Command = 'Remove-HttpChallenge'; Exact = $false; Token = '../../../victim' }
        @{ Command = 'Add-HttpChallenge'; Exact = $true; Token = '../victim' }
        @{ Command = 'Remove-HttpChallenge'; Exact = $true; Token = '../victim' }
    ) {
        param($Command, $Exact, $Token)

        $root = Join-Path $TestDrive 'webroot'
        $victim = Join-Path $TestDrive 'victim'
        New-Item -ItemType Directory -Path $root -Force | Out-Null
        Set-Content -Path $victim -Value 'original'
        $params = @{ Domain = 'example.com'; Token = $Token; Body = 'changed'; WRPath = $root; WRExactPath = $Exact }

        { & $Command @params } | Should -Throw '*Token*'
        Get-Content -Path $victim -Raw | Should -Match '^original'
    }

    It "WebRoot publishes and removes a valid token with WRExactPath=<Exact>" -TestCases @(
        @{ Exact = $false }
        @{ Exact = $true }
    ) {
        param($Exact)

        $root = Join-Path $TestDrive 'valid-root'
        New-Item -ItemType Directory -Path $root -Force | Out-Null
        $folder = if ($Exact) { $root } else { Join-Path $root '.well-known\acme-challenge' }
        $file = Join-Path $folder 'Abc_123-XYZ'
        $params = @{ Domain = 'example.com'; Token = 'Abc_123-XYZ'; Body = 'key-authorization'; WRPath = $root; WRExactPath = $Exact }

        Add-HttpChallenge @params
        Get-Content -Path $file -Raw | Should -Match '^key-authorization'
        Remove-HttpChallenge @params
        Test-Path $file | Should -BeFalse
    }

    It "Public challenge commands publish and remove a valid HTTP token" {
        Mock -ModuleName Posh-ACME Get-KeyAuthorization { 'key-authorization' }
        $root = Join-Path $TestDrive 'public-root'
        New-Item -ItemType Directory -Path $root -Force | Out-Null
        $params = @{
            Domain = 'example.com'
            Account = $account
            Token = 'Abc_123-XYZ'
            Plugin = 'WebRoot'
            PluginArgs = @{ WRPath = $root }
        }
        $file = Join-Path $root '.well-known\acme-challenge\Abc_123-XYZ'

        Publish-Challenge @params
        Get-Content -Path $file -Raw | Should -Match '^key-authorization'
        Unpublish-Challenge @params
        Test-Path $file | Should -BeFalse
    }
}
