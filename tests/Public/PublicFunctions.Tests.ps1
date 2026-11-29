<#
    .SYNOPSIS
        Pester tests for the public PokeAPI functions

    .DESCRIPTION
        Every endpoint listed in docs\Endpoints.csv is called with the example from the CSV
        and the requested uri is compared with the endpoint documented by PokeAPI.

        No requests are made to PokeAPI as Invoke-WebRequest is mocked.

    .PARAMETER ModuleName
        The name of the local module to import

    .PARAMETER Version
        The version of the local module to import

    .PARAMETER BuildTarget
        Which version of the module to run tests against

        Allowed values:
            'built', 'notBuilt'

    .EXAMPLE
        Invoke-Pester -Path .\tests\Public\PublicFunctions.Tests.ps1 -Output Detailed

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

BeforeDiscovery {

    $TestsPath = $PSScriptRoot
    while ((Split-Path -Path $TestsPath -Leaf) -ne 'tests') { $TestsPath = Split-Path -Path $TestsPath -Parent }

    $PublicRows = Import-Csv -Path (Join-Path -Path (Split-Path -Path $TestsPath -Parent) -ChildPath 'docs/endpoints.csv') | Where-Object { $_.Category -ne 'Internal' }

    $EndpointCases = foreach ($Row in $PublicRows) {

        $IdValue    = if ($Row.Example -match '-Id (\S+)') { $Matches[1] }
        $NameValue  = if ($Row.Example -match '-Name (\S+)') { $Matches[1].ToLower() }
        $Path       = $Row.EndpointUri.Replace('{id}', $IdValue).Replace('{name}', $NameValue)

        @{
            Function    = $Row.Function
            Example     = $Row.Example
            Expected    = 'https://pokeapi.co/api/v2' + $Path.TrimEnd('/') + '/'
        }

    }

    $FunctionCases      = $PublicRows | Select-Object -ExpandProperty Function -Unique | ForEach-Object { @{ Function = $_ } }
    $NamedCases         = $FunctionCases | Where-Object { (Get-Content -Path (Join-Path -Path (Split-Path -Path $TestsPath -Parent) -ChildPath "$ModuleName/Public/*/$($_.Function).ps1") -Raw) -match '\[string\]\$Name' }
    $IdCases            = $FunctionCases | Where-Object { (Get-Content -Path (Join-Path -Path (Split-Path -Path $TestsPath -Parent) -ChildPath "$ModuleName/Public/*/$($_.Function).ps1") -Raw) -match '\[Int\]\$Id' }
    $ListCases          = $FunctionCases | Where-Object { (Get-Content -Path (Join-Path -Path (Split-Path -Path $TestsPath -Parent) -ChildPath "$ModuleName/Public/*/$($_.Function).ps1") -Raw) -match '\[Switch\]\$AllResults' }

}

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

