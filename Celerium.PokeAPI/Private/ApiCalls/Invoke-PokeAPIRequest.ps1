function Invoke-PokeAPIRequest {
<#
    .SYNOPSIS
        Makes an API request

    .DESCRIPTION
        The Invoke-PokeAPIRequest cmdlet invokes an API request to PokeAPI.

        This is an internal function that is used by all public functions

        PokeAPI is a consumption-only API so only GET requests are supported
        (All other methods are blocked by PokeAPI)

    .PARAMETER Method
        Defines the type of API method to use

        Allowed values:
        'GET'

    .PARAMETER ResourceUri
        Defines the resource uri (url) to use when creating the API call

    .PARAMETER UriFilter
        Used with the internal function [ ConvertTo-PokeAPIQueryString ] to combine
        a functions parameters with the ResourceUri parameter.

        This allows for the full uri query to occur

        The full resource path is made with the following data
        $PokeAPIModuleBaseUri + $ResourceUri + ConvertTo-PokeAPIQueryString

    .PARAMETER AllResults
        Returns all items from an endpoint by following the next page links

        When using this parameter there is no need to use the Offset parameter.
        If the Limit parameter is not defined then 100 resources per page are requested.

    .PARAMETER NoCache
        Bypasses the in-memory response cache

    .EXAMPLE
        Invoke-PokeAPIRequest -Method GET -ResourceUri '/pokemon' -UriFilter $PSBoundParameters

        Invoke a rest method against the defined resource using any of the provided parameters

        Example:
            Name                           Value
            ----                           -----
            Method                         GET
            Uri                            https://pokeapi.co/api/v2/pokemon/?limit=100&offset=20

    .EXAMPLE
        Invoke-PokeAPIRequest -ResourceUri '/pokemon' -AllResults

        Returns every pokemon resource by following each next page link

    .NOTES
        The Invoke-PokeRequest alias & the AllPages parameter alias are kept for older scripts.

    .LINK
        https://celerium.github.io/Celerium.PokeAPI/site/Internal/Invoke-PokeAPIRequest.html

#>

    [CmdletBinding()]
    [Alias('Invoke-PokeRequest')]
    param (
        [Parameter(Mandatory = $false)]
        [ValidateSet('GET')]
        [String]$Method = 'GET',

        [Parameter(Mandatory = $true)]
        [ValidateNotNullOrEmpty()]
        [String]$ResourceUri,

        [Parameter(Mandatory = $false)]
        [Hashtable]$UriFilter = $null,

        [Parameter(Mandatory = $false)]
        [Alias('AllPages')]
        [Switch]$AllResults,

        [Parameter(Mandatory = $false)]
        [Switch]$NoCache
    )

    begin {}

    process {

        if ($AllResults) {
            if ( $null -eq $UriFilter ) { $UriFilter = @{} } else { $UriFilter = $UriFilter.Clone() }
            if ( -not $UriFilter.ContainsKey('Limit') ) { $UriFilter['Limit'] = 100 }
        }

        $QueryString = ConvertTo-PokeAPIQueryString -UriFilter $UriFilter -ResourceUri $ResourceUri

        try {

            $Parameters = [ordered]@{
                'Method'    = $Method
                'Uri'       = $QueryString.Uri.AbsoluteUri
            }

            Set-Variable -Name 'Invoke_PokeAPIRequest_Parameters' -Value $Parameters -Scope Global -Force -Confirm:$false -WhatIf:$false

            $CurrentPage = Get-PokeAPIResponse -Uri $Parameters['Uri'] -NoCache:$NoCache

            if ($AllResults) {

                $AllResponseData    = [System.Collections.Generic.List[object]]::new()
                $TotalCount         = $CurrentPage.count
                $PageNumber         = 1
                $VisitedUris        = @{ $Parameters['Uri'] = $true }

                while ($true) {

                    foreach ($Item in $CurrentPage.results) { $AllResponseData.Add($Item) }

                    $NextUri = $CurrentPage.next

                    if ( [string]::IsNullOrEmpty($NextUri) -or $VisitedUris.ContainsKey($NextUri) ) { break }

                    $PageNumber++
                    $VisitedUris[$NextUri] = $true
                    Write-Verbose "Gathering page [ $PageNumber ] from [ $NextUri ]"

                    $CurrentPage = Get-PokeAPIResponse -Uri $NextUri -NoCache:$NoCache

                }

                # Keeps the output consistent with a single page
                return [PSCustomObject]@{
                    count       = $TotalCount
                    next        = $null
                    previous    = $null
                    results     = $AllResponseData
                }

            }

            return $CurrentPage

        }
        catch {

            $ErrorRecord = $_
            $StatusCode = if ($ErrorRecord.Exception.Response) { [int]$ErrorRecord.Exception.Response.StatusCode } else { $null }

            Write-Warning 'The [ Invoke_PokeAPIRequest_Parameters & <CmdletName>_Parameters ] global variables can provide extra details'

            switch ($StatusCode) {
                404     { Write-Error "Invoke-PokeAPIRequest : [ $ResourceUri ] not found!" }
                429     { Write-Error 'Invoke-PokeAPIRequest : API rate limited' }
                504     { Write-Error 'Invoke-PokeAPIRequest : Gateway Timeout' }
                default { Write-Error -ErrorRecord $ErrorRecord }
            }

        }

    }

    end {}

}
