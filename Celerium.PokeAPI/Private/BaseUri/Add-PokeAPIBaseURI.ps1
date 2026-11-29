function Add-PokeAPIBaseURI {
<#
    .SYNOPSIS
        Sets the base URI for the PokeAPI connection.

    .DESCRIPTION
        The Add-PokeAPIBaseURI cmdlet sets the base URI which is later used
        to construct the full URI for all API calls.

        The POKEAPI_BASE_URI environment variable is used when the module is
        imported and takes precedence over a saved configuration.

    .PARAMETER BaseURI
        Define the base URI for the PokeAPI connection using PokeAPI's URI or a custom URI.

        A self-hosted PokeAPI (https://github.com/PokeAPI/pokeapi) can be used by
        defining its full API url such as http://localhost/api/v2

        The default base URI is https://pokeapi.co/api/v2

    .EXAMPLE
        Add-PokeAPIBaseURI

        The base URI will use https://pokeapi.co/api/v2 which is PokeAPI's default URI.

    .EXAMPLE
        Add-PokeAPIBaseURI -BaseURI http://myapi.gateway.example.com/api/v2

        A custom API gateway of http://myapi.gateway.example.com/api/v2 will be used for all API calls to PokeAPI.

    .NOTES
        The Add-PokeBaseURI, Set-PokeBaseURI, & Set-PokeAPIBaseURI aliases are kept for older scripts.

    .LINK
        https://celerium.github.io/Celerium.PokeAPI/site/Internal/Add-PokeAPIBaseURI.html
#>

    [CmdletBinding(SupportsShouldProcess)]
    [Alias('Add-PokeBaseURI', 'Set-PokeBaseURI', 'Set-PokeAPIBaseURI')]
    Param (
        [Parameter(Mandatory = $false, ValueFromPipeline = $true, Position = 0)]
        [ValidatePattern('^https?://')]
        [string]$BaseURI = 'https://pokeapi.co/api/v2'
    )

    begin {}

    process {

        # Trim superfluous forward slash from address (if applicable)
        $BaseURI = $BaseURI.Trim().TrimEnd('/')

        if ( $PSCmdlet.ShouldProcess('PokeAPIModuleBaseUri', "Set to [ $BaseURI ]") ) {
            Write-Verbose "Using URI: [ $BaseURI ]"
            Set-Variable -Name 'PokeAPIModuleBaseUri' -Value $BaseURI -Scope Global -Force
        }

    }

    end {}

}
