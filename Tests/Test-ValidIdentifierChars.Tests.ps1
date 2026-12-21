Describe 'Test-ValidIdentifierChars' {
    BeforeAll {
        $env:POSHACME_HOME = 'TestDrive:\'
        Import-Module (Join-Path $PSScriptRoot '..\Posh-ACME\Posh-ACME.psd1') -Force
    }

    It 'accepts permitted characters in <Identifier>' -TestCases @(
        @{ Identifier = 'example.com' }
        @{ Identifier = '*.Example-1.com.' }
        @{ Identifier = 'xn--bcher-kva.example' }
        @{ Identifier = '_service.example' }
        @{ Identifier = '192.0.2.1' }
        @{ Identifier = '2001:DB8::1' }
        @{ Identifier = '*-._:0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz' }
        @{ Identifier = 'not..a..valid..hostname' }
    ) {
        param($Identifier)
        InModuleScope Posh-ACME -Parameters @{ Identifier = $Identifier } {
            Test-ValidIdentifierChars $Identifier | Should -BeTrue
            { Test-ValidIdentifierChars $Identifier -ThrowOnFail } | Should -Not -Throw
        }
    }

    It 'rejects incompatible characters or an empty identifier' -TestCases @(
        @{ Identifier = '' }
        @{ Identifier = $null }
        @{ Identifier = 'example/com' }
        @{ Identifier = 'example\com' }
        @{ Identifier = 'example com' }
        @{ Identifier = 'example%com' }
        @{ Identifier = "example.com`n" }
        @{ Identifier = "example`r.com" }
        @{ Identifier = ([string][char]0x00FC) }
        @{ Identifier = ([string][char]0x212A) }
        @{ Identifier = ([string][char]0x0130) }
    ) {
        param($Identifier)
        InModuleScope Posh-ACME -Parameters @{ Identifier = $Identifier } {
            Test-ValidIdentifierChars $Identifier | Should -BeFalse
            { Test-ValidIdentifierChars $Identifier -ThrowOnFail } | Should -Throw '*incompatible characters*'
        }
    }
}

Describe 'Public identifier parameter validation' {
    BeforeAll {
        $env:POSHACME_HOME = 'TestDrive:\'
        Import-Module (Join-Path $PSScriptRoot '..\Posh-ACME\Posh-ACME.psd1') -Force
    }

    It 'rejects an invalid identifier in any array position before creating an order' {
        Mock -ModuleName Posh-ACME Get-PAAccount {}
        foreach ($domains in @(@('bad/name','example.com'), @('example.com','bad/name'))) {
            { New-PAOrder -Domain $domains -ErrorAction Stop } | Should -Throw '*incompatible characters*'
        }
        Should -Invoke -ModuleName Posh-ACME Get-PAAccount -Times 0 -Exactly
    }
}
