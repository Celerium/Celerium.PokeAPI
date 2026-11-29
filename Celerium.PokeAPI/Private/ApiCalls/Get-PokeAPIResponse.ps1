function Get-PokeAPIResponse {
<#
    .SYNOPSIS
        Gets a single response from PokeAPI

    .DESCRIPTION
        The Get-PokeAPIResponse cmdlet requests a single uri from PokeAPI and
        converts the JSON response into objects.

        PokeAPI asks developers to locally cache resources. Successful responses
        are cached in memory for one hour by default. Cached values are stored as
        raw JSON so every call returns new objects.

        Requests that are rate limited (429), fail with a temporary server error
        (502, 503, 504), or fail without a response (network errors) are retried
        up to 3 times, the Retry-After header is respected when PokeAPI sends one.

        The response body is always decoded as UTF-8 which avoids character
        encoding issues in Windows PowerShell 5.1.

        This is an internal function that is used by Invoke-PokeAPIRequest

    .PARAMETER Uri
        Defines the full uri to request

    .PARAMETER NoCache
        Bypasses the in-memory cache without reading or updating a cached entry

    .PARAMETER CacheMinutes
        Defines how long a response stays in the cache

        Default value: 60

    .EXAMPLE
        Get-PokeAPIResponse -Uri 'https://pokeapi.co/api/v2/pokemon/ditto/'

        Gets the response for the defined uri

    .EXAMPLE
        Get-PokeAPIResponse -Uri 'https://pokeapi.co/api/v2/pokemon/ditto/' -NoCache

        Gets a fresh response for the defined uri and does not use the cache

    .NOTES
        The Get-PokeResponse alias is kept for older scripts.

    .LINK
        https://celerium.github.io/Celerium.PokeAPI/site/Internal/Get-PokeAPIResponse.html
#>

    [CmdletBinding()]
    [Alias('Get-PokeResponse')]
    Param (
        [Parameter(Mandatory = $true)]
        [ValidateNotNullOrEmpty()]
        [string]$Uri,

        [Parameter(Mandatory = $false)]
        [Switch]$NoCache,

        [Parameter(Mandatory = $false)]
        [ValidateRange(1, [Int]::MaxValue)]
        [Int]$CacheMinutes = 60
    )

    begin {

        if ( $null -eq $script:PokeAPIResponseCache ) {
            $script:PokeAPIResponseCache = @{}
        }

        # Windows PowerShell does not always negotiate TLS 1.2 by default
        if ($PSEdition -eq 'Desktop') {
            [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
        }

    }

    process {

        # Progress rendering dramatically slows Invoke-WebRequest in Windows PowerShell 5.1
        $ProgressPreference = 'SilentlyContinue'

        $Json = $null

        if ( -not $NoCache -and $script:PokeAPIResponseCache.ContainsKey($Uri) ) {

            $CacheEntry = $script:PokeAPIResponseCache[$Uri]

            if ( $CacheEntry.Expires -gt [DateTime]::UtcNow ) {
                Write-Verbose "Using cached response for [ $Uri ]"
                $Json = $CacheEntry.Json
            }
            else { $script:PokeAPIResponseCache.Remove($Uri) }

        }

        if ( $null -eq $Json ) {

            $InvokeParams = @{
                Method          = 'GET'
                Uri             = $Uri
                Headers         = @{ 'Accept' = 'application/json' }
                UserAgent       = $PokeAPIModuleUserAgent
                UseBasicParsing = $true
                ErrorAction     = 'Stop'
            }

            $RetryCount = 0
            $RetryMax   = 3

            while ( $null -eq $Json ) {

                try {
                    Write-Verbose "Requesting [ $Uri ]"
                    $WebResponse = Invoke-WebRequest @InvokeParams
                    $Json = [System.Text.Encoding]::UTF8.GetString( $WebResponse.RawContentStream.ToArray() )
                }
                catch {

                    $ErrorRecord    = $_
                    $StatusCode     = $null
                    $RetryAfter     = $null

                    if ($ErrorRecord.Exception.Response) {
                        $StatusCode = [int]$ErrorRecord.Exception.Response.StatusCode
                        try {
                            $ResponseHeaders = $ErrorRecord.Exception.Response.Headers
                            if ($ResponseHeaders.GetType().Name -eq 'HttpResponseHeaders') {
                                if ($ResponseHeaders.RetryAfter.Delta) { $RetryAfter = [int]$ResponseHeaders.RetryAfter.Delta.TotalSeconds }
                            }
                            elseif ($ResponseHeaders['Retry-After']) { $RetryAfter = [int]$ResponseHeaders['Retry-After'] }
                        }
                        catch { Write-Verbose 'Unable to read the Retry-After header' }
                    }

                    $Retryable = ( $null -eq $StatusCode ) -or ( $StatusCode -in 429, 502, 503, 504 )
                    $RetryCount++

                    if ( -not $Retryable -or $RetryCount -ge $RetryMax ) {
                        # The original error is kept so the caller can read the status code
                        throw $ErrorRecord
                    }

                    $WaitTime = [Math]::Min( [Math]::Pow(2, $RetryCount) + (Get-Random -Minimum 0 -Maximum 3), 60 )
                    if ($RetryAfter) { $WaitTime = [Math]::Min($RetryAfter, 120) }

                    Write-Warning "Get-PokeAPIResponse : [ $StatusCode ] Retrying request [ $Uri ] in [ $WaitTime ] seconds - Attempt [ $RetryCount/$RetryMax ]"
                    Start-Sleep -Seconds $WaitTime

                }

            }

            if ( -not $NoCache ) {
                $script:PokeAPIResponseCache[$Uri] = @{
                    Json    = $Json
                    Expires = [DateTime]::UtcNow.AddMinutes($CacheMinutes)
                }
            }

        }

        $Json | ConvertFrom-Json

    }

    end {}

}
