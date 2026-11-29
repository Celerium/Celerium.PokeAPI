function Remove-PokeAPICache {
<#
    .SYNOPSIS
        Removes all cached PokeAPI responses

    .DESCRIPTION
        The Remove-PokeAPICache cmdlet removes every response from the in-memory
        response cache so the next request is sent to PokeAPI.

        PokeAPI asks developers to locally cache resources, successful responses
        are cached in memory for one hour by default.

    .EXAMPLE
        Remove-PokeAPICache

        Removes all cached PokeAPI responses

    .NOTES
        The Remove-PokeCache alias is kept for older scripts.

    .LINK
        https://celerium.github.io/Celerium.PokeAPI/site/Internal/Remove-PokeAPICache.html
#>

    [CmdletBinding(SupportsShouldProcess)]
    [Alias('Remove-PokeCache')]
    Param ()

    begin {}

    process {

        if ( $PSCmdlet.ShouldProcess('PokeAPI response cache', 'Remove all cached responses') ) {
            $script:PokeAPIResponseCache = @{}
        }

    }

    end {}

}
