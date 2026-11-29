function Get-PokeEvolutionTrigger {
<#
    .SYNOPSIS
        Gets evolution triggers from PokeAPI

    .DESCRIPTION
        The Get-PokeEvolutionTrigger cmdlet gets evolution triggers from PokeAPI

        Evolution triggers are the events and conditions that cause a Pokemon to evolve.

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
        Get-PokeEvolutionTrigger

        Gets the first 20 evolution triggers

    .EXAMPLE
        Get-PokeEvolutionTrigger -Offset 20 -Limit 100

        Gets the next 100 evolution triggers after skipping the first 20

    .EXAMPLE
        Get-PokeEvolutionTrigger -AllResults

        Gets all of the evolution triggers using 100 resources per page

    .EXAMPLE
        Get-PokeEvolutionTrigger -Id 1

        Gets the evolution trigger with the defined id

    .EXAMPLE
        Get-PokeEvolutionTrigger -Name level-up

        Gets the evolution trigger with the defined name

    .OUTPUTS
        System.Management.Automation.PSCustomObject

        Getting a resource by Id or Name returns the [ EvolutionTriggerDetail ] schema from the PokeAPI OpenAPI spec

        Listing resources returns the [ PaginatedEvolutionTriggerSummaryList ] schema from the PokeAPI OpenAPI spec

    .NOTES
        Endpoint : GET /evolution-trigger
        Endpoint : GET /evolution-trigger/{id}
        Endpoint : GET /evolution-trigger/{name}

    .LINK
        https://celerium.github.io/Celerium.PokeAPI/site/Evolution/Get-PokeEvolutionTrigger.html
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
            'ByAll'  { $ResourceUri = '/evolution-trigger' }
            'ById'   { $ResourceUri = "/evolution-trigger/$Id" }
            'ByName' { $ResourceUri = "/evolution-trigger/$($Name.ToLowerInvariant())" }
        }

        Write-Verbose "[ Get-PokeEvolutionTrigger ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        Set-Variable -Name 'Get_PokeEvolutionTrigger_Parameters' -Value $PSBoundParameters -Scope Global -Force -Confirm:$false -WhatIf:$false

        Invoke-PokeAPIRequest -Method GET -ResourceUri $ResourceUri -UriFilter $PSBoundParameters -AllResults:$AllResults -NoCache:$NoCache

    }

    end {}

}
