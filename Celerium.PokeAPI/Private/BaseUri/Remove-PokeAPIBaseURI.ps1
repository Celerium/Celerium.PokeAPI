function Remove-PokeAPIBaseURI {
<#
    .SYNOPSIS
        Removes the PokeAPI base URI global variable.

    .DESCRIPTION
        The Remove-PokeAPIBaseURI cmdlet removes the PokeAPI base URI global variable.

        Requests made after the variable is removed use the default base URI
        https://pokeapi.co/api/v2

    .EXAMPLE
        Remove-PokeAPIBaseURI

        Removes the PokeAPI base URI global variable.

    .NOTES
        The Remove-PokeBaseURI alias is kept for older scripts.

    .LINK
        https://celerium.github.io/Celerium.PokeAPI/site/Internal/Remove-PokeAPIBaseURI.html
#>

    [CmdletBinding(SupportsShouldProcess)]
    [Alias('Remove-PokeBaseURI')]
    Param ()

    begin {}

    process {

        if ($PokeAPIModuleBaseUri) {
            if ( $PSCmdlet.ShouldProcess('PokeAPIModuleBaseUri', 'Remove variable') ) {
                Remove-Variable -Name 'PokeAPIModuleBaseUri' -Scope Global -Force
            }
        }
        else {
            Write-Warning 'The PokeAPI base URI variable is not set. Nothing to remove'
        }

    }

    end {}

}
