<#
    .SYNOPSIS
        Pester tests for the PokeAPI Invoke-PokeAPIRequest function

    .PARAMETER ModuleName
        The name of the local module to import

    .PARAMETER Version
        The version of the local module to import

    .PARAMETER BuildTarget
        Which version of the module to run tests against

        Allowed values:
            'built', 'notBuilt'

    .EXAMPLE
        Invoke-Pester -Path .\tests\Private\apiCalls\Invoke-PokeAPIRequest.Tests.ps1 -Output Detailed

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

Describe "Testing [ $CommandName ] function" -Tag @('Invoke-PokeAPIRequest', 'apiCalls') {

    BeforeEach {
        Add-PokeAPIBaseURI
        Remove-PokeAPICache -Confirm:$false
    }

    Context 'Single requests' {

        BeforeEach {
            Mock -ModuleName $ModuleName Invoke-WebRequest {
                [PSCustomObject]@{ RawContentStream = [System.IO.MemoryStream]::new([System.Text.Encoding]::UTF8.GetBytes('{"id":132,"name":"ditto"}')) }
            }
        }

        It 'Returns the response of the requested resource' {
            $Response = Invoke-PokeAPIRequest -ResourceUri '/pokemon/ditto'
            $Response.name | Should -Be 'ditto'

            Should -Invoke -CommandName Invoke-WebRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter { $Uri -eq 'https://pokeapi.co/api/v2/pokemon/ditto/' }
        }

        It 'Adds the Limit and Offset filters to the request' {
            $null = Invoke-PokeAPIRequest -ResourceUri '/pokemon' -UriFilter @{ Limit = 5; Offset = 10; Id = 1 }

            Should -Invoke -CommandName Invoke-WebRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter { $Uri -eq 'https://pokeapi.co/api/v2/pokemon/?limit=5&offset=10' }
        }

        It 'Only allows the GET method' {
            { Invoke-PokeAPIRequest -Method POST -ResourceUri '/pokemon' } | Should -Throw
        }

        It 'Sets the global debugging variables' {
            $null = Invoke-PokeAPIRequest -ResourceUri '/pokemon/ditto'

            $global:Invoke_PokeAPIRequest_Parameters.Uri | Should -Be 'https://pokeapi.co/api/v2/pokemon/ditto/'
        }

    }

    Context 'AllResults' {

        BeforeEach {
            Mock -ModuleName $ModuleName Invoke-WebRequest {
                $Json = switch -Wildcard ($Uri) {
                    '*offset=2*' { '{"count":3,"next":null,"previous":"https://pokeapi.co/api/v2/pokemon/?limit=2","results":[{"name":"c","url":"u3"}]}' }
                    default      { '{"count":3,"next":"https://pokeapi.co/api/v2/pokemon/?offset=2&limit=2","previous":null,"results":[{"name":"a","url":"u1"},{"name":"b","url":"u2"}]}' }
                }
                [PSCustomObject]@{ RawContentStream = [System.IO.MemoryStream]::new([System.Text.Encoding]::UTF8.GetBytes($Json)) }
            }
        }

        It 'Follows the next links and combines every result' {
            $Response = Invoke-PokeAPIRequest -ResourceUri '/pokemon' -UriFilter @{ Limit = 2 } -AllResults

            $Response.count          | Should -Be 3
            @($Response.results).Count | Should -Be 3
            $Response.results.name   | Should -Be @('a', 'b', 'c')
            $Response.next           | Should -BeNullOrEmpty
            $Response.previous       | Should -BeNullOrEmpty

            Should -Invoke -CommandName Invoke-WebRequest -ModuleName $ModuleName -Times 2 -Exactly
        }

        It 'Requests 100 resources per page when Limit is not defined' {
            $null = Invoke-PokeAPIRequest -ResourceUri '/pokemon' -AllPages

            Should -Invoke -CommandName Invoke-WebRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter { $Uri -eq 'https://pokeapi.co/api/v2/pokemon/?limit=100' }
        }

        It 'Does not change the filter that was passed in' {
            $UriFilter = @{ Offset = 0 }
            $null = Invoke-PokeAPIRequest -ResourceUri '/pokemon' -UriFilter $UriFilter -AllPages

            $UriFilter.ContainsKey('Limit') | Should -BeFalse
        }

        It 'Stops when a next link was already requested' {
            Mock -ModuleName $ModuleName Invoke-WebRequest {
                [PSCustomObject]@{ RawContentStream = [System.IO.MemoryStream]::new([System.Text.Encoding]::UTF8.GetBytes('{"count":1,"next":"https://pokeapi.co/api/v2/pokemon/?limit=100","previous":null,"results":[{"name":"a"}]}')) }
            }

            $Response = Invoke-PokeAPIRequest -ResourceUri '/pokemon' -AllResults
            @($Response.results).Count | Should -Be 1
        }

    }

    Context 'Errors' {

        BeforeEach {
            # Retries of temporary failures do not wait in unit tests
            Mock -ModuleName $ModuleName Start-Sleep {}
        }

        It 'Writes a rate limited error after the retries of a 429 response' {
            Mock -ModuleName $ModuleName Invoke-WebRequest {
                $Exception = [System.Exception]::new('Response status code does not indicate success: 429 (Too Many Requests).')
                $Exception | Add-Member -NotePropertyName Response -NotePropertyValue ([PSCustomObject]@{ StatusCode = 429; Headers = @{} }) -Force
                throw $Exception
            }

            { Invoke-PokeAPIRequest -ResourceUri '/pokemon/ditto' -ErrorAction Stop -WarningAction SilentlyContinue } | Should -Throw '*rate limited*'
            Should -Invoke -CommandName Invoke-WebRequest -ModuleName $ModuleName -Times 3 -Exactly
        }

        It 'Writes a not found error for a 404 response' {
            Mock -ModuleName $ModuleName Invoke-WebRequest {
                $Exception = [System.Exception]::new('Response status code does not indicate success: 404 (Not Found).')
                $Exception | Add-Member -NotePropertyName Response -NotePropertyValue ([PSCustomObject]@{ StatusCode = 404 }) -Force
                throw $Exception
            }

            { Invoke-PokeAPIRequest -ResourceUri '/pokemon/missing' -ErrorAction Stop -WarningAction SilentlyContinue } | Should -Throw '*not found*'
        }

        It 'Writes an error for any other failure' {
            Mock -ModuleName $ModuleName Invoke-WebRequest { throw 'The connection was closed' }

            { Invoke-PokeAPIRequest -ResourceUri '/pokemon/ditto' -ErrorAction Stop -WarningAction SilentlyContinue } | Should -Throw '*connection was closed*'
        }

    }

}
