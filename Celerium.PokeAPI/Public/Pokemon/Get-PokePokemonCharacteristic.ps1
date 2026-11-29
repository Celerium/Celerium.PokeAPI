function Get-PokePokemonCharacteristic {
<#
    .SYNOPSIS
        Gets Pokemon characteristics from PokeAPI

    .DESCRIPTION
        The Get-PokePokemonCharacteristic cmdlet gets Pokemon characteristics from PokeAPI

        Characteristics indicate which stat contains a Pokemon highest IV. A Pokemon has exactly one Characteristic, which depends on its IVs in a certain way.

    .PARAMETER Id
        Defines id of the resource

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
        Get-PokePokemonCharacteristic

        Gets the first 20 Pokemon characteristics

    .EXAMPLE
        Get-PokePokemonCharacteristic -Offset 20 -Limit 100

        Gets the next 100 Pokemon characteristics after skipping the first 20

    .EXAMPLE
        Get-PokePokemonCharacteristic -AllResults

        Gets all of the Pokemon characteristics using 100 resources per page

    .EXAMPLE
        Get-PokePokemonCharacteristic -Id 1

        Gets the Pokemon characteristic with the defined id

    .OUTPUTS
        System.Management.Automation.PSCustomObject

        Getting a resource by Id or Name returns the [ CharacteristicDetail ] schema from the PokeAPI OpenAPI spec

        Listing resources returns the [ PaginatedCharacteristicSummaryList ] schema from the PokeAPI OpenAPI spec

    .NOTES
        Endpoint : GET /characteristic
        Endpoint : GET /characteristic/{id}

    .LINK
        https://celerium.github.io/Celerium.PokeAPI/site/Pokemon/Get-PokePokemonCharacteristic.html
#>

    [CmdletBinding(DefaultParameterSetName = 'ByAll')]
    Param (
        [Parameter(Mandatory = $true, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true, ParameterSetName = 'ById')]
        [ValidateRange(1, [Int]::MaxValue)]
        [Int]$Id,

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
            'ByAll'  { $ResourceUri = '/characteristic' }
            'ById'   { $ResourceUri = "/characteristic/$Id" }
        }

        Write-Verbose "[ Get-PokePokemonCharacteristic ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        Set-Variable -Name 'Get_PokePokemonCharacteristic_Parameters' -Value $PSBoundParameters -Scope Global -Force -Confirm:$false -WhatIf:$false

        Invoke-PokeAPIRequest -Method GET -ResourceUri $ResourceUri -UriFilter $PSBoundParameters -AllResults:$AllResults -NoCache:$NoCache

    }

    end {}

}
