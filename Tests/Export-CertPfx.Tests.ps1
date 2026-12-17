Describe 'Export-CertPfx' {
    BeforeAll {
        Import-Module (Join-Path $PSScriptRoot '../Posh-ACME/Posh-ACME.psd1') -Force
        $fixtureRoot = Join-Path $PSScriptRoot 'TestFiles/ConfigRoot/srvr1/acct1/example.com'
    }

    It 'Writes a PFX file through CryptoHelper' {
        $outputFile = Join-Path $TestDrive 'fullchain.pfx'
        InModuleScope Posh-ACME -Parameters @{ FixtureRoot = $fixtureRoot; OutputFile = $outputFile } {
            param($FixtureRoot, $OutputFile)

            Export-CertPfx -CertFile (Join-Path $FixtureRoot 'cert.cer') `
                -KeyFile (Join-Path $FixtureRoot 'cert.key') `
                -ChainFile (Join-Path $FixtureRoot 'chain0.cer') `
                -OutputFile $OutputFile -PfxPass 'test-password'
        }

        Test-Path $outputFile | Should -BeTrue
        (Get-Item $outputFile).Length | Should -BeGreaterThan 0
    }

    It 'Packages a chain containing one certificate' {
        $outputFile = Join-Path $TestDrive 'single-chain.pfx'
        InModuleScope Posh-ACME -Parameters @{ FixtureRoot = $fixtureRoot; OutputFile = $outputFile } {
            param($FixtureRoot, $OutputFile)

            Export-CertPfx -CertFile (Join-Path $FixtureRoot 'cert.cer') `
                -KeyFile (Join-Path $FixtureRoot 'cert.key') `
                -ChainFile (Join-Path $FixtureRoot 'chain1.cer') `
                -OutputFile $OutputFile -PfxPass 'test-password'
        }

        (Get-Item $outputFile).Length | Should -BeGreaterThan 0
    }

    It 'Stops without writing a PFX when the certificate cannot be parsed' {
        $outputFile = Join-Path $TestDrive 'invalid.pfx'
        $invalidFile = Join-Path $TestDrive 'invalid.cer'
        Set-Content $invalidFile 'not a certificate'
        InModuleScope Posh-ACME -Parameters @{
            FixtureRoot = $fixtureRoot; OutputFile = $outputFile; InvalidFile = $invalidFile
        } {
            param($FixtureRoot, $OutputFile, $InvalidFile)

            {
                Export-CertPfx -CertFile $InvalidFile `
                    -KeyFile (Join-Path $FixtureRoot 'cert.key') -OutputFile $OutputFile
            } | Should -Throw
        }
        Test-Path $outputFile | Should -BeFalse
    }
}
