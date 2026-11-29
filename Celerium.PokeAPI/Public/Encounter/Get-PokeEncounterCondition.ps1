function Get-PokeEncounterCondition {
<#
    .SYNOPSIS
        Gets encounter conditions from PokeAPI

    .DESCRIPTION
        The Get-PokeEncounterCondition cmdlet gets encounter conditions from PokeAPI

        Conditions which affect what pokemon might appear in the wild, e.g., day or night.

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
        Get-PokeEncounterCondition

        Gets the first 20 encounter conditions

    .EXAMPLE
        Get-PokeEncounterCondition -Offset 20 -Limit 100

        Gets the next 100 encounter conditions after skipping the first 20

    .EXAMPLE
        Get-PokeEncounterCondition -AllResults

        Gets all of the encounter conditions using 100 resources per page

    .EXAMPLE
        Get-PokeEncounterCondition -Id 1

        Gets the encounter condition with the defined id

    .EXAMPLE
        Get-PokeEncounterCondition -Name swarm

        Gets the encounter condition with the defined name

    .OUTPUTS
        System.Management.Automation.PSCustomObject

        Getting a resource by Id or Name returns the [ EncounterConditionDetail ] schema from the PokeAPI OpenAPI spec

        Listing resources returns the [ PaginatedEncounterConditionSummaryList ] schema from the PokeAPI OpenAPI spec

    .NOTES
        Endpoint : GET /encounter-condition
        Endpoint : GET /encounter-condition/{id}
        Endpoint : GET /encounter-condition/{name}

    .LINK
        https://celerium.github.io/Celerium.PokeAPI/site/Encounter/Get-PokeEncounterCondition.html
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
            'ByAll'  { $ResourceUri = '/encounter-condition' }
            'ById'   { $ResourceUri = "/encounter-condition/$Id" }
            'ByName' { $ResourceUri = "/encounter-condition/$($Name.ToLowerInvariant())" }
        }

        Write-Verbose "[ Get-PokeEncounterCondition ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        Set-Variable -Name 'Get_PokeEncounterCondition_Parameters' -Value $PSBoundParameters -Scope Global -Force -Confirm:$false -WhatIf:$false

        Invoke-PokeAPIRequest -Method GET -ResourceUri $ResourceUri -UriFilter $PSBoundParameters -AllResults:$AllResults -NoCache:$NoCache

    }

    end {}

}
