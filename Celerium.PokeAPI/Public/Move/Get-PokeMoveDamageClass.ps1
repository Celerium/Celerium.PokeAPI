function Get-PokeMoveDamageClass {
<#
    .SYNOPSIS
        Gets move damage classes from PokeAPI

    .DESCRIPTION
        The Get-PokeMoveDamageClass cmdlet gets move damage classes from PokeAPI

        Damage classes moves can have, e.g. physical, special, or non-damaging.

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
        Get-PokeMoveDamageClass

        Gets the first 20 move damage classes

    .EXAMPLE
        Get-PokeMoveDamageClass -Offset 20 -Limit 100

        Gets the next 100 move damage classes after skipping the first 20

    .EXAMPLE
        Get-PokeMoveDamageClass -AllResults

        Gets all of the move damage classes using 100 resources per page

    .EXAMPLE
        Get-PokeMoveDamageClass -Id 1

        Gets the move damage class with the defined id

    .EXAMPLE
        Get-PokeMoveDamageClass -Name status

        Gets the move damage class with the defined name

    .OUTPUTS
        System.Management.Automation.PSCustomObject

        Getting a resource by Id or Name returns the [ MoveDamageClassDetail ] schema from the PokeAPI OpenAPI spec

        Listing resources returns the [ PaginatedMoveDamageClassSummaryList ] schema from the PokeAPI OpenAPI spec

    .NOTES
        Endpoint : GET /move-damage-class
        Endpoint : GET /move-damage-class/{id}
        Endpoint : GET /move-damage-class/{name}

    .LINK
        https://celerium.github.io/Celerium.PokeAPI/site/Move/Get-PokeMoveDamageClass.html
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
            'ByAll'  { $ResourceUri = '/move-damage-class' }
            'ById'   { $ResourceUri = "/move-damage-class/$Id" }
            'ByName' { $ResourceUri = "/move-damage-class/$($Name.ToLowerInvariant())" }
        }

        Write-Verbose "[ Get-PokeMoveDamageClass ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        Set-Variable -Name 'Get_PokeMoveDamageClass_Parameters' -Value $PSBoundParameters -Scope Global -Force -Confirm:$false -WhatIf:$false

        Invoke-PokeAPIRequest -Method GET -ResourceUri $ResourceUri -UriFilter $PSBoundParameters -AllResults:$AllResults -NoCache:$NoCache

    }

    end {}

}
