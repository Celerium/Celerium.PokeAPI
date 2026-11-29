function Get-PokePokemonColor {
<#
    .SYNOPSIS
        Gets Pokemon colors from PokeAPI

    .DESCRIPTION
        The Get-PokePokemonColor cmdlet gets Pokemon colors from PokeAPI

        Colors used for sorting Pokemon in a Pokedex. The color listed in the Pokedex is usually the color most apparent or covering each Pokemon body.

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
        Get-PokePokemonColor

        Gets the first 20 Pokemon colors

    .EXAMPLE
        Get-PokePokemonColor -Offset 20 -Limit 100

        Gets the next 100 Pokemon colors after skipping the first 20

    .EXAMPLE
        Get-PokePokemonColor -AllResults

        Gets all of the Pokemon colors using 100 resources per page

    .EXAMPLE
        Get-PokePokemonColor -Id 1

        Gets the Pokemon color with the defined id

    .EXAMPLE
        Get-PokePokemonColor -Name black

        Gets the Pokemon color with the defined name

    .OUTPUTS
        System.Management.Automation.PSCustomObject

        Getting a resource by Id or Name returns the [ PokemonColorDetail ] schema from the PokeAPI OpenAPI spec

        Listing resources returns the [ PaginatedPokemonColorSummaryList ] schema from the PokeAPI OpenAPI spec

    .NOTES
        Endpoint : GET /pokemon-color
        Endpoint : GET /pokemon-color/{id}
        Endpoint : GET /pokemon-color/{name}

    .LINK
        https://celerium.github.io/Celerium.PokeAPI/site/Pokemon/Get-PokePokemonColor.html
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
            'ByAll'  { $ResourceUri = '/pokemon-color' }
            'ById'   { $ResourceUri = "/pokemon-color/$Id" }
            'ByName' { $ResourceUri = "/pokemon-color/$($Name.ToLowerInvariant())" }
        }

        Write-Verbose "[ Get-PokePokemonColor ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        Set-Variable -Name 'Get_PokePokemonColor_Parameters' -Value $PSBoundParameters -Scope Global -Force -Confirm:$false -WhatIf:$false

        Invoke-PokeAPIRequest -Method GET -ResourceUri $ResourceUri -UriFilter $PSBoundParameters -AllResults:$AllResults -NoCache:$NoCache

    }

    end {}

}
