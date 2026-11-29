function Get-PokeMeta {
<#
    .SYNOPSIS
        Gets metadata about the PokeAPI deployment

    .DESCRIPTION
        The Get-PokeMeta cmdlet gets metadata about the current deployed version
        of PokeAPI, including the git commit hash, deploy date, and tag (if any).

    .PARAMETER NoCache
        Bypasses the in-memory response cache and requests the resource from PokeAPI

        By default successful responses are cached for one hour

    .EXAMPLE
        Get-PokeMeta

        Gets the metadata of the deployed version of PokeAPI

    .OUTPUTS
        System.Management.Automation.PSCustomObject

        Returns the [ PokeapiMetaResponse ] schema from the PokeAPI OpenAPI spec

    .NOTES
        Endpoint : GET /meta

    .LINK
        https://celerium.github.io/Celerium.PokeAPI/site/Utility/Get-PokeMeta.html
#>

    [CmdletBinding()]
    Param (
        [Parameter(Mandatory = $false)]
        [Switch]$NoCache
    )

    begin {}

    process {

        Set-Variable -Name 'Get_PokeMeta_Parameters' -Value $PSBoundParameters -Scope Global -Force -Confirm:$false -WhatIf:$false

        Invoke-PokeAPIRequest -Method GET -ResourceUri '/meta' -UriFilter @{} -NoCache:$NoCache

    }

    end {}

}
