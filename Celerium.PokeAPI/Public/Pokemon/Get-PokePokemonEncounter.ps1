function Get-PokePokemonEncounter {
<#
    .SYNOPSIS
        Gets Pokemon location areas from PokeAPI

    .DESCRIPTION
        The Get-PokePokemonEncounter cmdlet gets Pokemon location areas from PokeAPI

        Pokemon Location Areas are areas where Pokemon can be found.

    .PARAMETER Id
        Defines id of the resource

    .PARAMETER Name
        Defines name of the resource

    .PARAMETER NoCache
        Bypasses the in-memory response cache and requests the resource from PokeAPI

        By default successful responses are cached for one hour

    .EXAMPLE
        Get-PokePokemonEncounter -Id 25

        Gets the Pokemon location area with the defined id

    .EXAMPLE
        Get-PokePokemonEncounter -Name pikachu

        Gets the Pokemon location area with the defined name

    .OUTPUTS
        System.Management.Automation.PSCustomObject

        Getting a resource by Id or Name returns the [ PokemonEncounterResponse[] ] schema from the PokeAPI OpenAPI spec

    .NOTES
        Endpoint : GET /pokemon/{id}/encounters
        Endpoint : GET /pokemon/{name}/encounters

    .LINK
        https://celerium.github.io/Celerium.PokeAPI/site/Pokemon/Get-PokePokemonEncounter.html
#>

    [CmdletBinding(DefaultParameterSetName = 'ById')]
    Param (
        [Parameter(Mandatory = $true, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true, ParameterSetName = 'ById')]
        [ValidateRange(1, [Int]::MaxValue)]
        [Int]$Id,

        [Parameter(Mandatory = $true, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true, ParameterSetName = 'ByName')]
        [ValidatePattern('^[A-Za-z0-9-]+$')]
        [string]$Name,

        [Parameter(Mandatory = $false)]
        [Switch]$NoCache
    )

    begin {}

    process {

        switch ($PSCmdlet.ParameterSetName) {
            'ById'   { $ResourceUri = "/pokemon/$Id/encounters" }
            'ByName' { $ResourceUri = "/pokemon/$($Name.ToLowerInvariant())/encounters" }
        }

        Write-Verbose "[ Get-PokePokemonEncounter ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        Set-Variable -Name 'Get_PokePokemonEncounter_Parameters' -Value $PSBoundParameters -Scope Global -Force -Confirm:$false -WhatIf:$false

        Invoke-PokeAPIRequest -Method GET -ResourceUri $ResourceUri -UriFilter $PSBoundParameters -NoCache:$NoCache

    }

    end {}

}
