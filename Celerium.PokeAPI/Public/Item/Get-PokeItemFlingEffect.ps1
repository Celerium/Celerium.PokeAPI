function Get-PokeItemFlingEffect {
<#
    .SYNOPSIS
        Gets item fling effects from PokeAPI

    .DESCRIPTION
        The Get-PokeItemFlingEffect cmdlet gets item fling effects from PokeAPI

        The various effects of the move "Fling" when used with different items.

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
        Get-PokeItemFlingEffect

        Gets the first 20 item fling effects

    .EXAMPLE
        Get-PokeItemFlingEffect -Offset 20 -Limit 100

        Gets the next 100 item fling effects after skipping the first 20

    .EXAMPLE
        Get-PokeItemFlingEffect -AllResults

        Gets all of the item fling effects using 100 resources per page

    .EXAMPLE
        Get-PokeItemFlingEffect -Id 1

        Gets the item fling effect with the defined id

    .EXAMPLE
        Get-PokeItemFlingEffect -Name badly-poison

        Gets the item fling effect with the defined name

    .OUTPUTS
        System.Management.Automation.PSCustomObject

        Getting a resource by Id or Name returns the [ ItemFlingEffectDetail ] schema from the PokeAPI OpenAPI spec

        Listing resources returns the [ PaginatedItemFlingEffectSummaryList ] schema from the PokeAPI OpenAPI spec

    .NOTES
        Endpoint : GET /item-fling-effect
        Endpoint : GET /item-fling-effect/{id}
        Endpoint : GET /item-fling-effect/{name}

    .LINK
        https://celerium.github.io/Celerium.PokeAPI/site/Item/Get-PokeItemFlingEffect.html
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
            'ByAll'  { $ResourceUri = '/item-fling-effect' }
            'ById'   { $ResourceUri = "/item-fling-effect/$Id" }
            'ByName' { $ResourceUri = "/item-fling-effect/$($Name.ToLowerInvariant())" }
        }

        Write-Verbose "[ Get-PokeItemFlingEffect ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        Set-Variable -Name 'Get_PokeItemFlingEffect_Parameters' -Value $PSBoundParameters -Scope Global -Force -Confirm:$false -WhatIf:$false

        Invoke-PokeAPIRequest -Method GET -ResourceUri $ResourceUri -UriFilter $PSBoundParameters -AllResults:$AllResults -NoCache:$NoCache

    }

    end {}

}