Describe 'Testing the public PokeAPI functions' -Tag @('Public') {

    BeforeEach {
        Add-PokeAPIBaseURI
        Remove-PokeAPICache -Confirm:$false

        Mock -ModuleName $ModuleName Invoke-WebRequest {
            [PSCustomObject]@{ RawContentStream = [System.IO.MemoryStream]::new([System.Text.Encoding]::UTF8.GetBytes('{"count":0,"next":null,"previous":null,"results":[]}')) }
        }
    }

    Context 'Endpoints' {

        It '[ <Example> ] requests [ <Expected> ]' -ForEach $EndpointCases {
            $null = & ([scriptblock]::Create($Example))

            Should -Invoke -CommandName Invoke-WebRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter { $Uri -eq $Expected }
        }

    }

    Context 'Command naming' {

        It '[ <Function> ] is exported and is named Get-Poke*' -ForEach $FunctionCases {
            $Function | Should -BeLike 'Get-Poke*'
            Get-Command -Name $Function -Module $ModuleName | Should -Not -BeNullOrEmpty
        }

        It 'Does not export commands for HTTP methods that PokeAPI does not support' {
            Get-Command -Module $ModuleName -CommandType Function | Where-Object { $_.Name -match '^(New|Set)-Poke' } | Should -BeNullOrEmpty
        }

    }

    Context 'Parameter validation' {

        It '[ <Function> ] does not accept an Id lower than 1' -ForEach $IdCases {
            { & $Function -Id 0 } | Should -Throw
        }

        It '[ <Function> ] does not accept a Name with characters PokeAPI blocks' -ForEach $NamedCases {
            { & $Function -Name 'mr.mime' } | Should -Throw
            { & $Function -Name 'mr mime' } | Should -Throw
            { & $Function -Name '' } | Should -Throw
        }

        It '[ <Function> ] does not accept a Limit lower than 1 or a negative Offset' -ForEach $ListCases {
            { & $Function -Limit 0 } | Should -Throw
            { & $Function -Offset -1 } | Should -Throw
        }

        It '[ <Function> ] accepts an Offset of 0' -ForEach $ListCases {
            { & $Function -Offset 0 } | Should -Not -Throw
            Should -Invoke -CommandName Invoke-WebRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter { $Uri -like '*?offset=0' }
        }

        It '[ <Function> ] does not allow Id and Name together' -ForEach $NamedCases {
            { & $Function -Id 1 -Name 'ditto' } | Should -Throw
        }

    }

    Context 'Parameters' {

        It 'Name is sent in lowercase' {
            $null = Get-PokePokemon -Name 'DiTTo'
            Should -Invoke -CommandName Invoke-WebRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter { $Uri -eq 'https://pokeapi.co/api/v2/pokemon/ditto/' }
        }

        It 'Name is accepted from the pipeline by property name' {
            $null = [PSCustomObject]@{ name = 'ditto' } | Get-PokePokemon
            Should -Invoke -CommandName Invoke-WebRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter { $Uri -eq 'https://pokeapi.co/api/v2/pokemon/ditto/' }
        }

        It 'Id is accepted from the pipeline' {
            $null = 1, 2 | Get-PokePokemon
            Should -Invoke -CommandName Invoke-WebRequest -ModuleName $ModuleName -Times 2 -Exactly
        }

        It 'Limit and Offset are sent as query parameters' {
            $null = Get-PokePokemon -Limit 100 -Offset 151
            Should -Invoke -CommandName Invoke-WebRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter { $Uri -eq 'https://pokeapi.co/api/v2/pokemon/?limit=100&offset=151' }
        }

        It 'Query is sent as the q query parameter' {
            $null = Get-PokePokemon -Query 'pika'
            Should -Invoke -CommandName Invoke-WebRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter { $Uri -eq 'https://pokeapi.co/api/v2/pokemon/?q=pika' }
        }

        It 'AllResults requests 100 resources per page' {
            $null = Get-PokePokemon -AllResults
            Should -Invoke -CommandName Invoke-WebRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter { $Uri -eq 'https://pokeapi.co/api/v2/pokemon/?limit=100' }
        }

        It 'AllPages is kept as an alias of AllResults' {
            $null = Get-PokePokemon -AllPages
            Should -Invoke -CommandName Invoke-WebRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter { $Uri -eq 'https://pokeapi.co/api/v2/pokemon/?limit=100' }
        }

        It 'Responses are cached unless NoCache is used' {
            $null = Get-PokePokemon -Id 1
            $null = Get-PokePokemon -Id 1
            $null = Get-PokePokemon -Id 1 -NoCache
            Should -Invoke -CommandName Invoke-WebRequest -ModuleName $ModuleName -Times 2 -Exactly
        }

        It 'Uses a custom base URI' {
            Add-PokeAPIBaseURI -BaseURI 'https://pokeapi.example.com/api/v2'
            $null = Get-PokeBerry -Id 1
            Should -Invoke -CommandName Invoke-WebRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter { $Uri -eq 'https://pokeapi.example.com/api/v2/berry/1/' }
        }

        It 'Get-PokePokemonEncounter returns every item of a response that is a JSON array' {
            Mock -ModuleName $ModuleName Invoke-WebRequest {
                [PSCustomObject]@{ RawContentStream = [System.IO.MemoryStream]::new([System.Text.Encoding]::UTF8.GetBytes('[{"location_area":{"name":"a"}},{"location_area":{"name":"b"}}]')) }
            }

            @(Get-PokePokemonEncounter -Name ditto).Count | Should -Be 2
        }

        It 'Get-PokeEndpoint returns the name and url of every endpoint' {
            Mock -ModuleName $ModuleName Invoke-WebRequest {
                [PSCustomObject]@{ RawContentStream = [System.IO.MemoryStream]::new([System.Text.Encoding]::UTF8.GetBytes('{"ability":"https://pokeapi.co/api/v2/ability/","berry":"https://pokeapi.co/api/v2/berry/"}')) }
            }

            $Endpoints = @(Get-PokeEndpoint)
            $Endpoints.Count    | Should -Be 2
            $Endpoints[1].name  | Should -Be 'berry'
            $Endpoints[1].url   | Should -Be 'https://pokeapi.co/api/v2/berry/'
        }

    }

}
