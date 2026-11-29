function Get-PokeGamePokedex {
<#
    .SYNOPSIS
        Gets game pokedexes from PokeAPI

    .DESCRIPTION
        The Get-PokeGamePokedex cmdlet gets game pokedexes from PokeAPI

        A Pokedex is a handheld electronic encyclopedia device; one which is capable of recording and retaining information of the various Pokemon in a given region with the exception of the national dex and some smaller dexes related to portions of a region.

    .PARAMETER Id
        Defines id of the resource

    .PARAMETER Name
        Defines name of the resource

    .PARAMETER Offset
        Defines the resource to start from when listing resources

        By default the list starts at the first resource

    .PARAMETER Limit
        Defines the amount of resources to return with each page

        By default only 20 resources are returned

    .PARAMETER AllResults
        Returns all resources from an endpoint by following each next page link

        If the Limit parameter is not defined then 100 resources are requested per page

    .PARAMETER Query
        Defines a case-insensitive search applied to the name of the resources

        This is only available on a self-hosted PokeAPI and is not supported by pokeapi.co

    .PARAMETER NoCache
        Bypasses the in-memory response cache and requests the resource from PokeAPI

        By default successful responses are cached for one hour

    .EXAMPLE
        Get-PokeGamePokedex

        Gets the first 20 game pokedexes

    .EXAMPLE
        Get-PokeGamePokedex -Offset 20 -Limit 100

        Gets the next 100 game pokedexes after skipping the first 20

    .EXAMPLE
        Get-PokeGamePokedex -AllResults

        Gets all of the game pokedexes using 100 resources per page

    .EXAMPLE
        Get-PokeGamePokedex -Id 1

        Gets the game pokedex with the defined id

    .EXAMPLE
        Get-PokeGamePokedex -Name national

        Gets the game pokedex with the defined name

    .OUTPUTS
        System.Management.Automation.PSCustomObject

        Getting a resource by Id or Name returns the [ PokedexDetail ] schema from the PokeAPI OpenAPI spec

        Listing resources returns the [ PaginatedPokedexSummaryList ] schema from the PokeAPI OpenAPI spec

    .NOTES
        Endpoint : GET /pokedex
        Endpoint : GET /pokedex/{id}
        Endpoint : GET /pokedex/{name}

    .LINK
        https://celerium.github.io/Celerium.PokeAPI/site/Game/Get-PokeGamePokedex.html
#>

    [CmdletBinding(DefaultParameterSetName = 'ByAll')]
    Param (
        [Parameter(Mandatory = $true, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true, ParameterSetName = 'ById')]
        [ValidateRange(1, [Int]::MaxValue)]
        [Int]$Id,

        [Parameter(Mandatory = $true, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true, ParameterSetName = 'ByName')]
        [ValidatePattern('^[A-Za-z0-9-]+$')]
        [string]$Name,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateRange(0, [Int]::MaxValue)]
        [Int]$Offset,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateRange(1, [Int]::MaxValue)]
        [Int]$Limit,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [Alias('AllPages')]
        [Switch]$AllResults,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateNotNullOrEmpty()]
        [string]$Query,

        [Parameter(Mandatory = $false)]
        [Switch]$NoCache
    )

    begin {}

    process {

        switch ($PSCmdlet.ParameterSetName) {
            'ByAll'  { $ResourceUri = '/pokedex' }
            'ById'   { $ResourceUri = "/pokedex/$Id" }
            'ByName' { $ResourceUri = "/pokedex/$($Name.ToLowerInvariant())" }
        }

        Write-Verbose "[ Get-PokeGamePokedex ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        Set-Variable -Name 'Get_PokeGamePokedex_Parameters' -Value $PSBoundParameters -Scope Global -Force -Confirm:$false -WhatIf:$false

        Invoke-PokeAPIRequest -Method GET -ResourceUri $ResourceUri -UriFilter $PSBoundParameters -AllResults:$AllResults -NoCache:$NoCache

    }

    end {}

}
