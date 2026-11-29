Describe "Set-PAOrder" {

    BeforeAll {
        # copy a fake config root to the test drive
        Get-ChildItem "$PSScriptRoot\TestFiles\ConfigRoot\" | Copy-Item -Dest 'TestDrive:\' -Recurse
        $env:POSHACME_HOME = 'TestDrive:\'
        Import-Module (Join-Path $PSScriptRoot '..\Posh-ACME\Posh-ACME.psd1') -Force
    }

    Context "Changing Profile" {

        BeforeAll {
            InModuleScope Posh-ACME { Import-PAConfig }
            Mock -ModuleName Posh-ACME Get-PAProfile {
                'profile1','profile2','profile3','profile4' | ForEach-Object { [pscustomobject]@{ Profile = $_ } }
            }
            Mock -ModuleName Posh-ACME Get-PACertificate { [pscustomobject]@{ Subject = 'CN=example.com' } }
            Mock -ModuleName Posh-ACME Export-PACertFiles {}
        }

        It "Doesn't re-export the cert files by itself" {
            Set-PAOrder -Name 'example.com' -Profile 'profile1'
            Should -Invoke Export-PACertFiles -ModuleName Posh-ACME -Times 0 -Exactly
        }

        It "Doesn't prevent re-exporting the cert files for <Setting>" -TestCases @(
            @{ Setting = 'FriendlyName';   Params = @{ FriendlyName = 'new friendly name'; Profile = 'profile2' } }
            @{ Setting = 'PfxPass';        Params = @{ PfxPass = 'newpass';                Profile = 'profile3' } }
            @{ Setting = 'PreferredChain'; Params = @{ PreferredChain = 'Some Root CA';    Profile = 'profile4' } }
        ) {
            Set-PAOrder -Name 'example.com' @Params
            Should -Invoke Export-PACertFiles -ModuleName Posh-ACME -Times 1 -Exactly
        }
    }

    Context "Editing a CSR-based order" {

        BeforeAll {
            InModuleScope Posh-ACME {
                $order = Get-PAOrder -Name 'altname'
                $order | Add-Member 'CSRBase64Url' 'test-csr' -Force
                Update-PAOrder $order -SaveOnly
            }
            Mock -ModuleName Posh-ACME Get-PACertificate { [pscustomobject]@{ Subject = 'CN=example.com' } }
            Mock -ModuleName Posh-ACME Export-PACertFiles {}
        }

        It "Warns and ignores <Setting> without rewriting certificate files" -TestCases @(
            @{ Setting = 'Subject'; Params = @{ Subject = 'CN=changed.example.com' } }
            @{ Setting = 'FriendlyName'; Params = @{ FriendlyName = 'changed name' } }
            @{ Setting = 'PfxPass'; Params = @{ PfxPass = 'changed password' } }
            @{ Setting = 'PfxPassSecure'; Params = @{ PfxPassSecure = (ConvertTo-SecureString 'changed password' -AsPlainText -Force) } }
            @{ Setting = 'UseModernPfxEncryption'; Params = @{ UseModernPfxEncryption = $true } }
            @{ Setting = 'UsePfxDerEncoding'; Params = @{ UsePfxDerEncoding = $true } }
            @{ Setting = 'Install'; Params = @{ Install = $true } }
            @{ Setting = 'OCSPMustStaple'; Params = @{ OCSPMustStaple = $true } }
            @{ Setting = 'AlwaysNewKey'; Params = @{ AlwaysNewKey = $true } }
            @{ Setting = 'AlwaysNewKey'; Params = @{ AlwaysNewKey = $false } }
        ) {
            $before = Get-PAOrder -Name 'altname' | ConvertTo-Json -Depth 10
            Set-PAOrder -Name 'altname' -NoSwitch @Params -WarningVariable warnings -WarningAction SilentlyContinue
            $after = Get-PAOrder -Name 'altname' | ConvertTo-Json -Depth 10

            $after | Should -BeExactly $before
            $warnings.Count | Should -Be 1
            $warnings[0].Message | Should -Match "altname.*$Setting"
            Should -Invoke Export-PACertFiles -ModuleName Posh-ACME -Times 0 -Exactly
        }

        It "Applies common settings while ignoring generated-key settings" {
            Set-PAOrder -Name 'altname' -NoSwitch -Subject 'CN=changed.example.com' -DnsSleep 42 -WarningVariable warnings -WarningAction SilentlyContinue
            $order = Get-PAOrder -Name 'altname'

            $order.DnsSleep | Should -Be 42
            $order.Subject | Should -BeNullOrEmpty
            $warnings[0].Message | Should -Match 'Subject'
        }

        It "Warns about both password parameters without changing the order" {
            $securePass = ConvertTo-SecureString 'secure password' -AsPlainText -Force
            $before = Get-PAOrder -Name 'altname' | ConvertTo-Json -Depth 10
            Set-PAOrder -Name 'altname' -NoSwitch -PfxPass 'plain password' -PfxPassSecure $securePass -WarningVariable warnings -WarningAction SilentlyContinue
            $after = Get-PAOrder -Name 'altname' | ConvertTo-Json -Depth 10

            $after | Should -BeExactly $before
            $csrWarning = $warnings | Where-Object { $_.Message -match 'CSR-based' }
            $csrWarning.Message | Should -Match 'PfxPass'
            $csrWarning.Message | Should -Match 'PfxPassSecure'
            Should -Invoke Export-PACertFiles -ModuleName Posh-ACME -Times 0 -Exactly
        }

        It "Only ignores generated-key settings for CSR orders in a mixed pipeline" {
            @([pscustomobject]@{ Name = 'altname' }, [pscustomobject]@{ Name = 'example.com' }) |
                Set-PAOrder -NoSwitch -AlwaysNewKey -DnsSleep 43 -WarningVariable warnings -WarningAction SilentlyContinue

            $csrOrder = Get-PAOrder -Name 'altname'
            $generatedOrder = Get-PAOrder -Name 'example.com'
            $csrOrder.AlwaysNewKey | Should -BeFalse
            $generatedOrder.AlwaysNewKey | Should -BeTrue
            $csrOrder.DnsSleep | Should -Be 43
            $generatedOrder.DnsSleep | Should -Be 43
            $warnings.Count | Should -Be 1
            $warnings[0].Message | Should -Match 'altname.*AlwaysNewKey'
        }
    }
}
