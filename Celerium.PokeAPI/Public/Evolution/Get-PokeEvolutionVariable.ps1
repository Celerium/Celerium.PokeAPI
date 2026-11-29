function Get-PokeEvolutionVariable {
<#
    .SYNOPSIS
        Gets evolution variables from PokeAPI

    .DESCRIPTION
        The Get-PokeEvolutionVariable cmdlet gets evolution variables from PokeAPI

        Evolution variables represent parameters used in boolean expressions for form-branching evolutions. They are either values stored on the Pokemon itself or input given by the player while evolving.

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
        Get-PokeEvolutionVariable

        Gets the first 20 evolution variables

    .EXAMPLE
        Get-PokeEvolutionVariable -Offset 20 -Limit 100

        Gets the next 100 evolution variables after skipping the first 20

    .EXAMPLE
        Get-PokeEvolutionVariable -AllResults

        Gets all of the evolution variables using 100 resources per page

    .EXAMPLE
        Get-PokeEvolutionVariable -Id 1

        Gets the evolution variable with the defined id

    .EXAMPLE
        Get-PokeEvolutionVariable -Name encryption-constant

        Gets the evolution variable with the defined name

    .OUTPUTS
        System.Management.Automation.PSCustomObject

        Getting a resource by Id or Name returns the [ EvolutionVariableDetail ] schema from the PokeAPI OpenAPI spec

        Listing resources returns the [ PaginatedEvolutionVariableSummaryList ] schema from the PokeAPI OpenAPI spec

    .NOTES
        Endpoint : GET /evolution-variable
        Endpoint : GET /evolution-variable/{id}
        Endpoint : GET /evolution-variable/{name}

    .LINK
        https://celerium.github.io/Celerium.PokeAPI/site/Evolution/Get-PokeEvolutionVariable.html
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
            'ByAll'  { $ResourceUri = '/evolution-variable' }
            'ById'   { $ResourceUri = "/evolution-variable/$Id" }
            'ByName' { $ResourceUri = "/evolution-variable/$($Name.ToLowerInvariant())" }
        }

        Write-Verbose "[ Get-PokeEvolutionVariable ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        Set-Variable -Name 'Get_PokeEvolutionVariable_Parameters' -Value $PSBoundParameters -Scope Global -Force -Confirm:$false -WhatIf:$false

        Invoke-PokeAPIRequest -Method GET -ResourceUri $ResourceUri -UriFilter $PSBoundParameters -AllResults:$AllResults -NoCache:$NoCache

    }

    end {}

}
