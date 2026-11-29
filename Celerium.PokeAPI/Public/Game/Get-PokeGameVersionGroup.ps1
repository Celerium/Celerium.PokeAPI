function Get-PokeGameVersionGroup {
<#
    .SYNOPSIS
        Gets game version groups from PokeAPI

    .DESCRIPTION
        The Get-PokeGameVersionGroup cmdlet gets game version groups from PokeAPI

        Version groups categorize highly similar versions of the games.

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
        Get-PokeGameVersionGroup

        Gets the first 20 game version groups

    .EXAMPLE
        Get-PokeGameVersionGroup -Offset 20 -Limit 100

        Gets the next 100 game version groups after skipping the first 20

    .EXAMPLE
        Get-PokeGameVersionGroup -AllResults

        Gets all of the game version groups using 100 resources per page

    .EXAMPLE
        Get-PokeGameVersionGroup -Id 1

        Gets the game version group with the defined id

    .EXAMPLE
        Get-PokeGameVersionGroup -Name red-blue

        Gets the game version group with the defined name

    .OUTPUTS
        System.Management.Automation.PSCustomObject

        Getting a resource by Id or Name returns the [ VersionGroupDetail ] schema from the PokeAPI OpenAPI spec

        Listing resources returns the [ PaginatedVersionGroupSummaryList ] schema from the PokeAPI OpenAPI spec

    .NOTES
        Endpoint : GET /version-group
        Endpoint : GET /version-group/{id}
        Endpoint : GET /version-group/{name}

    .LINK
        https://celerium.github.io/Celerium.PokeAPI/site/Game/Get-PokeGameVersionGroup.html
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
            'ByAll'  { $ResourceUri = '/version-group' }
            'ById'   { $ResourceUri = "/version-group/$Id" }
            'ByName' { $ResourceUri = "/version-group/$($Name.ToLowerInvariant())" }
        }

        Write-Verbose "[ Get-PokeGameVersionGroup ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        Set-Variable -Name 'Get_PokeGameVersionGroup_Parameters' -Value $PSBoundParameters -Scope Global -Force -Confirm:$false -WhatIf:$false

        Invoke-PokeAPIRequest -Method GET -ResourceUri $ResourceUri -UriFilter $PSBoundParameters -AllResults:$AllResults -NoCache:$NoCache

    }

    end {}

}
