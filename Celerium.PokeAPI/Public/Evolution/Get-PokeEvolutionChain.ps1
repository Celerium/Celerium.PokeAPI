function Get-PokeEvolutionChain {
<#
    .SYNOPSIS
        Gets evolution chains from PokeAPI

    .DESCRIPTION
        The Get-PokeEvolutionChain cmdlet gets evolution chains from PokeAPI

        Evolution chains are essentially family trees. They start with the lowest stage within a family and detail evolution conditions for each as well as Pokemon they can evolve into up through the hierarchy.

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
        Get-PokeEvolutionChain

        Gets the first 20 evolution chains

    .EXAMPLE
        Get-PokeEvolutionChain -Offset 20 -Limit 100

        Gets the next 100 evolution chains after skipping the first 20

    .EXAMPLE
        Get-PokeEvolutionChain -AllResults

        Gets all of the evolution chains using 100 resources per page

    .EXAMPLE
        Get-PokeEvolutionChain -Id 1

        Gets the evolution chain with the defined id

    .OUTPUTS
        System.Management.Automation.PSCustomObject

        Getting a resource by Id or Name returns the [ EvolutionChainDetail ] schema from the PokeAPI OpenAPI spec

        Listing resources returns the [ PaginatedEvolutionChainSummaryList ] schema from the PokeAPI OpenAPI spec

    .NOTES
        Endpoint : GET /evolution-chain
        Endpoint : GET /evolution-chain/{id}

    .LINK
        https://celerium.github.io/Celerium.PokeAPI/site/Evolution/Get-PokeEvolutionChain.html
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
            'ByAll'  { $ResourceUri = '/evolution-chain' }
            'ById'   { $ResourceUri = "/evolution-chain/$Id" }
        }

        Write-Verbose "[ Get-PokeEvolutionChain ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        Set-Variable -Name 'Get_PokeEvolutionChain_Parameters' -Value $PSBoundParameters -Scope Global -Force -Confirm:$false -WhatIf:$false

        Invoke-PokeAPIRequest -Method GET -ResourceUri $ResourceUri -UriFilter $PSBoundParameters -AllResults:$AllResults -NoCache:$NoCache

    }

    end {}

}
