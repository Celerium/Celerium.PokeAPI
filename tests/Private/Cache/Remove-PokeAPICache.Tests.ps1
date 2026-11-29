<#
    .SYNOPSIS
        Pester tests for the PokeAPI Remove-PokeAPICache function

    .PARAMETER ModuleName
        The name of the local module to import

    .PARAMETER Version
        The version of the local module to import

    .PARAMETER BuildTarget
        Which version of the module to run tests against

        Allowed values:
            'built', 'notBuilt'

    .EXAMPLE
        Invoke-Pester -Path .\tests\Private\cache\Remove-PokeAPICache.Tests.ps1 -Output Detailed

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

BeforeDiscovery {
    $CommandName = (Get-Item -Path $PSCommandPath).Name -replace '.Tests.ps1', ''
}

Describe "Testing [ $CommandName ] function" -Tag @('Remove-PokeAPICache', 'cache') {

    BeforeEach {
        Mock -ModuleName $ModuleName Invoke-WebRequest {
            [PSCustomObject]@{ RawContentStream = [System.IO.MemoryStream]::new([System.Text.Encoding]::UTF8.GetBytes('{"id":1}')) }
        }

        Remove-PokeAPICache -Confirm:$false
        $null = Get-PokeBerry -Id 1
    }

    It 'Removes every cached response' {
        InModuleScope $ModuleName { $script:PokeAPIResponseCache.Count } | Should -Be 1

        Remove-PokeAPICache -Confirm:$false

        InModuleScope $ModuleName { $script:PokeAPIResponseCache.Count } | Should -Be 0
    }

    It 'Requests the resource again after the cache was removed' {
        Remove-PokeAPICache -Confirm:$false
        $null = Get-PokeBerry -Id 1

        Should -Invoke -CommandName Invoke-WebRequest -ModuleName $ModuleName -Times 2 -Exactly
    }

    It 'Does not remove the cache with -WhatIf' {
        Remove-PokeAPICache -WhatIf

        InModuleScope $ModuleName { $script:PokeAPIResponseCache.Count } | Should -Be 1
    }

}
