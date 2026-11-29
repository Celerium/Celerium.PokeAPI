<#
    .SYNOPSIS
        Pester tests for the PokeAPI Get-PokeAPIMetaData function

    .PARAMETER ModuleName
        The name of the local module to import

    .PARAMETER Version
        The version of the local module to import

    .PARAMETER BuildTarget
        Which version of the module to run tests against

        Allowed values:
            'built', 'notBuilt'

    .EXAMPLE
        Invoke-Pester -Path .\tests\Private\apiCalls\Get-PokeAPIMetaData.Tests.ps1 -Output Detailed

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

Describe "Testing [ $CommandName ] function" -Tag @('Get-PokeAPIMetaData', 'apiCalls') {

    BeforeEach {
        Add-PokeAPIBaseURI
    }

    It 'Returns the response details of a successful request' {
        Mock -ModuleName $ModuleName Invoke-WebRequest {
            [PSCustomObject]@{
                StatusCode          = 200
                StatusDescription   = 'OK'
                BaseResponse        = [PSCustomObject]@{ ResponseUri = [uri]'https://pokeapi.co/api/v2/' }
            }
        }

        $MetaData = Get-PokeAPIMetaData
        $MetaData.StatusCode    | Should -Be 200
        $MetaData.ResponseUri   | Should -Be 'https://pokeapi.co/api/v2/'
        $MetaData.ResponsePort  | Should -Be 443

        Should -Invoke -CommandName Invoke-WebRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter { $Uri -eq 'https://pokeapi.co/api/v2/' }
    }

    It 'Supports the response of PowerShell 7' {
        Mock -ModuleName $ModuleName Invoke-WebRequest {
            [PSCustomObject]@{
                StatusCode          = 200
                StatusDescription   = 'OK'
                BaseResponse        = [PSCustomObject]@{ RequestMessage = [PSCustomObject]@{ RequestUri = [uri]'https://pokeapi.co/api/v2/' } }
            }
        }

        (Get-PokeAPIMetaData).ResponseUri | Should -Be 'https://pokeapi.co/api/v2/'
    }

    It 'Uses the defined base URI' {
        Mock -ModuleName $ModuleName Invoke-WebRequest {
            [PSCustomObject]@{ StatusCode = 200; StatusDescription = 'OK'; BaseResponse = [PSCustomObject]@{ ResponseUri = [uri]$Uri } }
        }

        $null = Get-PokeAPIMetaData -BaseURI 'https://pokeapi.example.com/api/v2'

        Should -Invoke -CommandName Invoke-WebRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter { $Uri -eq 'https://pokeapi.example.com/api/v2/' }
    }

    It 'Returns the failure details when the request fails' {
        Mock -ModuleName $ModuleName Invoke-WebRequest { throw 'The connection was closed' }

        $MetaData = Get-PokeAPIMetaData
        $MetaData.Message   | Should -BeLike '*connection was closed*'
        $MetaData.URI       | Should -Be 'https://pokeapi.co/api/v2/'
        $MetaData.StatusCode | Should -BeNullOrEmpty
    }

}
