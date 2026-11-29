function Get-PokeContestEffect {
<#
    .SYNOPSIS
        Gets contest effects from PokeAPI

    .DESCRIPTION
        The Get-PokeContestEffect cmdlet gets contest effects from PokeAPI

        Contest effects refer to the effects of moves when used in contests.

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
        Get-PokeContestEffect

        Gets the first 20 contest effects

    .EXAMPLE
        Get-PokeContestEffect -Offset 20 -Limit 100

        Gets the next 100 contest effects after skipping the first 20

    .EXAMPLE
        Get-PokeContestEffect -AllResults

        Gets all of the contest effects using 100 resources per page

    .EXAMPLE
        Get-PokeContestEffect -Id 1

        Gets the contest effect with the defined id

    .OUTPUTS
        System.Management.Automation.PSCustomObject

        Getting a resource by Id or Name returns the [ ContestEffectDetail ] schema from the PokeAPI OpenAPI spec

        Listing resources returns the [ PaginatedContestEffectSummaryList ] schema from the PokeAPI OpenAPI spec

    .NOTES
        Endpoint : GET /contest-effect
        Endpoint : GET /contest-effect/{id}

    .LINK
        https://celerium.github.io/Celerium.PokeAPI/site/Contest/Get-PokeContestEffect.html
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
            'ByAll'  { $ResourceUri = '/contest-effect' }
            'ById'   { $ResourceUri = "/contest-effect/$Id" }
        }

        Write-Verbose "[ Get-PokeContestEffect ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        Set-Variable -Name 'Get_PokeContestEffect_Parameters' -Value $PSBoundParameters -Scope Global -Force -Confirm:$false -WhatIf:$false

        Invoke-PokeAPIRequest -Method GET -ResourceUri $ResourceUri -UriFilter $PSBoundParameters -AllResults:$AllResults -NoCache:$NoCache

    }

    end {}

}
