<#
    .SYNOPSIS
        Pester tests that make live requests to PokeAPI

    .DESCRIPTION
        These tests are tagged 'Live' and only run when requested with
        build\Invoke-PesterTests.ps1 -IncludeTag Live -ExcludeTag Online

        Only GET requests are sent (about 12, spaced 500 ms apart). PokeAPI needs no API key,
        the optional POKEAPI_BASE_URI environment variable points the tests at a self-hosted PokeAPI

    .PARAMETER ModuleName
        The name of the local module to import

    .PARAMETER Version
        The version of the local module to import

    .PARAMETER BuildTarget
        Which version of the module to run tests against

        Allowed values:
            'built', 'notBuilt'

    .EXAMPLE
        Invoke-Pester -Path .\tests\Public\Live.Tests.ps1 -Output Detailed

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
    # The optional POKEAPI_BASE_URI environment variable is kept so a self-hosted PokeAPI can be tested
    Import-TestModule -ModuleName $ModuleName -Version $Version -BuildTarget $BuildTarget -KeepEnvironment
    $LiveBaseUri = if ($env:POKEAPI_BASE_URI) { $env:POKEAPI_BASE_URI } else { 'https://pokeapi.co/api/v2' }

}

AfterAll {
    Remove-Module -Name $ModuleName -Force -ErrorAction SilentlyContinue
}

Describe 'Testing the PokeAPI functions against PokeAPI' -Tag @('Live') {

    BeforeEach {
        Add-PokeAPIBaseURI -BaseURI $LiveBaseUri
        Remove-PokeAPICache -Confirm:$false
    }

    AfterEach {
        # PokeAPI is a free service with fair use limits, about 12 GET requests are sent in total
        Start-Sleep -Milliseconds 500
    }

    It 'Gets a resource by name' {
        $Pokemon = Get-PokePokemon -Name ditto
        $Pokemon.id   | Should -Be 132
        $Pokemon.name | Should -Be 'ditto'
    }

    It 'Gets a resource by id' {
        (Get-PokePokemon -Id 132).name | Should -Be 'ditto'
    }

    It 'Gets a page of resources' {
        $Page = Get-PokePokemon -Limit 3 -Offset 0
        $Page.count | Should -BeGreaterThan 1000
        @($Page.results).Count | Should -Be 3
        $Page.results[0].name | Should -Be 'bulbasaur'
    }

    It 'Gets all resources by following the next links' {
        $Languages = Get-PokeLanguage -Limit 5 -AllResults
        @($Languages.results).Count | Should -Be $Languages.count
    }

    It 'Gets pokemon encounters' {
        @(Get-PokePokemonEncounter -Name ditto).Count | Should -BeGreaterThan 0
    }

    It 'Gets the list of endpoints' {
        (Get-PokeEndpoint).name | Should -Contain 'pokemon'
    }

    It 'Gets the deployment metadata' {
        (Get-PokeMeta).hash | Should -Not -BeNullOrEmpty
    }

    It 'Decodes accented characters' {
        $English = (Get-PokeItem -Name poke-ball).names | Where-Object { $_.language.name -eq 'en' }
        $English.name | Should -Be ('Pok' + [char]0x00E9 + ' Ball')
    }

    It 'Writes an error when the resource does not exist' {
        { Get-PokePokemon -Name notapokemon -ErrorAction Stop -WarningAction SilentlyContinue } | Should -Throw '*not found*'
    }

    It 'Gets the connection details' {
        (Get-PokeAPIMetaData).StatusCode | Should -Be 200
    }

}
