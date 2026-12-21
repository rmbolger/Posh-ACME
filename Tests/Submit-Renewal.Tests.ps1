Describe "Submit-Renewal" {

    BeforeAll {
        # copy a fake config root to the test drive
        Get-ChildItem "$PSScriptRoot\TestFiles\ConfigRoot\" | Copy-Item -Dest 'TestDrive:\' -Recurse
        $env:POSHACME_HOME = 'TestDrive:\'
        Import-Module (Join-Path $PSScriptRoot '..\Posh-ACME\Posh-ACME.psd1') -Force
        InModuleScope Posh-ACME { Import-PAConfig }

        Mock -ModuleName Posh-ACME Update-PAOrder {}
        Mock -ModuleName Posh-ACME Get-PAPluginArgs { @{} }
        Mock -ModuleName Posh-ACME New-PACertificate {}

        function Set-OrderProfile($OrderProfile) {
            $orderFile = Join-Path $TestDrive 'srvr1\acct1\example.com\order.json'
            $order = Get-Content $orderFile -Raw | ConvertFrom-Json
            $order | Add-Member 'Profile' $OrderProfile -Force
            $order | ConvertTo-Json -Depth 5 | Out-File $orderFile
        }
    }

    It "Doesn't pass Profile when the order has none" {
        Set-OrderProfile $null
        Submit-Renewal -Name 'example.com' -Force

        Should -Invoke New-PACertificate -ModuleName Posh-ACME -Times 1 -Exactly -ParameterFilter {
            'Profile' -notin $PesterBoundParameters.Keys
        }
    }

    It "Passes the order's Profile when it has one" {
        Set-OrderProfile 'shortlived'
        Submit-Renewal -Name 'example.com' -Force

        Should -Invoke New-PACertificate -ModuleName Posh-ACME -Times 1 -Exactly -ParameterFilter {
            $Profile -eq 'shortlived'
        }
    }
}
