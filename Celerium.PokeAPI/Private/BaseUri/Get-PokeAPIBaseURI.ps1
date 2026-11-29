function Get-PokeAPIBaseURI {
<#
    .SYNOPSIS
        Shows the PokeAPI base URI global variable.

    .DESCRIPTION
        The Get-PokeAPIBaseURI cmdlet shows the PokeAPI base URI global variable value.

    .EXAMPLE
        Get-PokeAPIBaseURI

        Shows the PokeAPI base URI global variable value.

    .NOTES
        The Get-PokeBaseURI alias is kept for older scripts.

    .LINK
        https://celerium.github.io/Celerium.PokeAPI/site/Internal/Get-PokeAPIBaseURI.html
#>

    [CmdletBinding()]
    [Alias('Get-PokeBaseURI')]
    Param ()

    begin {}

    process {

        if ($PokeAPIModuleBaseUri) {
            $PokeAPIModuleBaseUri
        }
        else {
            Write-Warning 'The PokeAPI base URI is not set. Run Add-PokeAPIBaseURI to set the base URI.'
        }

    }

    end {}

}
