function Get-PokeAPIMetaData {
<#
    .SYNOPSIS
        Gets various Api metadata values

    .DESCRIPTION
        The Get-PokeAPIMetaData cmdlet gets various Api metadata values from an
        Invoke-WebRequest to assist in various troubleshooting scenarios such
        as connectivity or status code checks.

    .PARAMETER BaseURI
        Define the base URI for the PokeAPI connection using PokeAPI's URI or a custom URI.

        The default base URI is https://pokeapi.co/api/v2

    .EXAMPLE
        Get-PokeAPIMetaData

        Gets various Api metadata values from an Invoke-WebRequest to assist
        in various troubleshooting scenarios.

        The default full base uri test path is:
            https://pokeapi.co/api/v2

    .EXAMPLE
        Get-PokeAPIMetaData -BaseURI http://myapi.gateway.example.com

        Gets various Api metadata values from an Invoke-WebRequest to assist
        in various troubleshooting scenarios.

        The full base uri test path in this example is:
            http://myapi.gateway.example.com/

    .NOTES
        The Get-PokeMetaData alias is kept for older scripts.

    .LINK
        https://celerium.github.io/Celerium.PokeAPI/site/Internal/Get-PokeAPIMetaData.html
#>

    [CmdletBinding()]
    [Alias('Get-PokeMetaData')]
    Param (
        [Parameter(Mandatory = $false, ValueFromPipeline = $true)]
        [ValidateNotNullOrEmpty()]
        [string]$BaseURI = $PokeAPIModuleBaseUri
    )

    begin {}

    process {

        if ( -not $BaseURI ) { $BaseURI = 'https://pokeapi.co/api/v2' }

        $ResourceUri = "$($BaseURI.TrimEnd('/'))/"

        try {

            $RestOutput = Invoke-WebRequest -Method Get -Uri $ResourceUri -Headers @{ 'Accept' = 'application/json' } -UserAgent $PokeAPIModuleUserAgent -UseBasicParsing -ErrorAction Stop

            # Windows PowerShell returns an HttpWebResponse while PowerShell 7+ returns an HttpResponseMessage
            $ResponseUri = if ($RestOutput.BaseResponse.ResponseUri) { $RestOutput.BaseResponse.ResponseUri }
                            else { $RestOutput.BaseResponse.RequestMessage.RequestUri }

            [PSCustomObject]@{
                ResponseUri         = $ResponseUri.AbsoluteUri
                ResponsePort        = $ResponseUri.Port
                StatusCode          = $RestOutput.StatusCode
                StatusDescription   = $RestOutput.StatusDescription
                Raw                 = $RestOutput
            }

        }
        catch {

            $Response = $_.Exception.Response

            [PSCustomObject]@{
                Method              = if ($Response.RequestMessage) { $Response.RequestMessage.Method.Method } elseif ($Response.Method) { $Response.Method } else { 'GET' }
                StatusCode          = if ($Response) { [int]$Response.StatusCode } else { $null }
                StatusDescription   = if ($Response) { [string]$Response.StatusDescription } else { $null }
                Message             = $_.Exception.Message
                URI                 = $ResourceUri
            }

        }

    }

    end {}

}
