function Get-PokeEndpoint {
<#
    .SYNOPSIS
        Gets endpoints from PokeAPI

    .DESCRIPTION
        The Get-PokeEndpoint cmdlet gets the list of endpoints (resource lists)
        that PokeAPI offers

    .PARAMETER NoCache
        Bypasses the in-memory response cache and requests the resource from PokeAPI

        By default successful responses are cached for one hour

    .EXAMPLE
        Get-PokeEndpoint

        Gets the endpoints from PokeAPI

    .NOTES
        Endpoint : GET /

    .LINK
        https://celerium.github.io/Celerium.PokeAPI/site/Utility/Get-PokeEndpoint.html
#>

    [CmdletBinding()]
    Param (
        [Parameter(Mandatory = $false)]
        [Switch]$NoCache
    )

    begin {}

    process {

        $UriFilter = @{}
        Set-Variable -Name 'Get_PokeEndpoint_Parameters' -Value $PSBoundParameters -Scope Global -Force -Confirm:$false -WhatIf:$false

        $Response = Invoke-PokeAPIRequest -Method GET -ResourceUri '/' -UriFilter $UriFilter -NoCache:$NoCache

        foreach ($Property in $Response.PSObject.Properties) {

            [PSCustomObject]@{
                name    = $Property.Name
                url     = $Property.Value
            }

        }

    }

    end {}

}
