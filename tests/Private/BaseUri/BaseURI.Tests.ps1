<#
    .SYNOPSIS
        Pester tests for the PokeAPI base URI functions

    .PARAMETER ModuleName
        The name of the local module to import

    .PARAMETER Version
        The version of the local module to import

    .PARAMETER BuildTarget
        Which version of the module to run tests against

        Allowed values:
            'built', 'notBuilt'

    .EXAMPLE
        Invoke-Pester -Path .\tests\Private\baseUri\BaseURI.Tests.ps1 -Output Detailed

    .LINK
        https://celerium.org
#>

#Requires -Version 5.1
#Requires -Modules @{ ModuleName='Pester'; ModuleVersion='6.2.0' }

[CmdletBinding()]
param (
    [Parameter(Mandatory = $false)]
    [ValidateNotNullOrEmpty()]
    [String]$ModuleName = 'Celerium.PokeAPI',

    [Parameter(Mandatory = $false)]
    [String]$Version = '3.0.0',

    [Parameter(Mandatory = $false)]
    [ValidateSet('built', 'notBuilt')]
    [string]$BuildTarget = 'notBuilt'
)

BeforeAll {

    $TestsPath = $PSScriptRoot
    while ((Split-Path -Path $TestsPath -Leaf) -ne 'tests') { $TestsPath = Split-Path -Path $TestsPath -Parent }

    . (Join-Path -Path $TestsPath -ChildPath 'TestHelper.ps1')
    Import-PokeTestModule -ModuleName $ModuleName -Version $Version -BuildTarget $BuildTarget -RootPath (Split-Path -Path $TestsPath -Parent)
    Add-TestHttpFallbackMock -ModuleName $ModuleName

}

AfterAll {
    Remove-Module -Name $ModuleName -Force -ErrorAction SilentlyContinue
}

Describe 'Testing the PokeAPI base URI functions' -Tag @('baseUri') {

    BeforeEach {
        Add-PokeAPIBaseURI
    }

    Context 'Add-PokeAPIBaseURI' {

        It 'Should have an alias of [ Set-PokeBaseURI ]' {
            (Get-Alias -Name Set-PokeBaseURI).Definition | Should -Be 'Add-PokeAPIBaseURI'
        }

        It 'Without parameters should set the default URI' {
            Add-PokeAPIBaseURI
            Get-PokeAPIBaseURI | Should -Be 'https://pokeapi.co/api/v2'
        }

        It 'Should accept a value from the pipeline' {
            'https://celerium.org' | Add-PokeAPIBaseURI
            Get-PokeAPIBaseURI | Should -Be 'https://celerium.org'
        }

        It 'With parameter -BaseURI should set what was inputted' {
            Add-PokeAPIBaseURI -BaseURI 'https://celerium.org'
            Get-PokeAPIBaseURI | Should -Be 'https://celerium.org'
        }

        It 'A custom URI should NOT contain a trailing forward slash' {
            Add-PokeAPIBaseURI -BaseURI 'https://celerium.org/'
            Get-PokeAPIBaseURI | Should -Be 'https://celerium.org'
        }

        It 'Should not accept a value that is not an http(s) URI' {
            { Add-PokeAPIBaseURI -BaseURI 'celerium.org' } | Should -Throw
        }

        It 'Should not change the URI with -WhatIf' {
            Add-PokeAPIBaseURI -BaseURI 'https://celerium.org' -WhatIf
            Get-PokeAPIBaseURI | Should -Be 'https://pokeapi.co/api/v2'
        }

    }

    Context 'Get-PokeAPIBaseURI' {

        It 'Should return the base URI' {
            Get-PokeAPIBaseURI | Should -Be 'https://pokeapi.co/api/v2'
        }

        It 'Should warn when the base URI is not set' {
            Remove-PokeAPIBaseURI -Confirm:$false
            Get-PokeAPIBaseURI -WarningVariable BaseUriWarning -WarningAction SilentlyContinue | Should -BeNullOrEmpty
            $BaseUriWarning | Should -Not -BeNullOrEmpty
        }

    }

    Context 'Remove-PokeAPIBaseURI' {

        It 'Should remove the base URI variable' {
            Remove-PokeAPIBaseURI -Confirm:$false
            Get-Variable -Name PokeAPIModuleBaseUri -Scope Global -ErrorAction SilentlyContinue | Should -BeNullOrEmpty
        }

        It 'Should not remove the base URI variable with -WhatIf' {
            Remove-PokeAPIBaseURI -WhatIf
            Get-PokeAPIBaseURI | Should -Be 'https://pokeapi.co/api/v2'
        }

        It 'Should warn when there is nothing to remove' {
            Remove-PokeAPIBaseURI -Confirm:$false
            Remove-PokeAPIBaseURI -Confirm:$false -WarningVariable RemoveWarning -WarningAction SilentlyContinue
            $RemoveWarning | Should -Not -BeNullOrEmpty
        }

    }

    Context 'Legacy names' {

        It 'Keeps the older function name [ <_> ] as an alias' -ForEach @('Add-PokeBaseURI', 'Set-PokeBaseURI', 'Set-PokeAPIBaseURI') {
            (Get-Alias -Name $_ -ErrorAction Stop).ResolvedCommandName | Should -Be 'Add-PokeAPIBaseURI'
        }

        It 'Keeps the older function name [ <_> ] as an alias' -ForEach @('Get-PokeBaseURI', 'Remove-PokeBaseURI') {
            (Get-Alias -Name $_ -ErrorAction Stop).ResolvedCommandName | Should -Be ($_ -replace '-Poke', '-PokeAPI')
        }

    }

}
