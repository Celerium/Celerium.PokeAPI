function Get-PokeContestSuperEffect {
<#
    .SYNOPSIS
        Gets super contest effects from PokeAPI

    .DESCRIPTION
        The Get-PokeContestSuperEffect cmdlet gets super contest effects from PokeAPI

        Super contest effects refer to the effects of moves when used in super contests.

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
        Get-PokeContestSuperEffect

        Gets the first 20 super contest effects

    .EXAMPLE
        Get-PokeContestSuperEffect -Offset 20 -Limit 100

        Gets the next 100 super contest effects after skipping the first 20

    .EXAMPLE
        Get-PokeContestSuperEffect -AllResults

        Gets all of the super contest effects using 100 resources per page

    .EXAMPLE
        Get-PokeContestSuperEffect -Id 1

        Gets the super contest effect with the defined id

    .OUTPUTS
        System.Management.Automation.PSCustomObject

        Getting a resource by Id or Name returns the [ SuperContestEffectDetail ] schema from the PokeAPI OpenAPI spec

        Listing resources returns the [ PaginatedSuperContestEffectSummaryList ] schema from the PokeAPI OpenAPI spec

    .NOTES
        Endpoint : GET /super-contest-effect
        Endpoint : GET /super-contest-effect/{id}

    .LINK
        https://celerium.github.io/Celerium.PokeAPI/site/Contest/Get-PokeContestSuperEffect.html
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
            'ByAll'  { $ResourceUri = '/super-contest-effect' }
            'ById'   { $ResourceUri = "/super-contest-effect/$Id" }
        }

        Write-Verbose "[ Get-PokeContestSuperEffect ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        Set-Variable -Name 'Get_PokeContestSuperEffect_Parameters' -Value $PSBoundParameters -Scope Global -Force -Confirm:$false -WhatIf:$false

        Invoke-PokeAPIRequest -Method GET -ResourceUri $ResourceUri -UriFilter $PSBoundParameters -AllResults:$AllResults -NoCache:$NoCache

    }

    end {}

}
