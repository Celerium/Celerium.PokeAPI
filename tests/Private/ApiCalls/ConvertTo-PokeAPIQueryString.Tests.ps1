<#
    .SYNOPSIS
        Pester tests for the PokeAPI ConvertTo-PokeAPIQueryString function

    .PARAMETER ModuleName
        The name of the local module to import

    .PARAMETER Version
        The version of the local module to import

    .PARAMETER BuildTarget
        Which version of the module to run tests against

        Allowed values:
            'built', 'notBuilt'

    .EXAMPLE
        Invoke-Pester -Path .\tests\Private\apiCalls\ConvertTo-PokeAPIQueryString.Tests.ps1 -Output Detailed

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

Describe "Testing [ $CommandName ] function" -Tag @('ConvertTo-PokeAPIQueryString', 'apiCalls') {

    BeforeEach {
        Add-PokeAPIBaseURI
    }

    It 'Returns the resource uri with a trailing slash and no query when there are no filters' {
        (ConvertTo-PokeAPIQueryString -ResourceUri '/pokemon').Uri.AbsoluteUri | Should -Be 'https://pokeapi.co/api/v2/pokemon/'
    }

    It 'Does not double the trailing slash' {
        (ConvertTo-PokeAPIQueryString -ResourceUri '/pokemon/1/').Uri.AbsoluteUri | Should -Be 'https://pokeapi.co/api/v2/pokemon/1/'
    }

    It 'Converts Limit and Offset to lowercase query parameters' {
        $UriFilter = @{ Offset = 20; Limit = 100 }
        (ConvertTo-PokeAPIQueryString -UriFilter $UriFilter -ResourceUri '/pokemon').Uri.AbsoluteUri | Should -Be 'https://pokeapi.co/api/v2/pokemon/?limit=100&offset=20'
    }

    It 'Allows an Offset of 0' {
        (ConvertTo-PokeAPIQueryString -UriFilter @{ Offset = 0 } -ResourceUri '/pokemon').Uri.Query | Should -Be '?offset=0'
    }

    It 'Converts Query to the q query parameter' {
        (ConvertTo-PokeAPIQueryString -UriFilter @{ Query = 'pika chu' } -ResourceUri '/pokemon').Uri.Query | Should -Be '?q=pika%20chu'
    }

    It 'Ignores parameters that are not query parameters' {
        $UriFilter = @{ Id = 1; Name = 'ditto'; AllPages = $true; NoCache = $true; Verbose = $true; ErrorAction = 'Stop' }
        (ConvertTo-PokeAPIQueryString -UriFilter $UriFilter -ResourceUri '/pokemon').Uri.Query | Should -BeNullOrEmpty
    }

    It 'Accepts the filter from the pipeline' {
        (@{ Limit = 5 } | ConvertTo-PokeAPIQueryString -ResourceUri '/berry').Uri.AbsoluteUri | Should -Be 'https://pokeapi.co/api/v2/berry/?limit=5'
    }

    It 'Uses a custom base URI' {
        Add-PokeAPIBaseURI -BaseURI 'https://pokeapi.example.com/api/v2/'
        (ConvertTo-PokeAPIQueryString -ResourceUri '/pokemon').Uri.AbsoluteUri | Should -Be 'https://pokeapi.example.com/api/v2/pokemon/'
    }

}
