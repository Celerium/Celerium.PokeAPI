<#
    .SYNOPSIS
        Pester tests for the PokeAPI Get-PokeAPIResponse function

    .PARAMETER ModuleName
        The name of the local module to import

    .PARAMETER Version
        The version of the local module to import

    .PARAMETER BuildTarget
        Which version of the module to run tests against

        Allowed values:
            'built', 'notBuilt'

    .EXAMPLE
        Invoke-Pester -Path .\tests\Private\apiCalls\Get-PokeAPIResponse.Tests.ps1 -Output Detailed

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

Describe "Testing [ $CommandName ] function" -Tag @('Get-PokeAPIResponse', 'apiCalls') {

    BeforeEach {
        Remove-PokeAPICache -Confirm:$false

        Mock -ModuleName $ModuleName Invoke-WebRequest {
            [PSCustomObject]@{ RawContentStream = [System.IO.MemoryStream]::new([System.Text.Encoding]::UTF8.GetBytes('{"id":132,"name":"ditto"}')) }
        }
    }

    It 'Converts the JSON response to an object' {
        $Response = Get-PokeAPIResponse -Uri 'https://pokeapi.co/api/v2/pokemon/ditto/'
        $Response.id   | Should -Be 132
        $Response.name | Should -Be 'ditto'
    }

    It 'Sends a GET request with a JSON accept header' {
        $null = Get-PokeAPIResponse -Uri 'https://pokeapi.co/api/v2/pokemon/ditto/'

        Should -Invoke -CommandName Invoke-WebRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter {
            $Method -eq 'Get' -and $Uri -eq 'https://pokeapi.co/api/v2/pokemon/ditto/' -and $Headers['Accept'] -eq 'application/json'
        }
    }

    It 'Decodes the response as UTF-8' {
        Mock -ModuleName $ModuleName Invoke-WebRequest {
            [PSCustomObject]@{ RawContentStream = [System.IO.MemoryStream]::new([System.Text.Encoding]::UTF8.GetBytes('{"name":"Pok' + [char]0x00E9 + ' Ball"}')) }
        }

        (Get-PokeAPIResponse -Uri 'https://pokeapi.co/api/v2/item/1/').name | Should -Be ('Pok' + [char]0x00E9 + ' Ball')
    }

    It 'Uses the cache for repeated requests' {
        $null = Get-PokeAPIResponse -Uri 'https://pokeapi.co/api/v2/pokemon/ditto/'
        $null = Get-PokeAPIResponse -Uri 'https://pokeapi.co/api/v2/pokemon/ditto/'

        Should -Invoke -CommandName Invoke-WebRequest -ModuleName $ModuleName -Times 1 -Exactly
    }

    It 'Returns new objects from the cache so changes do not affect later requests' {
        $First = Get-PokeAPIResponse -Uri 'https://pokeapi.co/api/v2/pokemon/ditto/'
        $First.name = 'changed'

        (Get-PokeAPIResponse -Uri 'https://pokeapi.co/api/v2/pokemon/ditto/').name | Should -Be 'ditto'
    }

    It 'Bypasses the cache with -NoCache without updating it' {
        $null = Get-PokeAPIResponse -Uri 'https://pokeapi.co/api/v2/pokemon/ditto/' -NoCache
        $null = Get-PokeAPIResponse -Uri 'https://pokeapi.co/api/v2/pokemon/ditto/' -NoCache
        $null = Get-PokeAPIResponse -Uri 'https://pokeapi.co/api/v2/pokemon/ditto/'

        Should -Invoke -CommandName Invoke-WebRequest -ModuleName $ModuleName -Times 3 -Exactly
    }

    It 'Requests the resource again when the cached response has expired' {
        $null = Get-PokeAPIResponse -Uri 'https://pokeapi.co/api/v2/pokemon/ditto/'

        InModuleScope $ModuleName {
            $script:PokeAPIResponseCache['https://pokeapi.co/api/v2/pokemon/ditto/'].Expires = [DateTime]::UtcNow.AddMinutes(-1)
        }

        $null = Get-PokeAPIResponse -Uri 'https://pokeapi.co/api/v2/pokemon/ditto/'

        Should -Invoke -CommandName Invoke-WebRequest -ModuleName $ModuleName -Times 2 -Exactly
    }

    It 'Sends the module User-Agent' {
        $null = Get-PokeAPIResponse -Uri 'https://pokeapi.co/api/v2/pokemon/ditto/'

        Should -Invoke -CommandName Invoke-WebRequest -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter { $UserAgent -like 'Celerium.PokeAPI/*' }
    }

    Context 'Retries' {

        BeforeAll {
            Add-FakeHttpException
        }

        BeforeEach {
            Mock -ModuleName $ModuleName Start-Sleep {}
            Mock -ModuleName $ModuleName Write-Warning {}
        }

        It 'Retries a temporary server error & returns the response' {
            $script:TestCallCount = 0
            Mock -ModuleName $ModuleName Invoke-WebRequest {
                $script:TestCallCount++
                if ($script:TestCallCount -eq 1) {
                    $Exception = [FakeHttpException]::new('Service Unavailable')
                    $Exception.Response = [PSCustomObject]@{ StatusCode = 503; Headers = @{} }
                    throw $Exception
                }
                New-TestWebResponse -Content '{"name":"ditto"}'
            }

            (Get-PokeAPIResponse -Uri 'https://pokeapi.co/api/v2/pokemon/ditto/').name | Should -Be 'ditto'
            Should -Invoke -CommandName Invoke-WebRequest -ModuleName $ModuleName -Times 2 -Exactly
            Should -Invoke -CommandName Start-Sleep -ModuleName $ModuleName -Times 1 -Exactly
        }

        It 'Respects the Retry-After header of a rate limited request' {
            $script:TestCallCount = 0
            Mock -ModuleName $ModuleName Invoke-WebRequest {
                $script:TestCallCount++
                if ($script:TestCallCount -eq 1) {
                    $Exception = [FakeHttpException]::new('Too Many Requests')
                    $Exception.Response = [PSCustomObject]@{ StatusCode = 429; Headers = @{ 'Retry-After' = '7' } }
                    throw $Exception
                }
                New-TestWebResponse -Content '{"name":"ditto"}'
            }

            $null = Get-PokeAPIResponse -Uri 'https://pokeapi.co/api/v2/pokemon/ditto/'
            Should -Invoke -CommandName Start-Sleep -ModuleName $ModuleName -Times 1 -Exactly -ParameterFilter { $Seconds -eq 7 }
        }

        It 'Does not retry a request that was not found' {
            Mock -ModuleName $ModuleName Invoke-WebRequest {
                $Exception = [FakeHttpException]::new('Not Found')
                $Exception.Response = [PSCustomObject]@{ StatusCode = 404; Headers = @{} }
                throw $Exception
            }

            { Get-PokeAPIResponse -Uri 'https://pokeapi.co/api/v2/pokemon/missing/' } | Should -Throw
            Should -Invoke -CommandName Invoke-WebRequest -ModuleName $ModuleName -Times 1 -Exactly
            Should -Invoke -CommandName Start-Sleep -ModuleName $ModuleName -Times 0 -Exactly
        }

        It 'Stops after the maximum number of attempts' {
            Mock -ModuleName $ModuleName Invoke-WebRequest { throw 'The connection was closed' }

            { Get-PokeAPIResponse -Uri 'https://pokeapi.co/api/v2/pokemon/ditto/' } | Should -Throw
            Should -Invoke -CommandName Invoke-WebRequest -ModuleName $ModuleName -Times 3 -Exactly
        }

        It 'Does not cache a failed request' {
            Mock -ModuleName $ModuleName Invoke-WebRequest { throw 'The connection was closed' }

            { Get-PokeAPIResponse -Uri 'https://pokeapi.co/api/v2/pokemon/ditto/' } | Should -Throw
            InModuleScope $ModuleName { $script:PokeAPIResponseCache.Count } | Should -Be 0
        }

    }

}
