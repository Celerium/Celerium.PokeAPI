function ConvertTo-PokeAPIQueryString {
<#
    .SYNOPSIS
        Converts uri filter parameters

    .DESCRIPTION
        The ConvertTo-PokeAPIQueryString cmdlet converts & formats uri filter parameters
        from a function which are later used to make the full resource uri for
        an API call

        PokeAPI only accepts the limit & offset query parameters (and q on a self-hosted
        PokeAPI), all other parameters (Id, Name, AllPages, NoCache, & common parameters)
        are ignored.

        This is an internal helper function the ties in directly with the
        Invoke-PokeAPIRequest & any public functions that define parameters

    .PARAMETER UriFilter
        Hashtable of values to combine a functions parameters with
        the ResourceUri parameter.

        This allows for the full uri query to occur

    .PARAMETER ResourceUri
        Defines the short resource uri (url) to use when creating the API call

    .EXAMPLE
        ConvertTo-PokeAPIQueryString -UriFilter $PSBoundParameters -ResourceUri '/pokemon'

        Example: (From public function)
            1x key = https://pokeapi.co/api/v2/pokemon/?limit=100
            2x key = https://pokeapi.co/api/v2/pokemon/?limit=100&offset=20
            Query  = https://myapi.example.com/api/v2/pokemon/?q=pika

    .NOTES
        The ConvertTo-PokeQueryString alias is kept for older scripts.

    .LINK
        https://celerium.github.io/Celerium.PokeAPI/site/Internal/ConvertTo-PokeAPIQueryString.html

#>

    [CmdletBinding()]
    [OutputType([System.UriBuilder])]
    [Alias('ConvertTo-PokeQueryString')]
    param(
        [Parameter(Mandatory = $false, ValueFromPipeline = $true)]
        [hashtable]$UriFilter,

        [Parameter(Mandatory = $true)]
        [ValidateNotNullOrEmpty()]
        [String]$ResourceUri
    )

    begin {}

    process {

        # PokeAPI only supports these query parameters & the Query parameter is sent as q
        $AllowedParameters = 'Limit', 'Offset', 'Query'

        $QueryParameters = [System.Collections.Generic.List[string]]::new()

        if ($UriFilter) {
            foreach ($Key in ($UriFilter.Keys | Sort-Object)) {
                if ($AllowedParameters -contains $Key -and $null -ne $UriFilter[$Key]) {
                    $QueryName = if ($Key -eq 'Query') { 'q' } else { $Key.ToLower() }
                    $QueryParameters.Add( "$QueryName=$([System.Uri]::EscapeDataString([string]$UriFilter[$Key]))" )
                }
            }
        }

        if ( -not $PokeAPIModuleBaseUri ) { Add-PokeAPIBaseURI }

        $ResourcePath = $ResourceUri.TrimEnd('/') + '/'

        $UriRequest         = [System.UriBuilder]($PokeAPIModuleBaseUri + $ResourcePath)
        $UriRequest.Query   = $QueryParameters -join '&'

        return $UriRequest

    }

    end {}

}
