#Region '.\Private\ApiCalls\ConvertTo-PokeAPIQueryString.ps1' -1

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
#EndRegion '.\Private\ApiCalls\ConvertTo-PokeAPIQueryString.ps1' 87
#Region '.\Private\ApiCalls\Get-PokeAPIMetaData.ps1' -1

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
#EndRegion '.\Private\ApiCalls\Get-PokeAPIMetaData.ps1' 93
#Region '.\Private\ApiCalls\Get-PokeAPIResponse.ps1' -1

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
#EndRegion '.\Private\ApiCalls\Get-PokeAPIResponse.ps1' 171
#Region '.\Private\ApiCalls\Invoke-PokeAPIRequest.ps1' -1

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
#EndRegion '.\Private\ApiCalls\Invoke-PokeAPIRequest.ps1' 166
#Region '.\Private\BaseUri\Add-PokeAPIBaseURI.ps1' -1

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
#EndRegion '.\Private\BaseUri\Add-PokeAPIBaseURI.ps1' 63
#Region '.\Private\BaseUri\Get-PokeAPIBaseURI.ps1' -1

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
#EndRegion '.\Private\BaseUri\Get-PokeAPIBaseURI.ps1' 41
#Region '.\Private\BaseUri\Remove-PokeAPIBaseURI.ps1' -1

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
#EndRegion '.\Private\BaseUri\Remove-PokeAPIBaseURI.ps1' 46
#Region '.\Private\Cache\Remove-PokeAPICache.ps1' -1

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
#EndRegion '.\Private\Cache\Remove-PokeAPICache.ps1' 42
#Region '.\Private\ModuleSettings\Export-PokeAPIModuleSettings.ps1' -1

function Export-PokeAPIModuleSettings {
<#
    .SYNOPSIS
        Exports the PokeAPI BaseURI configuration information to file.

    .DESCRIPTION
        The Export-PokeAPIModuleSettings cmdlet exports the PokeAPI BaseURI information to file.

    .PARAMETER PokeAPIConfigPath
        Define the location to store the PokeAPI configuration file.

        By default the configuration file is stored in the following location:
            $env:USERPROFILE\PokeAPI

    .PARAMETER PokeAPIConfigFile
        Define the name of the PokeAPI configuration file.

        By default the configuration file is named:
            config.psd1

    .EXAMPLE
        Export-PokeAPIModuleSettings

        Validates that the BaseURI is set then exports their values
        to the current user's PokeAPI configuration file located at:
            $env:USERPROFILE\PokeAPI\config.psd1

    .EXAMPLE
        Export-PokeAPIModuleSettings -PokeAPIConfigPath C:\PokeAPI -PokeAPIConfigFile MyConfig.psd1

        Validates that the BaseURI is set then exports their values
        to the current user's PokeAPI configuration file located at:
            C:\PokeAPI\MyConfig.psd1

    .NOTES
        The Export-PokeModuleSettings alias is kept for older scripts.

    .LINK
        https://celerium.github.io/Celerium.PokeAPI/site/Internal/Export-PokeAPIModuleSettings.html
#>

    [CmdletBinding(SupportsShouldProcess, DefaultParameterSetName = 'Set')]
    [Alias('Export-PokeModuleSettings')]
    Param (
        [Parameter(ParameterSetName = 'Set')]
        [ValidateNotNullOrEmpty()]
        [Alias('PokeConfPath')]
        [string]$PokeAPIConfigPath = $(Join-Path -Path $HOME -ChildPath $(if ($IsWindows -or $PSEdition -eq 'Desktop'){'PokeAPI'}else{'.PokeAPI'}) ),

        [Parameter(ParameterSetName = 'Set')]
        [ValidateNotNullOrEmpty()]
        [Alias('PokeConfFile')]
        [string]$PokeAPIConfigFile = 'config.psd1'
    )

    begin {}

    process {

        $PokeAPIConfig = Join-Path -Path $PokeAPIConfigPath -ChildPath $PokeAPIConfigFile

        # Confirm variables exist and are not null before exporting
        if (-not $PokeAPIModuleBaseUri) {
            Write-Error "Failed to export PokeAPI Module settings to [ $PokeAPIConfig ] as the base URI is not set"
            return
        }

        if ( $PSCmdlet.ShouldProcess($PokeAPIConfig, 'Export PokeAPI module settings') ) {

            $ConfigFolder = New-Item -Path $PokeAPIConfigPath -ItemType Directory -Force

            if ($IsWindows -or $PSEdition -eq 'Desktop') {
                $ConfigFolder.Attributes = $ConfigFolder.Attributes -bor [System.IO.FileAttributes]::Hidden
            }

@"
@{
    PokeAPIModuleBaseUri = '$PokeAPIModuleBaseUri'
}
"@ | Out-File -FilePath $PokeAPIConfig -Force

        }

    }

    end {}

}
#EndRegion '.\Private\ModuleSettings\Export-PokeAPIModuleSettings.ps1' 89
#Region '.\Private\ModuleSettings\Get-PokeAPIModuleSettings.ps1' -1

function Get-PokeAPIModuleSettings {
<#
    .SYNOPSIS
        Gets the saved PokeAPI configuration settings

    .DESCRIPTION
        The Get-PokeAPIModuleSettings cmdlet gets the saved PokeAPI configuration settings
        from the local system.

        By default the configuration file is stored in the following location:
            $env:USERPROFILE\PokeAPI

    .PARAMETER PokeAPIConfigPath
        Define the location of the PokeAPI configuration file.

        By default the configuration file is stored in the following location:
            $env:USERPROFILE\PokeAPI

    .PARAMETER PokeAPIConfigFile
        Define the name of the PokeAPI configuration file.

        By default the configuration file is named:
            config.psd1

    .PARAMETER OpenConfigFile
        Opens the PokeAPI configuration file

    .EXAMPLE
        Get-PokeAPIModuleSettings

        Gets the contents of the configuration file that was created with the
        Export-PokeAPIModuleSettings

        The default location of the PokeAPI configuration file is:
            $env:USERPROFILE\PokeAPI\config.psd1

    .EXAMPLE
        Get-PokeAPIModuleSettings -PokeAPIConfigPath C:\PokeAPI -PokeAPIConfigFile MyConfig.psd1 -OpenConfigFile

        Opens the configuration file from the defined location in the default editor

        The location of the PokeAPI configuration file in this example is:
            C:\PokeAPI\MyConfig.psd1

    .NOTES
        The Get-PokeModuleSettings alias is kept for older scripts.

    .LINK
        https://celerium.github.io/Celerium.PokeAPI/site/Internal/Get-PokeAPIModuleSettings.html
#>

    [CmdletBinding(DefaultParameterSetName = 'Index')]
    [Alias('Get-PokeModuleSettings')]
    Param (
        [Parameter(Mandatory = $false, ParameterSetName = 'Index')]
        [Parameter(Mandatory = $false, ParameterSetName = 'Show')]
        [ValidateNotNullOrEmpty()]
        [Alias('PokeConfPath')]
        [string]$PokeAPIConfigPath = $(Join-Path -Path $HOME -ChildPath $(if ($IsWindows -or $PSEdition -eq 'Desktop'){'PokeAPI'}else{'.PokeAPI'}) ),

        [Parameter(Mandatory = $false, ParameterSetName = 'Index')]
        [Parameter(Mandatory = $false, ParameterSetName = 'Show')]
        [ValidateNotNullOrEmpty()]
        [Alias('PokeConfFile')]
        [String]$PokeAPIConfigFile = 'config.psd1',

        [Parameter(Mandatory = $true, ParameterSetName = 'Show')]
        [Alias('OpenConfFile')]
        [Switch]$OpenConfigFile
    )

    begin {
        $PokeAPIConfig = Join-Path -Path $PokeAPIConfigPath -ChildPath $PokeAPIConfigFile
    }

    process {

        if ( Test-Path -Path $PokeAPIConfig ) {

            if ($OpenConfigFile) {
                Invoke-Item -Path $PokeAPIConfig
            }
            else {
                Import-LocalizedData -BaseDirectory $PokeAPIConfigPath -FileName $PokeAPIConfigFile
            }

        }
        else {
            Write-Verbose "No configuration file found at [ $PokeAPIConfig ]"
        }

    }

    end {}

}
#EndRegion '.\Private\ModuleSettings\Get-PokeAPIModuleSettings.ps1' 97
#Region '.\Private\ModuleSettings\Import-PokeAPIModuleSettings.ps1' -1

function Import-PokeAPIModuleSettings {
<#
    .SYNOPSIS
        Imports the PokeAPI BaseURI information to the current session.

    .DESCRIPTION
        The Import-PokeAPIModuleSettings cmdlet imports the PokeAPI BaseURI stored in the
        PokeAPI configuration file to the users current session.

        If no configuration file exists then the default PokeAPI BaseURI is used.

        By default the configuration file is stored in the following location:
            $env:USERPROFILE\PokeAPI

    .PARAMETER PokeAPIConfigPath
        Define the location of the PokeAPI configuration file.

        By default the configuration file is stored in the following location:
            $env:USERPROFILE\PokeAPI

    .PARAMETER PokeAPIConfigFile
        Define the name of the PokeAPI configuration file.

        By default the configuration file is named:
            config.psd1

    .EXAMPLE
        Import-PokeAPIModuleSettings

        Validates that the configuration file created with the Export-PokeAPIModuleSettings cmdlet exists
        then imports the stored data into the current users session.

        The default location of the PokeAPI configuration file is:
            $env:USERPROFILE\PokeAPI\config.psd1

    .EXAMPLE
        Import-PokeAPIModuleSettings -PokeAPIConfigPath C:\PokeAPI -PokeAPIConfigFile MyConfig.psd1

        Validates that the configuration file created with the Export-PokeAPIModuleSettings cmdlet exists
        then imports the stored data into the current users session.

        The location of the PokeAPI configuration file in this example is:
            C:\PokeAPI\MyConfig.psd1

    .NOTES
        The Import-PokeModuleSettings alias is kept for older scripts.

    .LINK
        https://celerium.github.io/Celerium.PokeAPI/site/Internal/Import-PokeAPIModuleSettings.html
#>

    [CmdletBinding(DefaultParameterSetName = 'Set')]
    [Alias('Import-PokeModuleSettings')]
    Param (
        [Parameter(ParameterSetName = 'Set')]
        [ValidateNotNullOrEmpty()]
        [Alias('PokeConfPath')]
        [string]$PokeAPIConfigPath = $(Join-Path -Path $HOME -ChildPath $(if ($IsWindows -or $PSEdition -eq 'Desktop'){'PokeAPI'}else{'.PokeAPI'}) ),

        [Parameter(ParameterSetName = 'Set')]
        [ValidateNotNullOrEmpty()]
        [Alias('PokeConfFile')]
        [string]$PokeAPIConfigFile = 'config.psd1'
    )

    begin {
        $PokeAPIConfig = Join-Path -Path $PokeAPIConfigPath -ChildPath $PokeAPIConfigFile
    }

    process {

        $ImportedBaseURI = $null

        if ( Test-Path -Path $PokeAPIConfig ) {

            $TmpConfig = Import-LocalizedData -BaseDirectory $PokeAPIConfigPath -FileName $PokeAPIConfigFile

            # PokeBaseURI is the key used by older versions of the module
            $SavedBaseURI = if ($TmpConfig.PokeAPIModuleBaseUri) { $TmpConfig.PokeAPIModuleBaseUri } else { $TmpConfig.PokeBaseURI }

            if ($SavedBaseURI) {
                $ImportedBaseURI = $SavedBaseURI
                Write-Verbose "PokeAPI Module configuration loaded successfully from [ $PokeAPIConfig ]"
            }
            else {
                Write-Warning "The PokeAPI configuration file [ $PokeAPIConfig ] does not contain a PokeAPIModuleBaseUri value, using the default"
            }

        }
        else {
            Write-Verbose "No configuration file found at [ $PokeAPIConfig ] run Export-PokeAPIModuleSettings to save your settings."
        }

        # Add-PokeAPIBaseURI strips a potentially superfluous slash (/) and falls back to the default URI
        if ($ImportedBaseURI) { Add-PokeAPIBaseURI -BaseURI $ImportedBaseURI } else { Add-PokeAPIBaseURI }

    }

    end {}

}
#EndRegion '.\Private\ModuleSettings\Import-PokeAPIModuleSettings.ps1' 102
#Region '.\Private\ModuleSettings\Initialize-PokeAPIModuleSettings.ps1' -1

function Initialize-PokeAPIModuleSettings {
<#
    .SYNOPSIS
        Initializes the PokeAPI module settings.

    .DESCRIPTION
        The Initialize-PokeAPIModuleSettings cmdlet prepares the module for use.

        It enables TLS 1.2 in Windows PowerShell, creates an empty in-memory response
        cache, and loads either the saved PokeAPI configuration or the default
        PokeAPI base URI into the current session.

        The POKEAPI_BASE_URI environment variable overrides the saved or default base URI
        and a descriptive User-Agent is defined for every request.

        This function runs automatically when the module is imported.

    .EXAMPLE
        Initialize-PokeAPIModuleSettings

        Resets the response cache and reloads the saved PokeAPI configuration

    .NOTES
        The Initialize-PokeModuleSettings alias is kept for older scripts.

    .LINK
        https://celerium.github.io/Celerium.PokeAPI/site/Internal/Initialize-PokeAPIModuleSettings.html
#>

    [CmdletBinding(SupportsShouldProcess)]
    [Alias('Initialize-PokeModuleSettings')]
    Param ()

    begin {

        $ModuleVersion = if ($MyInvocation.MyCommand.Version) { $MyInvocation.MyCommand.Version.ToString() } else { 'Unknown' }

        # PokeAPI asks API consumers to identify themselves
        switch ($PSVersionTable.PSEdition){
            'Core'      { $UserAgent = "Celerium.PokeAPI/$ModuleVersion (+https://github.com/Celerium/Celerium.PokeAPI) - PowerShell/$($PSVersionTable.PSVersion) ($($PSVersionTable.Platform) $($PSVersionTable.OS))" }
            'Desktop'   { $UserAgent = "Celerium.PokeAPI/$ModuleVersion (+https://github.com/Celerium/Celerium.PokeAPI) - WindowsPowerShell/$($PSVersionTable.PSVersion) ($($PSVersionTable.BuildVersion))" }
            default     { $UserAgent = "Celerium.PokeAPI/$ModuleVersion (+https://github.com/Celerium/Celerium.PokeAPI) - PowerShell/$($PSVersionTable.PSVersion)" }
        }

    }

    process {

        if ( $PSCmdlet.ShouldProcess('PokeAPI module', 'Initialize settings') ) {

            Set-Variable -Name 'PokeAPIModuleUserAgent' -Value $UserAgent -Scope Global -Force

            # PokeAPI is only served over TLS 1.2+ and Windows PowerShell 5.1 may not enable it by default
            if ($PSEdition -eq 'Desktop') {
                [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
            }

            $script:PokeAPIResponseCache = @{}

            Import-PokeAPIModuleSettings -Verbose:$false

            # The environment variable takes precedence & is the recommended method for CI/CD, Linux, & macOS
            if ($env:POKEAPI_BASE_URI) {
                try { Add-PokeAPIBaseURI -BaseURI $env:POKEAPI_BASE_URI -ErrorAction Stop }
                catch { Write-Warning "The POKEAPI_BASE_URI environment variable is not valid - $($_.Exception.Message)" }
            }

        }

    }

    end {}

}

#Used to auto load either baseline settings or saved configurations when the module is imported
Initialize-PokeAPIModuleSettings
#EndRegion '.\Private\ModuleSettings\Initialize-PokeAPIModuleSettings.ps1' 78
#Region '.\Private\ModuleSettings\Remove-PokeAPIModuleSettings.ps1' -1

function Remove-PokeAPIModuleSettings {
<#
    .SYNOPSIS
        Removes the stored PokeAPI configuration folder.

    .DESCRIPTION
        The Remove-PokeAPIModuleSettings cmdlet removes the PokeAPI folder and its files.
        This cmdlet also has the option to remove the PokeAPI variables as well.

        By default configuration files are stored in the following location and will be removed:
            $env:USERPROFILE\PokeAPI

    .PARAMETER PokeAPIConfigPath
        Define the location of the PokeAPI configuration folder.

        By default the configuration folder is located at:
            $env:USERPROFILE\PokeAPI

    .PARAMETER AndVariables
        Define if the PokeAPI variables should be removed as well.

        By default the variables are not removed.

    .EXAMPLE
        Remove-PokeAPIModuleSettings

        Checks to see if the default configuration folder exists and removes it if it does.

        The default location of the PokeAPI configuration folder is:
            $env:USERPROFILE\PokeAPI

    .EXAMPLE
        Remove-PokeAPIModuleSettings -PokeAPIConfigPath C:\PokeAPI -AndVariables

        Checks to see if the defined configuration folder exists and removes it if it does.
        If PokeAPI variables exist then they are removed as well.

        The location of the PokeAPI configuration folder in this example is:
            C:\PokeAPI

    .NOTES
        The Remove-PokeModuleSettings alias is kept for older scripts.

    .LINK
        https://celerium.github.io/Celerium.PokeAPI/site/Internal/Remove-PokeAPIModuleSettings.html
#>

    [CmdletBinding(SupportsShouldProcess, DefaultParameterSetName = 'Set')]
    [Alias('Remove-PokeModuleSettings')]
    Param (
        [Parameter(ParameterSetName = 'Set')]
        [ValidateNotNullOrEmpty()]
        [Alias('PokeConfPath')]
        [string]$PokeAPIConfigPath = $(Join-Path -Path $HOME -ChildPath $(if ($IsWindows -or $PSEdition -eq 'Desktop'){'PokeAPI'}else{'.PokeAPI'}) ),

        [Parameter(ParameterSetName = 'Set')]
        [switch]$AndVariables
    )

    begin {}

    process {

        if ( Test-Path -Path $PokeAPIConfigPath ) {

            if ( $PSCmdlet.ShouldProcess($PokeAPIConfigPath, 'Remove PokeAPI configuration folder') ) {

                Remove-Item -Path $PokeAPIConfigPath -Recurse -Force

                if ($AndVariables) {
                    Remove-PokeAPIBaseURI -Confirm:$false
                }

                if ( -not (Test-Path -Path $PokeAPIConfigPath) ) {
                    Write-Output "The PokeAPI configuration folder has been removed successfully from [ $PokeAPIConfigPath ]"
                }
                else {
                    Write-Error "The PokeAPI configuration folder could not be removed from [ $PokeAPIConfigPath ]"
                }

            }

        }
        else {
            Write-Warning "No configuration folder found at [ $PokeAPIConfigPath ]"
        }

    }

    end {}

}
#EndRegion '.\Private\ModuleSettings\Remove-PokeAPIModuleSettings.ps1' 93
#Region '.\Public\Berry\Get-PokeBerry.ps1' -1

function Get-PokeBerry {
<#
    .SYNOPSIS
        Gets berries from PokeAPI

    .DESCRIPTION
        The Get-PokeBerry cmdlet gets berries from PokeAPI

        Berries are small fruits that can provide HP and status condition restoration, stat enhancement, and even damage negation when eaten by Pokemon.

    .PARAMETER Id
        Defines id of the resource

    .PARAMETER Name
        Defines name of the resource

    .PARAMETER Offset
        Defines the resource to start from when listing resources

        By default the list starts at the first resource

    .PARAMETER Limit
        Defines the amount of resources to return with each page

        By default only 20 resources are returned

    .PARAMETER AllResults
        Returns all resources from an endpoint by following each next page link

        If the Limit parameter is not defined then 100 resources are requested per page

    .PARAMETER Query
        Defines a case-insensitive search applied to the name of the resources

        This is only available on a self-hosted PokeAPI and is not supported by pokeapi.co

    .PARAMETER NoCache
        Bypasses the in-memory response cache and requests the resource from PokeAPI

        By default successful responses are cached for one hour

    .EXAMPLE
        Get-PokeBerry

        Gets the first 20 berries

    .EXAMPLE
        Get-PokeBerry -Offset 20 -Limit 100

        Gets the next 100 berries after skipping the first 20

    .EXAMPLE
        Get-PokeBerry -AllResults

        Gets all of the berries using 100 resources per page

    .EXAMPLE
        Get-PokeBerry -Id 1

        Gets the berry with the defined id

    .EXAMPLE
        Get-PokeBerry -Name cheri

        Gets the berry with the defined name

    .OUTPUTS
        System.Management.Automation.PSCustomObject

        Getting a resource by Id or Name returns the [ BerryDetail ] schema from the PokeAPI OpenAPI spec

        Listing resources returns the [ PaginatedBerrySummaryList ] schema from the PokeAPI OpenAPI spec

    .NOTES
        Endpoint : GET /berry
        Endpoint : GET /berry/{id}
        Endpoint : GET /berry/{name}

    .LINK
        https://celerium.github.io/Celerium.PokeAPI/site/Berry/Get-PokeBerry.html
#>

    [CmdletBinding(DefaultParameterSetName = 'ByAll')]
    Param (
        [Parameter(Mandatory = $true, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true, ParameterSetName = 'ById')]
        [ValidateRange(1, [Int]::MaxValue)]
        [Int]$Id,

        [Parameter(Mandatory = $true, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true, ParameterSetName = 'ByName')]
        [ValidatePattern('^[A-Za-z0-9-]+$')]
        [string]$Name,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateRange(0, [Int]::MaxValue)]
        [Int]$Offset,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateRange(1, [Int]::MaxValue)]
        [Int]$Limit,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [Alias('AllPages')]
        [Switch]$AllResults,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateNotNullOrEmpty()]
        [string]$Query,

        [Parameter(Mandatory = $false)]
        [Switch]$NoCache
    )

    begin {}

    process {

        switch ($PSCmdlet.ParameterSetName) {
            'ByAll'  { $ResourceUri = '/berry' }
            'ById'   { $ResourceUri = "/berry/$Id" }
            'ByName' { $ResourceUri = "/berry/$($Name.ToLowerInvariant())" }
        }

        Write-Verbose "[ Get-PokeBerry ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        Set-Variable -Name 'Get_PokeBerry_Parameters' -Value $PSBoundParameters -Scope Global -Force -Confirm:$false -WhatIf:$false

        Invoke-PokeAPIRequest -Method GET -ResourceUri $ResourceUri -UriFilter $PSBoundParameters -AllResults:$AllResults -NoCache:$NoCache

    }

    end {}

}
#EndRegion '.\Public\Berry\Get-PokeBerry.ps1' 134
#Region '.\Public\Berry\Get-PokeBerryFirmness.ps1' -1

function Get-PokeBerryFirmness {
<#
    .SYNOPSIS
        Gets berry firmnesses from PokeAPI

    .DESCRIPTION
        The Get-PokeBerryFirmness cmdlet gets berry firmnesses from PokeAPI

        Berries can be soft or hard. Firmness is used when making Pokeblocks or Poffins.

    .PARAMETER Id
        Defines id of the resource

    .PARAMETER Name
        Defines name of the resource

    .PARAMETER Offset
        Defines the resource to start from when listing resources

        By default the list starts at the first resource

    .PARAMETER Limit
        Defines the amount of resources to return with each page

        By default only 20 resources are returned

    .PARAMETER AllResults
        Returns all resources from an endpoint by following each next page link

        If the Limit parameter is not defined then 100 resources are requested per page

    .PARAMETER Query
        Defines a case-insensitive search applied to the name of the resources

        This is only available on a self-hosted PokeAPI and is not supported by pokeapi.co

    .PARAMETER NoCache
        Bypasses the in-memory response cache and requests the resource from PokeAPI

        By default successful responses are cached for one hour

    .EXAMPLE
        Get-PokeBerryFirmness

        Gets the first 20 berry firmnesses

    .EXAMPLE
        Get-PokeBerryFirmness -Offset 20 -Limit 100

        Gets the next 100 berry firmnesses after skipping the first 20

    .EXAMPLE
        Get-PokeBerryFirmness -AllResults

        Gets all of the berry firmnesses using 100 resources per page

    .EXAMPLE
        Get-PokeBerryFirmness -Id 1

        Gets the berry firmness with the defined id

    .EXAMPLE
        Get-PokeBerryFirmness -Name very-soft

        Gets the berry firmness with the defined name

    .OUTPUTS
        System.Management.Automation.PSCustomObject

        Getting a resource by Id or Name returns the [ BerryFirmnessDetail ] schema from the PokeAPI OpenAPI spec

        Listing resources returns the [ PaginatedBerryFirmnessSummaryList ] schema from the PokeAPI OpenAPI spec

    .NOTES
        Endpoint : GET /berry-firmness
        Endpoint : GET /berry-firmness/{id}
        Endpoint : GET /berry-firmness/{name}

    .LINK
        https://celerium.github.io/Celerium.PokeAPI/site/Berry/Get-PokeBerryFirmness.html
#>

    [CmdletBinding(DefaultParameterSetName = 'ByAll')]
    Param (
        [Parameter(Mandatory = $true, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true, ParameterSetName = 'ById')]
        [ValidateRange(1, [Int]::MaxValue)]
        [Int]$Id,

        [Parameter(Mandatory = $true, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true, ParameterSetName = 'ByName')]
        [ValidatePattern('^[A-Za-z0-9-]+$')]
        [string]$Name,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateRange(0, [Int]::MaxValue)]
        [Int]$Offset,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateRange(1, [Int]::MaxValue)]
        [Int]$Limit,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [Alias('AllPages')]
        [Switch]$AllResults,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateNotNullOrEmpty()]
        [string]$Query,

        [Parameter(Mandatory = $false)]
        [Switch]$NoCache
    )

    begin {}

    process {

        switch ($PSCmdlet.ParameterSetName) {
            'ByAll'  { $ResourceUri = '/berry-firmness' }
            'ById'   { $ResourceUri = "/berry-firmness/$Id" }
            'ByName' { $ResourceUri = "/berry-firmness/$($Name.ToLowerInvariant())" }
        }

        Write-Verbose "[ Get-PokeBerryFirmness ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        Set-Variable -Name 'Get_PokeBerryFirmness_Parameters' -Value $PSBoundParameters -Scope Global -Force -Confirm:$false -WhatIf:$false

        Invoke-PokeAPIRequest -Method GET -ResourceUri $ResourceUri -UriFilter $PSBoundParameters -AllResults:$AllResults -NoCache:$NoCache

    }

    end {}

}
#EndRegion '.\Public\Berry\Get-PokeBerryFirmness.ps1' 134
#Region '.\Public\Berry\Get-PokeBerryFlavor.ps1' -1

function Get-PokeBerryFlavor {
<#
    .SYNOPSIS
        Gets berry flavors from PokeAPI

    .DESCRIPTION
        The Get-PokeBerryFlavor cmdlet gets berry flavors from PokeAPI

        Flavors determine whether a Pokemon will benefit or suffer from eating a berry based on their nature.

    .PARAMETER Id
        Defines id of the resource

    .PARAMETER Name
        Defines name of the resource

    .PARAMETER Offset
        Defines the resource to start from when listing resources

        By default the list starts at the first resource

    .PARAMETER Limit
        Defines the amount of resources to return with each page

        By default only 20 resources are returned

    .PARAMETER AllResults
        Returns all resources from an endpoint by following each next page link

        If the Limit parameter is not defined then 100 resources are requested per page

    .PARAMETER Query
        Defines a case-insensitive search applied to the name of the resources

        This is only available on a self-hosted PokeAPI and is not supported by pokeapi.co

    .PARAMETER NoCache
        Bypasses the in-memory response cache and requests the resource from PokeAPI

        By default successful responses are cached for one hour

    .EXAMPLE
        Get-PokeBerryFlavor

        Gets the first 20 berry flavors

    .EXAMPLE
        Get-PokeBerryFlavor -Offset 20 -Limit 100

        Gets the next 100 berry flavors after skipping the first 20

    .EXAMPLE
        Get-PokeBerryFlavor -AllResults

        Gets all of the berry flavors using 100 resources per page

    .EXAMPLE
        Get-PokeBerryFlavor -Id 1

        Gets the berry flavor with the defined id

    .EXAMPLE
        Get-PokeBerryFlavor -Name spicy

        Gets the berry flavor with the defined name

    .OUTPUTS
        System.Management.Automation.PSCustomObject

        Getting a resource by Id or Name returns the [ BerryFlavorDetail ] schema from the PokeAPI OpenAPI spec

        Listing resources returns the [ PaginatedBerryFlavorSummaryList ] schema from the PokeAPI OpenAPI spec

    .NOTES
        Endpoint : GET /berry-flavor
        Endpoint : GET /berry-flavor/{id}
        Endpoint : GET /berry-flavor/{name}

    .LINK
        https://celerium.github.io/Celerium.PokeAPI/site/Berry/Get-PokeBerryFlavor.html
#>

    [CmdletBinding(DefaultParameterSetName = 'ByAll')]
    Param (
        [Parameter(Mandatory = $true, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true, ParameterSetName = 'ById')]
        [ValidateRange(1, [Int]::MaxValue)]
        [Int]$Id,

        [Parameter(Mandatory = $true, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true, ParameterSetName = 'ByName')]
        [ValidatePattern('^[A-Za-z0-9-]+$')]
        [string]$Name,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateRange(0, [Int]::MaxValue)]
        [Int]$Offset,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateRange(1, [Int]::MaxValue)]
        [Int]$Limit,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [Alias('AllPages')]
        [Switch]$AllResults,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateNotNullOrEmpty()]
        [string]$Query,

        [Parameter(Mandatory = $false)]
        [Switch]$NoCache
    )

    begin {}

    process {

        switch ($PSCmdlet.ParameterSetName) {
            'ByAll'  { $ResourceUri = '/berry-flavor' }
            'ById'   { $ResourceUri = "/berry-flavor/$Id" }
            'ByName' { $ResourceUri = "/berry-flavor/$($Name.ToLowerInvariant())" }
        }

        Write-Verbose "[ Get-PokeBerryFlavor ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        Set-Variable -Name 'Get_PokeBerryFlavor_Parameters' -Value $PSBoundParameters -Scope Global -Force -Confirm:$false -WhatIf:$false

        Invoke-PokeAPIRequest -Method GET -ResourceUri $ResourceUri -UriFilter $PSBoundParameters -AllResults:$AllResults -NoCache:$NoCache

    }

    end {}

}
#EndRegion '.\Public\Berry\Get-PokeBerryFlavor.ps1' 134
#Region '.\Public\Contest\Get-PokeContestEffect.ps1' -1

function Get-PokeContestEffect {
<#
    .SYNOPSIS
        Gets contest effects from PokeAPI

    .DESCRIPTION
        The Get-PokeContestEffect cmdlet gets contest effects from PokeAPI

        Contest effects refer to the effects of moves when used in contests.

    .PARAMETER Id
        Defines id of the resource

    .PARAMETER Offset
        Defines the resource to start from when listing resources

        By default the list starts at the first resource

    .PARAMETER Limit
        Defines the amount of resources to return with each page

        By default only 20 resources are returned

    .PARAMETER AllResults
        Returns all resources from an endpoint by following each next page link

        If the Limit parameter is not defined then 100 resources are requested per page

    .PARAMETER Query
        Defines a case-insensitive search applied to the name of the resources

        This is only available on a self-hosted PokeAPI and is not supported by pokeapi.co

    .PARAMETER NoCache
        Bypasses the in-memory response cache and requests the resource from PokeAPI

        By default successful responses are cached for one hour

    .EXAMPLE
        Get-PokeContestEffect

        Gets the first 20 contest effects

    .EXAMPLE
        Get-PokeContestEffect -Offset 20 -Limit 100

        Gets the next 100 contest effects after skipping the first 20

    .EXAMPLE
        Get-PokeContestEffect -AllResults

        Gets all of the contest effects using 100 resources per page

    .EXAMPLE
        Get-PokeContestEffect -Id 1

        Gets the contest effect with the defined id

    .OUTPUTS
        System.Management.Automation.PSCustomObject

        Getting a resource by Id or Name returns the [ ContestEffectDetail ] schema from the PokeAPI OpenAPI spec

        Listing resources returns the [ PaginatedContestEffectSummaryList ] schema from the PokeAPI OpenAPI spec

    .NOTES
        Endpoint : GET /contest-effect
        Endpoint : GET /contest-effect/{id}

    .LINK
        https://celerium.github.io/Celerium.PokeAPI/site/Contest/Get-PokeContestEffect.html
#>

    [CmdletBinding(DefaultParameterSetName = 'ByAll')]
    Param (
        [Parameter(Mandatory = $true, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true, ParameterSetName = 'ById')]
        [ValidateRange(1, [Int]::MaxValue)]
        [Int]$Id,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateRange(0, [Int]::MaxValue)]
        [Int]$Offset,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateRange(1, [Int]::MaxValue)]
        [Int]$Limit,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [Alias('AllPages')]
        [Switch]$AllResults,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateNotNullOrEmpty()]
        [string]$Query,

        [Parameter(Mandatory = $false)]
        [Switch]$NoCache
    )

    begin {}

    process {

        switch ($PSCmdlet.ParameterSetName) {
            'ByAll'  { $ResourceUri = '/contest-effect' }
            'ById'   { $ResourceUri = "/contest-effect/$Id" }
        }

        Write-Verbose "[ Get-PokeContestEffect ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        Set-Variable -Name 'Get_PokeContestEffect_Parameters' -Value $PSBoundParameters -Scope Global -Force -Confirm:$false -WhatIf:$false

        Invoke-PokeAPIRequest -Method GET -ResourceUri $ResourceUri -UriFilter $PSBoundParameters -AllResults:$AllResults -NoCache:$NoCache

    }

    end {}

}
#EndRegion '.\Public\Contest\Get-PokeContestEffect.ps1' 120
#Region '.\Public\Contest\Get-PokeContestSuperEffect.ps1' -1

function Get-PokeContestSuperEffect {
<#
    .SYNOPSIS
        Gets super contest effects from PokeAPI

    .DESCRIPTION
        The Get-PokeContestSuperEffect cmdlet gets super contest effects from PokeAPI

        Super contest effects refer to the effects of moves when used in super contests.

    .PARAMETER Id
        Defines id of the resource

    .PARAMETER Offset
        Defines the resource to start from when listing resources

        By default the list starts at the first resource

    .PARAMETER Limit
        Defines the amount of resources to return with each page

        By default only 20 resources are returned

    .PARAMETER AllResults
        Returns all resources from an endpoint by following each next page link

        If the Limit parameter is not defined then 100 resources are requested per page

    .PARAMETER Query
        Defines a case-insensitive search applied to the name of the resources

        This is only available on a self-hosted PokeAPI and is not supported by pokeapi.co

    .PARAMETER NoCache
        Bypasses the in-memory response cache and requests the resource from PokeAPI

        By default successful responses are cached for one hour

    .EXAMPLE
        Get-PokeContestSuperEffect

        Gets the first 20 super contest effects

    .EXAMPLE
        Get-PokeContestSuperEffect -Offset 20 -Limit 100

        Gets the next 100 super contest effects after skipping the first 20

    .EXAMPLE
        Get-PokeContestSuperEffect -AllResults

        Gets all of the super contest effects using 100 resources per page

    .EXAMPLE
        Get-PokeContestSuperEffect -Id 1

        Gets the super contest effect with the defined id

    .OUTPUTS
        System.Management.Automation.PSCustomObject

        Getting a resource by Id or Name returns the [ SuperContestEffectDetail ] schema from the PokeAPI OpenAPI spec

        Listing resources returns the [ PaginatedSuperContestEffectSummaryList ] schema from the PokeAPI OpenAPI spec

    .NOTES
        Endpoint : GET /super-contest-effect
        Endpoint : GET /super-contest-effect/{id}

    .LINK
        https://celerium.github.io/Celerium.PokeAPI/site/Contest/Get-PokeContestSuperEffect.html
#>

    [CmdletBinding(DefaultParameterSetName = 'ByAll')]
    Param (
        [Parameter(Mandatory = $true, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true, ParameterSetName = 'ById')]
        [ValidateRange(1, [Int]::MaxValue)]
        [Int]$Id,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateRange(0, [Int]::MaxValue)]
        [Int]$Offset,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateRange(1, [Int]::MaxValue)]
        [Int]$Limit,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [Alias('AllPages')]
        [Switch]$AllResults,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateNotNullOrEmpty()]
        [string]$Query,

        [Parameter(Mandatory = $false)]
        [Switch]$NoCache
    )

    begin {}

    process {

        switch ($PSCmdlet.ParameterSetName) {
            'ByAll'  { $ResourceUri = '/super-contest-effect' }
            'ById'   { $ResourceUri = "/super-contest-effect/$Id" }
        }

        Write-Verbose "[ Get-PokeContestSuperEffect ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        Set-Variable -Name 'Get_PokeContestSuperEffect_Parameters' -Value $PSBoundParameters -Scope Global -Force -Confirm:$false -WhatIf:$false

        Invoke-PokeAPIRequest -Method GET -ResourceUri $ResourceUri -UriFilter $PSBoundParameters -AllResults:$AllResults -NoCache:$NoCache

    }

    end {}

}
#EndRegion '.\Public\Contest\Get-PokeContestSuperEffect.ps1' 120
#Region '.\Public\Contest\Get-PokeContestType.ps1' -1

function Get-PokeContestType {
<#
    .SYNOPSIS
        Gets contest types from PokeAPI

    .DESCRIPTION
        The Get-PokeContestType cmdlet gets contest types from PokeAPI

        Contest types are categories judges used to weigh a Pokemon's condition in Pokemon contests.

    .PARAMETER Id
        Defines id of the resource

    .PARAMETER Name
        Defines name of the resource

    .PARAMETER Offset
        Defines the resource to start from when listing resources

        By default the list starts at the first resource

    .PARAMETER Limit
        Defines the amount of resources to return with each page

        By default only 20 resources are returned

    .PARAMETER AllResults
        Returns all resources from an endpoint by following each next page link

        If the Limit parameter is not defined then 100 resources are requested per page

    .PARAMETER Query
        Defines a case-insensitive search applied to the name of the resources

        This is only available on a self-hosted PokeAPI and is not supported by pokeapi.co

    .PARAMETER NoCache
        Bypasses the in-memory response cache and requests the resource from PokeAPI

        By default successful responses are cached for one hour

    .EXAMPLE
        Get-PokeContestType

        Gets the first 20 contest types

    .EXAMPLE
        Get-PokeContestType -Offset 20 -Limit 100

        Gets the next 100 contest types after skipping the first 20

    .EXAMPLE
        Get-PokeContestType -AllResults

        Gets all of the contest types using 100 resources per page

    .EXAMPLE
        Get-PokeContestType -Id 1

        Gets the contest type with the defined id

    .EXAMPLE
        Get-PokeContestType -Name cool

        Gets the contest type with the defined name

    .OUTPUTS
        System.Management.Automation.PSCustomObject

        Getting a resource by Id or Name returns the [ ContestTypeDetail ] schema from the PokeAPI OpenAPI spec

        Listing resources returns the [ PaginatedContestTypeSummaryList ] schema from the PokeAPI OpenAPI spec

    .NOTES
        Endpoint : GET /contest-type
        Endpoint : GET /contest-type/{id}
        Endpoint : GET /contest-type/{name}

    .LINK
        https://celerium.github.io/Celerium.PokeAPI/site/Contest/Get-PokeContestType.html
#>

    [CmdletBinding(DefaultParameterSetName = 'ByAll')]
    Param (
        [Parameter(Mandatory = $true, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true, ParameterSetName = 'ById')]
        [ValidateRange(1, [Int]::MaxValue)]
        [Int]$Id,

        [Parameter(Mandatory = $true, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true, ParameterSetName = 'ByName')]
        [ValidatePattern('^[A-Za-z0-9-]+$')]
        [string]$Name,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateRange(0, [Int]::MaxValue)]
        [Int]$Offset,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateRange(1, [Int]::MaxValue)]
        [Int]$Limit,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [Alias('AllPages')]
        [Switch]$AllResults,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateNotNullOrEmpty()]
        [string]$Query,

        [Parameter(Mandatory = $false)]
        [Switch]$NoCache
    )

    begin {}

    process {

        switch ($PSCmdlet.ParameterSetName) {
            'ByAll'  { $ResourceUri = '/contest-type' }
            'ById'   { $ResourceUri = "/contest-type/$Id" }
            'ByName' { $ResourceUri = "/contest-type/$($Name.ToLowerInvariant())" }
        }

        Write-Verbose "[ Get-PokeContestType ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        Set-Variable -Name 'Get_PokeContestType_Parameters' -Value $PSBoundParameters -Scope Global -Force -Confirm:$false -WhatIf:$false

        Invoke-PokeAPIRequest -Method GET -ResourceUri $ResourceUri -UriFilter $PSBoundParameters -AllResults:$AllResults -NoCache:$NoCache

    }

    end {}

}
#EndRegion '.\Public\Contest\Get-PokeContestType.ps1' 134
#Region '.\Public\Currency\Get-PokeCurrency.ps1' -1

function Get-PokeCurrency {
<#
    .SYNOPSIS
        Gets currencies from PokeAPI

    .DESCRIPTION
        The Get-PokeCurrency cmdlet gets currencies from PokeAPI

        Currencies are forms of money used throughout the Pokemon games to purchase items, services, and participate in various game mechanics.

    .PARAMETER Id
        Defines id of the resource

    .PARAMETER Name
        Defines name of the resource

    .PARAMETER Offset
        Defines the resource to start from when listing resources

        By default the list starts at the first resource

    .PARAMETER Limit
        Defines the amount of resources to return with each page

        By default only 20 resources are returned

    .PARAMETER AllResults
        Returns all resources from an endpoint by following each next page link

        If the Limit parameter is not defined then 100 resources are requested per page

    .PARAMETER Query
        Defines a case-insensitive search applied to the name of the resources

        This is only available on a self-hosted PokeAPI and is not supported by pokeapi.co

    .PARAMETER NoCache
        Bypasses the in-memory response cache and requests the resource from PokeAPI

        By default successful responses are cached for one hour

    .EXAMPLE
        Get-PokeCurrency

        Gets the first 20 currencies

    .EXAMPLE
        Get-PokeCurrency -Offset 20 -Limit 100

        Gets the next 100 currencies after skipping the first 20

    .EXAMPLE
        Get-PokeCurrency -AllResults

        Gets all of the currencies using 100 resources per page

    .EXAMPLE
        Get-PokeCurrency -Id 1

        Gets the currency with the defined id

    .EXAMPLE
        Get-PokeCurrency -Name poke-dollar

        Gets the currency with the defined name

    .OUTPUTS
        System.Management.Automation.PSCustomObject

        Getting a resource by Id or Name returns the [ CurrencyDetail ] schema from the PokeAPI OpenAPI spec

        Listing resources returns the [ PaginatedCurrencySummaryList ] schema from the PokeAPI OpenAPI spec

    .NOTES
        Endpoint : GET /currency
        Endpoint : GET /currency/{id}
        Endpoint : GET /currency/{name}

    .LINK
        https://celerium.github.io/Celerium.PokeAPI/site/Currency/Get-PokeCurrency.html
#>

    [CmdletBinding(DefaultParameterSetName = 'ByAll')]
    Param (
        [Parameter(Mandatory = $true, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true, ParameterSetName = 'ById')]
        [ValidateRange(1, [Int]::MaxValue)]
        [Int]$Id,

        [Parameter(Mandatory = $true, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true, ParameterSetName = 'ByName')]
        [ValidatePattern('^[A-Za-z0-9-]+$')]
        [string]$Name,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateRange(0, [Int]::MaxValue)]
        [Int]$Offset,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateRange(1, [Int]::MaxValue)]
        [Int]$Limit,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [Alias('AllPages')]
        [Switch]$AllResults,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateNotNullOrEmpty()]
        [string]$Query,

        [Parameter(Mandatory = $false)]
        [Switch]$NoCache
    )

    begin {}

    process {

        switch ($PSCmdlet.ParameterSetName) {
            'ByAll'  { $ResourceUri = '/currency' }
            'ById'   { $ResourceUri = "/currency/$Id" }
            'ByName' { $ResourceUri = "/currency/$($Name.ToLowerInvariant())" }
        }

        Write-Verbose "[ Get-PokeCurrency ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        Set-Variable -Name 'Get_PokeCurrency_Parameters' -Value $PSBoundParameters -Scope Global -Force -Confirm:$false -WhatIf:$false

        Invoke-PokeAPIRequest -Method GET -ResourceUri $ResourceUri -UriFilter $PSBoundParameters -AllResults:$AllResults -NoCache:$NoCache

    }

    end {}

}
#EndRegion '.\Public\Currency\Get-PokeCurrency.ps1' 134
#Region '.\Public\Encounter\Get-PokeEncounterCondition.ps1' -1

function Get-PokeEncounterCondition {
<#
    .SYNOPSIS
        Gets encounter conditions from PokeAPI

    .DESCRIPTION
        The Get-PokeEncounterCondition cmdlet gets encounter conditions from PokeAPI

        Conditions which affect what pokemon might appear in the wild, e.g., day or night.

    .PARAMETER Id
        Defines id of the resource

    .PARAMETER Name
        Defines name of the resource

    .PARAMETER Offset
        Defines the resource to start from when listing resources

        By default the list starts at the first resource

    .PARAMETER Limit
        Defines the amount of resources to return with each page

        By default only 20 resources are returned

    .PARAMETER AllResults
        Returns all resources from an endpoint by following each next page link

        If the Limit parameter is not defined then 100 resources are requested per page

    .PARAMETER Query
        Defines a case-insensitive search applied to the name of the resources

        This is only available on a self-hosted PokeAPI and is not supported by pokeapi.co

    .PARAMETER NoCache
        Bypasses the in-memory response cache and requests the resource from PokeAPI

        By default successful responses are cached for one hour

    .EXAMPLE
        Get-PokeEncounterCondition

        Gets the first 20 encounter conditions

    .EXAMPLE
        Get-PokeEncounterCondition -Offset 20 -Limit 100

        Gets the next 100 encounter conditions after skipping the first 20

    .EXAMPLE
        Get-PokeEncounterCondition -AllResults

        Gets all of the encounter conditions using 100 resources per page

    .EXAMPLE
        Get-PokeEncounterCondition -Id 1

        Gets the encounter condition with the defined id

    .EXAMPLE
        Get-PokeEncounterCondition -Name swarm

        Gets the encounter condition with the defined name

    .OUTPUTS
        System.Management.Automation.PSCustomObject

        Getting a resource by Id or Name returns the [ EncounterConditionDetail ] schema from the PokeAPI OpenAPI spec

        Listing resources returns the [ PaginatedEncounterConditionSummaryList ] schema from the PokeAPI OpenAPI spec

    .NOTES
        Endpoint : GET /encounter-condition
        Endpoint : GET /encounter-condition/{id}
        Endpoint : GET /encounter-condition/{name}

    .LINK
        https://celerium.github.io/Celerium.PokeAPI/site/Encounter/Get-PokeEncounterCondition.html
#>

    [CmdletBinding(DefaultParameterSetName = 'ByAll')]
    Param (
        [Parameter(Mandatory = $true, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true, ParameterSetName = 'ById')]
        [ValidateRange(1, [Int]::MaxValue)]
        [Int]$Id,

        [Parameter(Mandatory = $true, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true, ParameterSetName = 'ByName')]
        [ValidatePattern('^[A-Za-z0-9-]+$')]
        [string]$Name,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateRange(0, [Int]::MaxValue)]
        [Int]$Offset,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateRange(1, [Int]::MaxValue)]
        [Int]$Limit,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [Alias('AllPages')]
        [Switch]$AllResults,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateNotNullOrEmpty()]
        [string]$Query,

        [Parameter(Mandatory = $false)]
        [Switch]$NoCache
    )

    begin {}

    process {

        switch ($PSCmdlet.ParameterSetName) {
            'ByAll'  { $ResourceUri = '/encounter-condition' }
            'ById'   { $ResourceUri = "/encounter-condition/$Id" }
            'ByName' { $ResourceUri = "/encounter-condition/$($Name.ToLowerInvariant())" }
        }

        Write-Verbose "[ Get-PokeEncounterCondition ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        Set-Variable -Name 'Get_PokeEncounterCondition_Parameters' -Value $PSBoundParameters -Scope Global -Force -Confirm:$false -WhatIf:$false

        Invoke-PokeAPIRequest -Method GET -ResourceUri $ResourceUri -UriFilter $PSBoundParameters -AllResults:$AllResults -NoCache:$NoCache

    }

    end {}

}
#EndRegion '.\Public\Encounter\Get-PokeEncounterCondition.ps1' 134
#Region '.\Public\Encounter\Get-PokeEncounterConditionValue.ps1' -1

function Get-PokeEncounterConditionValue {
<#
    .SYNOPSIS
        Gets encounter condition values from PokeAPI

    .DESCRIPTION
        The Get-PokeEncounterConditionValue cmdlet gets encounter condition values from PokeAPI

        Encounter condition values are the various states that an encounter condition can have, i.e., time of day can be either day or night.

    .PARAMETER Id
        Defines id of the resource

    .PARAMETER Name
        Defines name of the resource

    .PARAMETER Offset
        Defines the resource to start from when listing resources

        By default the list starts at the first resource

    .PARAMETER Limit
        Defines the amount of resources to return with each page

        By default only 20 resources are returned

    .PARAMETER AllResults
        Returns all resources from an endpoint by following each next page link

        If the Limit parameter is not defined then 100 resources are requested per page

    .PARAMETER Query
        Defines a case-insensitive search applied to the name of the resources

        This is only available on a self-hosted PokeAPI and is not supported by pokeapi.co

    .PARAMETER NoCache
        Bypasses the in-memory response cache and requests the resource from PokeAPI

        By default successful responses are cached for one hour

    .EXAMPLE
        Get-PokeEncounterConditionValue

        Gets the first 20 encounter condition values

    .EXAMPLE
        Get-PokeEncounterConditionValue -Offset 20 -Limit 100

        Gets the next 100 encounter condition values after skipping the first 20

    .EXAMPLE
        Get-PokeEncounterConditionValue -AllResults

        Gets all of the encounter condition values using 100 resources per page

    .EXAMPLE
        Get-PokeEncounterConditionValue -Id 1

        Gets the encounter condition value with the defined id

    .EXAMPLE
        Get-PokeEncounterConditionValue -Name swarm-yes

        Gets the encounter condition value with the defined name

    .OUTPUTS
        System.Management.Automation.PSCustomObject

        Getting a resource by Id or Name returns the [ EncounterConditionValueDetail ] schema from the PokeAPI OpenAPI spec

        Listing resources returns the [ PaginatedEncounterConditionValueSummaryList ] schema from the PokeAPI OpenAPI spec

    .NOTES
        Endpoint : GET /encounter-condition-value
        Endpoint : GET /encounter-condition-value/{id}
        Endpoint : GET /encounter-condition-value/{name}

    .LINK
        https://celerium.github.io/Celerium.PokeAPI/site/Encounter/Get-PokeEncounterConditionValue.html
#>

    [CmdletBinding(DefaultParameterSetName = 'ByAll')]
    Param (
        [Parameter(Mandatory = $true, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true, ParameterSetName = 'ById')]
        [ValidateRange(1, [Int]::MaxValue)]
        [Int]$Id,

        [Parameter(Mandatory = $true, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true, ParameterSetName = 'ByName')]
        [ValidatePattern('^[A-Za-z0-9-]+$')]
        [string]$Name,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateRange(0, [Int]::MaxValue)]
        [Int]$Offset,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateRange(1, [Int]::MaxValue)]
        [Int]$Limit,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [Alias('AllPages')]
        [Switch]$AllResults,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateNotNullOrEmpty()]
        [string]$Query,

        [Parameter(Mandatory = $false)]
        [Switch]$NoCache
    )

    begin {}

    process {

        switch ($PSCmdlet.ParameterSetName) {
            'ByAll'  { $ResourceUri = '/encounter-condition-value' }
            'ById'   { $ResourceUri = "/encounter-condition-value/$Id" }
            'ByName' { $ResourceUri = "/encounter-condition-value/$($Name.ToLowerInvariant())" }
        }

        Write-Verbose "[ Get-PokeEncounterConditionValue ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        Set-Variable -Name 'Get_PokeEncounterConditionValue_Parameters' -Value $PSBoundParameters -Scope Global -Force -Confirm:$false -WhatIf:$false

        Invoke-PokeAPIRequest -Method GET -ResourceUri $ResourceUri -UriFilter $PSBoundParameters -AllResults:$AllResults -NoCache:$NoCache

    }

    end {}

}
#EndRegion '.\Public\Encounter\Get-PokeEncounterConditionValue.ps1' 134
#Region '.\Public\Encounter\Get-PokeEncounterMethod.ps1' -1

function Get-PokeEncounterMethod {
<#
    .SYNOPSIS
        Gets encounter methods from PokeAPI

    .DESCRIPTION
        The Get-PokeEncounterMethod cmdlet gets encounter methods from PokeAPI

        Methods by which the player might can encounter Pokemon in the wild, e.g., walking in tall grass.

    .PARAMETER Id
        Defines id of the resource

    .PARAMETER Name
        Defines name of the resource

    .PARAMETER Offset
        Defines the resource to start from when listing resources

        By default the list starts at the first resource

    .PARAMETER Limit
        Defines the amount of resources to return with each page

        By default only 20 resources are returned

    .PARAMETER AllResults
        Returns all resources from an endpoint by following each next page link

        If the Limit parameter is not defined then 100 resources are requested per page

    .PARAMETER Query
        Defines a case-insensitive search applied to the name of the resources

        This is only available on a self-hosted PokeAPI and is not supported by pokeapi.co

    .PARAMETER NoCache
        Bypasses the in-memory response cache and requests the resource from PokeAPI

        By default successful responses are cached for one hour

    .EXAMPLE
        Get-PokeEncounterMethod

        Gets the first 20 encounter methods

    .EXAMPLE
        Get-PokeEncounterMethod -Offset 20 -Limit 100

        Gets the next 100 encounter methods after skipping the first 20

    .EXAMPLE
        Get-PokeEncounterMethod -AllResults

        Gets all of the encounter methods using 100 resources per page

    .EXAMPLE
        Get-PokeEncounterMethod -Id 1

        Gets the encounter method with the defined id

    .EXAMPLE
        Get-PokeEncounterMethod -Name walk

        Gets the encounter method with the defined name

    .OUTPUTS
        System.Management.Automation.PSCustomObject

        Getting a resource by Id or Name returns the [ EncounterMethodDetail ] schema from the PokeAPI OpenAPI spec

        Listing resources returns the [ PaginatedEncounterMethodSummaryList ] schema from the PokeAPI OpenAPI spec

    .NOTES
        Endpoint : GET /encounter-method
        Endpoint : GET /encounter-method/{id}
        Endpoint : GET /encounter-method/{name}

    .LINK
        https://celerium.github.io/Celerium.PokeAPI/site/Encounter/Get-PokeEncounterMethod.html
#>

    [CmdletBinding(DefaultParameterSetName = 'ByAll')]
    Param (
        [Parameter(Mandatory = $true, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true, ParameterSetName = 'ById')]
        [ValidateRange(1, [Int]::MaxValue)]
        [Int]$Id,

        [Parameter(Mandatory = $true, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true, ParameterSetName = 'ByName')]
        [ValidatePattern('^[A-Za-z0-9-]+$')]
        [string]$Name,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateRange(0, [Int]::MaxValue)]
        [Int]$Offset,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateRange(1, [Int]::MaxValue)]
        [Int]$Limit,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [Alias('AllPages')]
        [Switch]$AllResults,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateNotNullOrEmpty()]
        [string]$Query,

        [Parameter(Mandatory = $false)]
        [Switch]$NoCache
    )

    begin {}

    process {

        switch ($PSCmdlet.ParameterSetName) {
            'ByAll'  { $ResourceUri = '/encounter-method' }
            'ById'   { $ResourceUri = "/encounter-method/$Id" }
            'ByName' { $ResourceUri = "/encounter-method/$($Name.ToLowerInvariant())" }
        }

        Write-Verbose "[ Get-PokeEncounterMethod ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        Set-Variable -Name 'Get_PokeEncounterMethod_Parameters' -Value $PSBoundParameters -Scope Global -Force -Confirm:$false -WhatIf:$false

        Invoke-PokeAPIRequest -Method GET -ResourceUri $ResourceUri -UriFilter $PSBoundParameters -AllResults:$AllResults -NoCache:$NoCache

    }

    end {}

}
#EndRegion '.\Public\Encounter\Get-PokeEncounterMethod.ps1' 134
#Region '.\Public\Evolution\Get-PokeEvolutionChain.ps1' -1

function Get-PokeEvolutionChain {
<#
    .SYNOPSIS
        Gets evolution chains from PokeAPI

    .DESCRIPTION
        The Get-PokeEvolutionChain cmdlet gets evolution chains from PokeAPI

        Evolution chains are essentially family trees. They start with the lowest stage within a family and detail evolution conditions for each as well as Pokemon they can evolve into up through the hierarchy.

    .PARAMETER Id
        Defines id of the resource

    .PARAMETER Offset
        Defines the resource to start from when listing resources

        By default the list starts at the first resource

    .PARAMETER Limit
        Defines the amount of resources to return with each page

        By default only 20 resources are returned

    .PARAMETER AllResults
        Returns all resources from an endpoint by following each next page link

        If the Limit parameter is not defined then 100 resources are requested per page

    .PARAMETER Query
        Defines a case-insensitive search applied to the name of the resources

        This is only available on a self-hosted PokeAPI and is not supported by pokeapi.co

    .PARAMETER NoCache
        Bypasses the in-memory response cache and requests the resource from PokeAPI

        By default successful responses are cached for one hour

    .EXAMPLE
        Get-PokeEvolutionChain

        Gets the first 20 evolution chains

    .EXAMPLE
        Get-PokeEvolutionChain -Offset 20 -Limit 100

        Gets the next 100 evolution chains after skipping the first 20

    .EXAMPLE
        Get-PokeEvolutionChain -AllResults

        Gets all of the evolution chains using 100 resources per page

    .EXAMPLE
        Get-PokeEvolutionChain -Id 1

        Gets the evolution chain with the defined id

    .OUTPUTS
        System.Management.Automation.PSCustomObject

        Getting a resource by Id or Name returns the [ EvolutionChainDetail ] schema from the PokeAPI OpenAPI spec

        Listing resources returns the [ PaginatedEvolutionChainSummaryList ] schema from the PokeAPI OpenAPI spec

    .NOTES
        Endpoint : GET /evolution-chain
        Endpoint : GET /evolution-chain/{id}

    .LINK
        https://celerium.github.io/Celerium.PokeAPI/site/Evolution/Get-PokeEvolutionChain.html
#>

    [CmdletBinding(DefaultParameterSetName = 'ByAll')]
    Param (
        [Parameter(Mandatory = $true, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true, ParameterSetName = 'ById')]
        [ValidateRange(1, [Int]::MaxValue)]
        [Int]$Id,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateRange(0, [Int]::MaxValue)]
        [Int]$Offset,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateRange(1, [Int]::MaxValue)]
        [Int]$Limit,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [Alias('AllPages')]
        [Switch]$AllResults,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateNotNullOrEmpty()]
        [string]$Query,

        [Parameter(Mandatory = $false)]
        [Switch]$NoCache
    )

    begin {}

    process {

        switch ($PSCmdlet.ParameterSetName) {
            'ByAll'  { $ResourceUri = '/evolution-chain' }
            'ById'   { $ResourceUri = "/evolution-chain/$Id" }
        }

        Write-Verbose "[ Get-PokeEvolutionChain ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        Set-Variable -Name 'Get_PokeEvolutionChain_Parameters' -Value $PSBoundParameters -Scope Global -Force -Confirm:$false -WhatIf:$false

        Invoke-PokeAPIRequest -Method GET -ResourceUri $ResourceUri -UriFilter $PSBoundParameters -AllResults:$AllResults -NoCache:$NoCache

    }

    end {}

}
#EndRegion '.\Public\Evolution\Get-PokeEvolutionChain.ps1' 120
#Region '.\Public\Evolution\Get-PokeEvolutionTrigger.ps1' -1

function Get-PokeEvolutionTrigger {
<#
    .SYNOPSIS
        Gets evolution triggers from PokeAPI

    .DESCRIPTION
        The Get-PokeEvolutionTrigger cmdlet gets evolution triggers from PokeAPI

        Evolution triggers are the events and conditions that cause a Pokemon to evolve.

    .PARAMETER Id
        Defines id of the resource

    .PARAMETER Name
        Defines name of the resource

    .PARAMETER Offset
        Defines the resource to start from when listing resources

        By default the list starts at the first resource

    .PARAMETER Limit
        Defines the amount of resources to return with each page

        By default only 20 resources are returned

    .PARAMETER AllResults
        Returns all resources from an endpoint by following each next page link

        If the Limit parameter is not defined then 100 resources are requested per page

    .PARAMETER Query
        Defines a case-insensitive search applied to the name of the resources

        This is only available on a self-hosted PokeAPI and is not supported by pokeapi.co

    .PARAMETER NoCache
        Bypasses the in-memory response cache and requests the resource from PokeAPI

        By default successful responses are cached for one hour

    .EXAMPLE
        Get-PokeEvolutionTrigger

        Gets the first 20 evolution triggers

    .EXAMPLE
        Get-PokeEvolutionTrigger -Offset 20 -Limit 100

        Gets the next 100 evolution triggers after skipping the first 20

    .EXAMPLE
        Get-PokeEvolutionTrigger -AllResults

        Gets all of the evolution triggers using 100 resources per page

    .EXAMPLE
        Get-PokeEvolutionTrigger -Id 1

        Gets the evolution trigger with the defined id

    .EXAMPLE
        Get-PokeEvolutionTrigger -Name level-up

        Gets the evolution trigger with the defined name

    .OUTPUTS
        System.Management.Automation.PSCustomObject

        Getting a resource by Id or Name returns the [ EvolutionTriggerDetail ] schema from the PokeAPI OpenAPI spec

        Listing resources returns the [ PaginatedEvolutionTriggerSummaryList ] schema from the PokeAPI OpenAPI spec

    .NOTES
        Endpoint : GET /evolution-trigger
        Endpoint : GET /evolution-trigger/{id}
        Endpoint : GET /evolution-trigger/{name}

    .LINK
        https://celerium.github.io/Celerium.PokeAPI/site/Evolution/Get-PokeEvolutionTrigger.html
#>

    [CmdletBinding(DefaultParameterSetName = 'ByAll')]
    Param (
        [Parameter(Mandatory = $true, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true, ParameterSetName = 'ById')]
        [ValidateRange(1, [Int]::MaxValue)]
        [Int]$Id,

        [Parameter(Mandatory = $true, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true, ParameterSetName = 'ByName')]
        [ValidatePattern('^[A-Za-z0-9-]+$')]
        [string]$Name,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateRange(0, [Int]::MaxValue)]
        [Int]$Offset,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateRange(1, [Int]::MaxValue)]
        [Int]$Limit,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [Alias('AllPages')]
        [Switch]$AllResults,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateNotNullOrEmpty()]
        [string]$Query,

        [Parameter(Mandatory = $false)]
        [Switch]$NoCache
    )

    begin {}

    process {

        switch ($PSCmdlet.ParameterSetName) {
            'ByAll'  { $ResourceUri = '/evolution-trigger' }
            'ById'   { $ResourceUri = "/evolution-trigger/$Id" }
            'ByName' { $ResourceUri = "/evolution-trigger/$($Name.ToLowerInvariant())" }
        }

        Write-Verbose "[ Get-PokeEvolutionTrigger ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        Set-Variable -Name 'Get_PokeEvolutionTrigger_Parameters' -Value $PSBoundParameters -Scope Global -Force -Confirm:$false -WhatIf:$false

        Invoke-PokeAPIRequest -Method GET -ResourceUri $ResourceUri -UriFilter $PSBoundParameters -AllResults:$AllResults -NoCache:$NoCache

    }

    end {}

}
#EndRegion '.\Public\Evolution\Get-PokeEvolutionTrigger.ps1' 134
#Region '.\Public\Evolution\Get-PokeEvolutionVariable.ps1' -1

function Get-PokeEvolutionVariable {
<#
    .SYNOPSIS
        Gets evolution variables from PokeAPI

    .DESCRIPTION
        The Get-PokeEvolutionVariable cmdlet gets evolution variables from PokeAPI

        Evolution variables represent parameters used in boolean expressions for form-branching evolutions. They are either values stored on the Pokemon itself or input given by the player while evolving.

    .PARAMETER Id
        Defines id of the resource

    .PARAMETER Name
        Defines name of the resource

    .PARAMETER Offset
        Defines the resource to start from when listing resources

        By default the list starts at the first resource

    .PARAMETER Limit
        Defines the amount of resources to return with each page

        By default only 20 resources are returned

    .PARAMETER AllResults
        Returns all resources from an endpoint by following each next page link

        If the Limit parameter is not defined then 100 resources are requested per page

    .PARAMETER Query
        Defines a case-insensitive search applied to the name of the resources

        This is only available on a self-hosted PokeAPI and is not supported by pokeapi.co

    .PARAMETER NoCache
        Bypasses the in-memory response cache and requests the resource from PokeAPI

        By default successful responses are cached for one hour

    .EXAMPLE
        Get-PokeEvolutionVariable

        Gets the first 20 evolution variables

    .EXAMPLE
        Get-PokeEvolutionVariable -Offset 20 -Limit 100

        Gets the next 100 evolution variables after skipping the first 20

    .EXAMPLE
        Get-PokeEvolutionVariable -AllResults

        Gets all of the evolution variables using 100 resources per page

    .EXAMPLE
        Get-PokeEvolutionVariable -Id 1

        Gets the evolution variable with the defined id

    .EXAMPLE
        Get-PokeEvolutionVariable -Name encryption-constant

        Gets the evolution variable with the defined name

    .OUTPUTS
        System.Management.Automation.PSCustomObject

        Getting a resource by Id or Name returns the [ EvolutionVariableDetail ] schema from the PokeAPI OpenAPI spec

        Listing resources returns the [ PaginatedEvolutionVariableSummaryList ] schema from the PokeAPI OpenAPI spec

    .NOTES
        Endpoint : GET /evolution-variable
        Endpoint : GET /evolution-variable/{id}
        Endpoint : GET /evolution-variable/{name}

    .LINK
        https://celerium.github.io/Celerium.PokeAPI/site/Evolution/Get-PokeEvolutionVariable.html
#>

    [CmdletBinding(DefaultParameterSetName = 'ByAll')]
    Param (
        [Parameter(Mandatory = $true, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true, ParameterSetName = 'ById')]
        [ValidateRange(1, [Int]::MaxValue)]
        [Int]$Id,

        [Parameter(Mandatory = $true, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true, ParameterSetName = 'ByName')]
        [ValidatePattern('^[A-Za-z0-9-]+$')]
        [string]$Name,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateRange(0, [Int]::MaxValue)]
        [Int]$Offset,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateRange(1, [Int]::MaxValue)]
        [Int]$Limit,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [Alias('AllPages')]
        [Switch]$AllResults,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateNotNullOrEmpty()]
        [string]$Query,

        [Parameter(Mandatory = $false)]
        [Switch]$NoCache
    )

    begin {}

    process {

        switch ($PSCmdlet.ParameterSetName) {
            'ByAll'  { $ResourceUri = '/evolution-variable' }
            'ById'   { $ResourceUri = "/evolution-variable/$Id" }
            'ByName' { $ResourceUri = "/evolution-variable/$($Name.ToLowerInvariant())" }
        }

        Write-Verbose "[ Get-PokeEvolutionVariable ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        Set-Variable -Name 'Get_PokeEvolutionVariable_Parameters' -Value $PSBoundParameters -Scope Global -Force -Confirm:$false -WhatIf:$false

        Invoke-PokeAPIRequest -Method GET -ResourceUri $ResourceUri -UriFilter $PSBoundParameters -AllResults:$AllResults -NoCache:$NoCache

    }

    end {}

}
#EndRegion '.\Public\Evolution\Get-PokeEvolutionVariable.ps1' 134
#Region '.\Public\Game\Get-PokeGameGeneration.ps1' -1

function Get-PokeGameGeneration {
<#
    .SYNOPSIS
        Gets game generations from PokeAPI

    .DESCRIPTION
        The Get-PokeGameGeneration cmdlet gets game generations from PokeAPI

        A generation is a grouping of the Pokemon games that separates them based on the Pokemon they include. In each generation, a new set of Pokemon, Moves, Abilities and Types that did not exist in the previous generation are released.

    .PARAMETER Id
        Defines id of the resource

    .PARAMETER Name
        Defines name of the resource

    .PARAMETER Offset
        Defines the resource to start from when listing resources

        By default the list starts at the first resource

    .PARAMETER Limit
        Defines the amount of resources to return with each page

        By default only 20 resources are returned

    .PARAMETER AllResults
        Returns all resources from an endpoint by following each next page link

        If the Limit parameter is not defined then 100 resources are requested per page

    .PARAMETER Query
        Defines a case-insensitive search applied to the name of the resources

        This is only available on a self-hosted PokeAPI and is not supported by pokeapi.co

    .PARAMETER NoCache
        Bypasses the in-memory response cache and requests the resource from PokeAPI

        By default successful responses are cached for one hour

    .EXAMPLE
        Get-PokeGameGeneration

        Gets the first 20 game generations

    .EXAMPLE
        Get-PokeGameGeneration -Offset 20 -Limit 100

        Gets the next 100 game generations after skipping the first 20

    .EXAMPLE
        Get-PokeGameGeneration -AllResults

        Gets all of the game generations using 100 resources per page

    .EXAMPLE
        Get-PokeGameGeneration -Id 1

        Gets the game generation with the defined id

    .EXAMPLE
        Get-PokeGameGeneration -Name generation-i

        Gets the game generation with the defined name

    .OUTPUTS
        System.Management.Automation.PSCustomObject

        Getting a resource by Id or Name returns the [ GenerationDetail ] schema from the PokeAPI OpenAPI spec

        Listing resources returns the [ PaginatedGenerationSummaryList ] schema from the PokeAPI OpenAPI spec

    .NOTES
        Endpoint : GET /generation
        Endpoint : GET /generation/{id}
        Endpoint : GET /generation/{name}

    .LINK
        https://celerium.github.io/Celerium.PokeAPI/site/Game/Get-PokeGameGeneration.html
#>

    [CmdletBinding(DefaultParameterSetName = 'ByAll')]
    Param (
        [Parameter(Mandatory = $true, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true, ParameterSetName = 'ById')]
        [ValidateRange(1, [Int]::MaxValue)]
        [Int]$Id,

        [Parameter(Mandatory = $true, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true, ParameterSetName = 'ByName')]
        [ValidatePattern('^[A-Za-z0-9-]+$')]
        [string]$Name,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateRange(0, [Int]::MaxValue)]
        [Int]$Offset,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateRange(1, [Int]::MaxValue)]
        [Int]$Limit,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [Alias('AllPages')]
        [Switch]$AllResults,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateNotNullOrEmpty()]
        [string]$Query,

        [Parameter(Mandatory = $false)]
        [Switch]$NoCache
    )

    begin {}

    process {

        switch ($PSCmdlet.ParameterSetName) {
            'ByAll'  { $ResourceUri = '/generation' }
            'ById'   { $ResourceUri = "/generation/$Id" }
            'ByName' { $ResourceUri = "/generation/$($Name.ToLowerInvariant())" }
        }

        Write-Verbose "[ Get-PokeGameGeneration ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        Set-Variable -Name 'Get_PokeGameGeneration_Parameters' -Value $PSBoundParameters -Scope Global -Force -Confirm:$false -WhatIf:$false

        Invoke-PokeAPIRequest -Method GET -ResourceUri $ResourceUri -UriFilter $PSBoundParameters -AllResults:$AllResults -NoCache:$NoCache

    }

    end {}

}
#EndRegion '.\Public\Game\Get-PokeGameGeneration.ps1' 134
#Region '.\Public\Game\Get-PokeGamePokedex.ps1' -1

function Get-PokeGamePokedex {
<#
    .SYNOPSIS
        Gets game pokedexes from PokeAPI

    .DESCRIPTION
        The Get-PokeGamePokedex cmdlet gets game pokedexes from PokeAPI

        A Pokedex is a handheld electronic encyclopedia device; one which is capable of recording and retaining information of the various Pokemon in a given region with the exception of the national dex and some smaller dexes related to portions of a region.

    .PARAMETER Id
        Defines id of the resource

    .PARAMETER Name
        Defines name of the resource

    .PARAMETER Offset
        Defines the resource to start from when listing resources

        By default the list starts at the first resource

    .PARAMETER Limit
        Defines the amount of resources to return with each page

        By default only 20 resources are returned

    .PARAMETER AllResults
        Returns all resources from an endpoint by following each next page link

        If the Limit parameter is not defined then 100 resources are requested per page

    .PARAMETER Query
        Defines a case-insensitive search applied to the name of the resources

        This is only available on a self-hosted PokeAPI and is not supported by pokeapi.co

    .PARAMETER NoCache
        Bypasses the in-memory response cache and requests the resource from PokeAPI

        By default successful responses are cached for one hour

    .EXAMPLE
        Get-PokeGamePokedex

        Gets the first 20 game pokedexes

    .EXAMPLE
        Get-PokeGamePokedex -Offset 20 -Limit 100

        Gets the next 100 game pokedexes after skipping the first 20

    .EXAMPLE
        Get-PokeGamePokedex -AllResults

        Gets all of the game pokedexes using 100 resources per page

    .EXAMPLE
        Get-PokeGamePokedex -Id 1

        Gets the game pokedex with the defined id

    .EXAMPLE
        Get-PokeGamePokedex -Name national

        Gets the game pokedex with the defined name

    .OUTPUTS
        System.Management.Automation.PSCustomObject

        Getting a resource by Id or Name returns the [ PokedexDetail ] schema from the PokeAPI OpenAPI spec

        Listing resources returns the [ PaginatedPokedexSummaryList ] schema from the PokeAPI OpenAPI spec

    .NOTES
        Endpoint : GET /pokedex
        Endpoint : GET /pokedex/{id}
        Endpoint : GET /pokedex/{name}

    .LINK
        https://celerium.github.io/Celerium.PokeAPI/site/Game/Get-PokeGamePokedex.html
#>

    [CmdletBinding(DefaultParameterSetName = 'ByAll')]
    Param (
        [Parameter(Mandatory = $true, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true, ParameterSetName = 'ById')]
        [ValidateRange(1, [Int]::MaxValue)]
        [Int]$Id,

        [Parameter(Mandatory = $true, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true, ParameterSetName = 'ByName')]
        [ValidatePattern('^[A-Za-z0-9-]+$')]
        [string]$Name,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateRange(0, [Int]::MaxValue)]
        [Int]$Offset,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateRange(1, [Int]::MaxValue)]
        [Int]$Limit,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [Alias('AllPages')]
        [Switch]$AllResults,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateNotNullOrEmpty()]
        [string]$Query,

        [Parameter(Mandatory = $false)]
        [Switch]$NoCache
    )

    begin {}

    process {

        switch ($PSCmdlet.ParameterSetName) {
            'ByAll'  { $ResourceUri = '/pokedex' }
            'ById'   { $ResourceUri = "/pokedex/$Id" }
            'ByName' { $ResourceUri = "/pokedex/$($Name.ToLowerInvariant())" }
        }

        Write-Verbose "[ Get-PokeGamePokedex ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        Set-Variable -Name 'Get_PokeGamePokedex_Parameters' -Value $PSBoundParameters -Scope Global -Force -Confirm:$false -WhatIf:$false

        Invoke-PokeAPIRequest -Method GET -ResourceUri $ResourceUri -UriFilter $PSBoundParameters -AllResults:$AllResults -NoCache:$NoCache

    }

    end {}

}
#EndRegion '.\Public\Game\Get-PokeGamePokedex.ps1' 134
#Region '.\Public\Game\Get-PokeGameVersion.ps1' -1

function Get-PokeGameVersion {
<#
    .SYNOPSIS
        Gets game versions from PokeAPI

    .DESCRIPTION
        The Get-PokeGameVersion cmdlet gets game versions from PokeAPI

        Versions of the games, e.g., Red, Blue or Yellow.

    .PARAMETER Id
        Defines id of the resource

    .PARAMETER Name
        Defines name of the resource

    .PARAMETER Offset
        Defines the resource to start from when listing resources

        By default the list starts at the first resource

    .PARAMETER Limit
        Defines the amount of resources to return with each page

        By default only 20 resources are returned

    .PARAMETER AllResults
        Returns all resources from an endpoint by following each next page link

        If the Limit parameter is not defined then 100 resources are requested per page

    .PARAMETER Query
        Defines a case-insensitive search applied to the name of the resources

        This is only available on a self-hosted PokeAPI and is not supported by pokeapi.co

    .PARAMETER NoCache
        Bypasses the in-memory response cache and requests the resource from PokeAPI

        By default successful responses are cached for one hour

    .EXAMPLE
        Get-PokeGameVersion

        Gets the first 20 game versions

    .EXAMPLE
        Get-PokeGameVersion -Offset 20 -Limit 100

        Gets the next 100 game versions after skipping the first 20

    .EXAMPLE
        Get-PokeGameVersion -AllResults

        Gets all of the game versions using 100 resources per page

    .EXAMPLE
        Get-PokeGameVersion -Id 1

        Gets the game version with the defined id

    .EXAMPLE
        Get-PokeGameVersion -Name red

        Gets the game version with the defined name

    .OUTPUTS
        System.Management.Automation.PSCustomObject

        Getting a resource by Id or Name returns the [ VersionDetail ] schema from the PokeAPI OpenAPI spec

        Listing resources returns the [ PaginatedVersionSummaryList ] schema from the PokeAPI OpenAPI spec

    .NOTES
        Endpoint : GET /version
        Endpoint : GET /version/{id}
        Endpoint : GET /version/{name}

    .LINK
        https://celerium.github.io/Celerium.PokeAPI/site/Game/Get-PokeGameVersion.html
#>

    [CmdletBinding(DefaultParameterSetName = 'ByAll')]
    Param (
        [Parameter(Mandatory = $true, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true, ParameterSetName = 'ById')]
        [ValidateRange(1, [Int]::MaxValue)]
        [Int]$Id,

        [Parameter(Mandatory = $true, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true, ParameterSetName = 'ByName')]
        [ValidatePattern('^[A-Za-z0-9-]+$')]
        [string]$Name,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateRange(0, [Int]::MaxValue)]
        [Int]$Offset,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateRange(1, [Int]::MaxValue)]
        [Int]$Limit,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [Alias('AllPages')]
        [Switch]$AllResults,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateNotNullOrEmpty()]
        [string]$Query,

        [Parameter(Mandatory = $false)]
        [Switch]$NoCache
    )

    begin {}

    process {

        switch ($PSCmdlet.ParameterSetName) {
            'ByAll'  { $ResourceUri = '/version' }
            'ById'   { $ResourceUri = "/version/$Id" }
            'ByName' { $ResourceUri = "/version/$($Name.ToLowerInvariant())" }
        }

        Write-Verbose "[ Get-PokeGameVersion ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        Set-Variable -Name 'Get_PokeGameVersion_Parameters' -Value $PSBoundParameters -Scope Global -Force -Confirm:$false -WhatIf:$false

        Invoke-PokeAPIRequest -Method GET -ResourceUri $ResourceUri -UriFilter $PSBoundParameters -AllResults:$AllResults -NoCache:$NoCache

    }

    end {}

}
#EndRegion '.\Public\Game\Get-PokeGameVersion.ps1' 134
#Region '.\Public\Game\Get-PokeGameVersionGroup.ps1' -1

function Get-PokeGameVersionGroup {
<#
    .SYNOPSIS
        Gets game version groups from PokeAPI

    .DESCRIPTION
        The Get-PokeGameVersionGroup cmdlet gets game version groups from PokeAPI

        Version groups categorize highly similar versions of the games.

    .PARAMETER Id
        Defines id of the resource

    .PARAMETER Name
        Defines name of the resource

    .PARAMETER Offset
        Defines the resource to start from when listing resources

        By default the list starts at the first resource

    .PARAMETER Limit
        Defines the amount of resources to return with each page

        By default only 20 resources are returned

    .PARAMETER AllResults
        Returns all resources from an endpoint by following each next page link

        If the Limit parameter is not defined then 100 resources are requested per page

    .PARAMETER Query
        Defines a case-insensitive search applied to the name of the resources

        This is only available on a self-hosted PokeAPI and is not supported by pokeapi.co

    .PARAMETER NoCache
        Bypasses the in-memory response cache and requests the resource from PokeAPI

        By default successful responses are cached for one hour

    .EXAMPLE
        Get-PokeGameVersionGroup

        Gets the first 20 game version groups

    .EXAMPLE
        Get-PokeGameVersionGroup -Offset 20 -Limit 100

        Gets the next 100 game version groups after skipping the first 20

    .EXAMPLE
        Get-PokeGameVersionGroup -AllResults

        Gets all of the game version groups using 100 resources per page

    .EXAMPLE
        Get-PokeGameVersionGroup -Id 1

        Gets the game version group with the defined id

    .EXAMPLE
        Get-PokeGameVersionGroup -Name red-blue

        Gets the game version group with the defined name

    .OUTPUTS
        System.Management.Automation.PSCustomObject

        Getting a resource by Id or Name returns the [ VersionGroupDetail ] schema from the PokeAPI OpenAPI spec

        Listing resources returns the [ PaginatedVersionGroupSummaryList ] schema from the PokeAPI OpenAPI spec

    .NOTES
        Endpoint : GET /version-group
        Endpoint : GET /version-group/{id}
        Endpoint : GET /version-group/{name}

    .LINK
        https://celerium.github.io/Celerium.PokeAPI/site/Game/Get-PokeGameVersionGroup.html
#>

    [CmdletBinding(DefaultParameterSetName = 'ByAll')]
    Param (
        [Parameter(Mandatory = $true, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true, ParameterSetName = 'ById')]
        [ValidateRange(1, [Int]::MaxValue)]
        [Int]$Id,

        [Parameter(Mandatory = $true, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true, ParameterSetName = 'ByName')]
        [ValidatePattern('^[A-Za-z0-9-]+$')]
        [string]$Name,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateRange(0, [Int]::MaxValue)]
        [Int]$Offset,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateRange(1, [Int]::MaxValue)]
        [Int]$Limit,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [Alias('AllPages')]
        [Switch]$AllResults,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateNotNullOrEmpty()]
        [string]$Query,

        [Parameter(Mandatory = $false)]
        [Switch]$NoCache
    )

    begin {}

    process {

        switch ($PSCmdlet.ParameterSetName) {
            'ByAll'  { $ResourceUri = '/version-group' }
            'ById'   { $ResourceUri = "/version-group/$Id" }
            'ByName' { $ResourceUri = "/version-group/$($Name.ToLowerInvariant())" }
        }

        Write-Verbose "[ Get-PokeGameVersionGroup ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        Set-Variable -Name 'Get_PokeGameVersionGroup_Parameters' -Value $PSBoundParameters -Scope Global -Force -Confirm:$false -WhatIf:$false

        Invoke-PokeAPIRequest -Method GET -ResourceUri $ResourceUri -UriFilter $PSBoundParameters -AllResults:$AllResults -NoCache:$NoCache

    }

    end {}

}
#EndRegion '.\Public\Game\Get-PokeGameVersionGroup.ps1' 134
#Region '.\Public\Item\Get-PokeItem.ps1' -1

function Get-PokeItem {
<#
    .SYNOPSIS
        Gets items from PokeAPI

    .DESCRIPTION
        The Get-PokeItem cmdlet gets items from PokeAPI

        An item is an object in the games which the player can pick up, keep in their bag, and use in some manner. They have various uses, including healing, powering up, helping catch Pokemon, or to access a new area.

    .PARAMETER Id
        Defines id of the resource

    .PARAMETER Name
        Defines name of the resource

    .PARAMETER Offset
        Defines the resource to start from when listing resources

        By default the list starts at the first resource

    .PARAMETER Limit
        Defines the amount of resources to return with each page

        By default only 20 resources are returned

    .PARAMETER AllResults
        Returns all resources from an endpoint by following each next page link

        If the Limit parameter is not defined then 100 resources are requested per page

    .PARAMETER Query
        Defines a case-insensitive search applied to the name of the resources

        This is only available on a self-hosted PokeAPI and is not supported by pokeapi.co

    .PARAMETER NoCache
        Bypasses the in-memory response cache and requests the resource from PokeAPI

        By default successful responses are cached for one hour

    .EXAMPLE
        Get-PokeItem

        Gets the first 20 items

    .EXAMPLE
        Get-PokeItem -Offset 20 -Limit 100

        Gets the next 100 items after skipping the first 20

    .EXAMPLE
        Get-PokeItem -AllResults

        Gets all of the items using 100 resources per page

    .EXAMPLE
        Get-PokeItem -Id 1

        Gets the item with the defined id

    .EXAMPLE
        Get-PokeItem -Name master-ball

        Gets the item with the defined name

    .OUTPUTS
        System.Management.Automation.PSCustomObject

        Getting a resource by Id or Name returns the [ ItemDetail ] schema from the PokeAPI OpenAPI spec

        Listing resources returns the [ PaginatedItemSummaryList ] schema from the PokeAPI OpenAPI spec

    .NOTES
        Endpoint : GET /item
        Endpoint : GET /item/{id}
        Endpoint : GET /item/{name}

    .LINK
        https://celerium.github.io/Celerium.PokeAPI/site/Item/Get-PokeItem.html
#>

    [CmdletBinding(DefaultParameterSetName = 'ByAll')]
    Param (
        [Parameter(Mandatory = $true, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true, ParameterSetName = 'ById')]
        [ValidateRange(1, [Int]::MaxValue)]
        [Int]$Id,

        [Parameter(Mandatory = $true, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true, ParameterSetName = 'ByName')]
        [ValidatePattern('^[A-Za-z0-9-]+$')]
        [string]$Name,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateRange(0, [Int]::MaxValue)]
        [Int]$Offset,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateRange(1, [Int]::MaxValue)]
        [Int]$Limit,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [Alias('AllPages')]
        [Switch]$AllResults,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateNotNullOrEmpty()]
        [string]$Query,

        [Parameter(Mandatory = $false)]
        [Switch]$NoCache
    )

    begin {}

    process {

        switch ($PSCmdlet.ParameterSetName) {
            'ByAll'  { $ResourceUri = '/item' }
            'ById'   { $ResourceUri = "/item/$Id" }
            'ByName' { $ResourceUri = "/item/$($Name.ToLowerInvariant())" }
        }

        Write-Verbose "[ Get-PokeItem ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        Set-Variable -Name 'Get_PokeItem_Parameters' -Value $PSBoundParameters -Scope Global -Force -Confirm:$false -WhatIf:$false

        Invoke-PokeAPIRequest -Method GET -ResourceUri $ResourceUri -UriFilter $PSBoundParameters -AllResults:$AllResults -NoCache:$NoCache

    }

    end {}

}
#EndRegion '.\Public\Item\Get-PokeItem.ps1' 134
#Region '.\Public\Item\Get-PokeItemAttribute.ps1' -1

function Get-PokeItemAttribute {
<#
    .SYNOPSIS
        Gets item attributes from PokeAPI

    .DESCRIPTION
        The Get-PokeItemAttribute cmdlet gets item attributes from PokeAPI

        Item attributes define particular aspects of items, e.g. "usable in battle" or "consumed on use".

    .PARAMETER Id
        Defines id of the resource

    .PARAMETER Name
        Defines name of the resource

    .PARAMETER Offset
        Defines the resource to start from when listing resources

        By default the list starts at the first resource

    .PARAMETER Limit
        Defines the amount of resources to return with each page

        By default only 20 resources are returned

    .PARAMETER AllResults
        Returns all resources from an endpoint by following each next page link

        If the Limit parameter is not defined then 100 resources are requested per page

    .PARAMETER Query
        Defines a case-insensitive search applied to the name of the resources

        This is only available on a self-hosted PokeAPI and is not supported by pokeapi.co

    .PARAMETER NoCache
        Bypasses the in-memory response cache and requests the resource from PokeAPI

        By default successful responses are cached for one hour

    .EXAMPLE
        Get-PokeItemAttribute

        Gets the first 20 item attributes

    .EXAMPLE
        Get-PokeItemAttribute -Offset 20 -Limit 100

        Gets the next 100 item attributes after skipping the first 20

    .EXAMPLE
        Get-PokeItemAttribute -AllResults

        Gets all of the item attributes using 100 resources per page

    .EXAMPLE
        Get-PokeItemAttribute -Id 1

        Gets the item attribute with the defined id

    .EXAMPLE
        Get-PokeItemAttribute -Name countable

        Gets the item attribute with the defined name

    .OUTPUTS
        System.Management.Automation.PSCustomObject

        Getting a resource by Id or Name returns the [ ItemAttributeDetail ] schema from the PokeAPI OpenAPI spec

        Listing resources returns the [ PaginatedItemAttributeSummaryList ] schema from the PokeAPI OpenAPI spec

    .NOTES
        Endpoint : GET /item-attribute
        Endpoint : GET /item-attribute/{id}
        Endpoint : GET /item-attribute/{name}

    .LINK
        https://celerium.github.io/Celerium.PokeAPI/site/Item/Get-PokeItemAttribute.html
#>

    [CmdletBinding(DefaultParameterSetName = 'ByAll')]
    Param (
        [Parameter(Mandatory = $true, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true, ParameterSetName = 'ById')]
        [ValidateRange(1, [Int]::MaxValue)]
        [Int]$Id,

        [Parameter(Mandatory = $true, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true, ParameterSetName = 'ByName')]
        [ValidatePattern('^[A-Za-z0-9-]+$')]
        [string]$Name,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateRange(0, [Int]::MaxValue)]
        [Int]$Offset,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateRange(1, [Int]::MaxValue)]
        [Int]$Limit,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [Alias('AllPages')]
        [Switch]$AllResults,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateNotNullOrEmpty()]
        [string]$Query,

        [Parameter(Mandatory = $false)]
        [Switch]$NoCache
    )

    begin {}

    process {

        switch ($PSCmdlet.ParameterSetName) {
            'ByAll'  { $ResourceUri = '/item-attribute' }
            'ById'   { $ResourceUri = "/item-attribute/$Id" }
            'ByName' { $ResourceUri = "/item-attribute/$($Name.ToLowerInvariant())" }
        }

        Write-Verbose "[ Get-PokeItemAttribute ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        Set-Variable -Name 'Get_PokeItemAttribute_Parameters' -Value $PSBoundParameters -Scope Global -Force -Confirm:$false -WhatIf:$false

        Invoke-PokeAPIRequest -Method GET -ResourceUri $ResourceUri -UriFilter $PSBoundParameters -AllResults:$AllResults -NoCache:$NoCache

    }

    end {}

}
#EndRegion '.\Public\Item\Get-PokeItemAttribute.ps1' 134
#Region '.\Public\Item\Get-PokeItemCategory.ps1' -1

function Get-PokeItemCategory {
<#
    .SYNOPSIS
        Gets item categories from PokeAPI

    .DESCRIPTION
        The Get-PokeItemCategory cmdlet gets item categories from PokeAPI

        Item categories determine where items will be placed in the players bag.

    .PARAMETER Id
        Defines id of the resource

    .PARAMETER Name
        Defines name of the resource

    .PARAMETER Offset
        Defines the resource to start from when listing resources

        By default the list starts at the first resource

    .PARAMETER Limit
        Defines the amount of resources to return with each page

        By default only 20 resources are returned

    .PARAMETER AllResults
        Returns all resources from an endpoint by following each next page link

        If the Limit parameter is not defined then 100 resources are requested per page

    .PARAMETER Query
        Defines a case-insensitive search applied to the name of the resources

        This is only available on a self-hosted PokeAPI and is not supported by pokeapi.co

    .PARAMETER NoCache
        Bypasses the in-memory response cache and requests the resource from PokeAPI

        By default successful responses are cached for one hour

    .EXAMPLE
        Get-PokeItemCategory

        Gets the first 20 item categories

    .EXAMPLE
        Get-PokeItemCategory -Offset 20 -Limit 100

        Gets the next 100 item categories after skipping the first 20

    .EXAMPLE
        Get-PokeItemCategory -AllResults

        Gets all of the item categories using 100 resources per page

    .EXAMPLE
        Get-PokeItemCategory -Id 1

        Gets the item category with the defined id

    .EXAMPLE
        Get-PokeItemCategory -Name stat-boosts

        Gets the item category with the defined name

    .OUTPUTS
        System.Management.Automation.PSCustomObject

        Getting a resource by Id or Name returns the [ ItemCategoryDetail ] schema from the PokeAPI OpenAPI spec

        Listing resources returns the [ PaginatedItemCategorySummaryList ] schema from the PokeAPI OpenAPI spec

    .NOTES
        Endpoint : GET /item-category
        Endpoint : GET /item-category/{id}
        Endpoint : GET /item-category/{name}

    .LINK
        https://celerium.github.io/Celerium.PokeAPI/site/Item/Get-PokeItemCategory.html
#>

    [CmdletBinding(DefaultParameterSetName = 'ByAll')]
    Param (
        [Parameter(Mandatory = $true, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true, ParameterSetName = 'ById')]
        [ValidateRange(1, [Int]::MaxValue)]
        [Int]$Id,

        [Parameter(Mandatory = $true, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true, ParameterSetName = 'ByName')]
        [ValidatePattern('^[A-Za-z0-9-]+$')]
        [string]$Name,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateRange(0, [Int]::MaxValue)]
        [Int]$Offset,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateRange(1, [Int]::MaxValue)]
        [Int]$Limit,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [Alias('AllPages')]
        [Switch]$AllResults,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateNotNullOrEmpty()]
        [string]$Query,

        [Parameter(Mandatory = $false)]
        [Switch]$NoCache
    )

    begin {}

    process {

        switch ($PSCmdlet.ParameterSetName) {
            'ByAll'  { $ResourceUri = '/item-category' }
            'ById'   { $ResourceUri = "/item-category/$Id" }
            'ByName' { $ResourceUri = "/item-category/$($Name.ToLowerInvariant())" }
        }

        Write-Verbose "[ Get-PokeItemCategory ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        Set-Variable -Name 'Get_PokeItemCategory_Parameters' -Value $PSBoundParameters -Scope Global -Force -Confirm:$false -WhatIf:$false

        Invoke-PokeAPIRequest -Method GET -ResourceUri $ResourceUri -UriFilter $PSBoundParameters -AllResults:$AllResults -NoCache:$NoCache

    }

    end {}

}
#EndRegion '.\Public\Item\Get-PokeItemCategory.ps1' 134
#Region '.\Public\Item\Get-PokeItemFlingEffect.ps1' -1

function Get-PokeItemFlingEffect {
<#
    .SYNOPSIS
        Gets item fling effects from PokeAPI

    .DESCRIPTION
        The Get-PokeItemFlingEffect cmdlet gets item fling effects from PokeAPI

        The various effects of the move "Fling" when used with different items.

    .PARAMETER Id
        Defines id of the resource

    .PARAMETER Name
        Defines name of the resource

    .PARAMETER Offset
        Defines the resource to start from when listing resources

        By default the list starts at the first resource

    .PARAMETER Limit
        Defines the amount of resources to return with each page

        By default only 20 resources are returned

    .PARAMETER AllResults
        Returns all resources from an endpoint by following each next page link

        If the Limit parameter is not defined then 100 resources are requested per page

    .PARAMETER Query
        Defines a case-insensitive search applied to the name of the resources

        This is only available on a self-hosted PokeAPI and is not supported by pokeapi.co

    .PARAMETER NoCache
        Bypasses the in-memory response cache and requests the resource from PokeAPI

        By default successful responses are cached for one hour

    .EXAMPLE
        Get-PokeItemFlingEffect

        Gets the first 20 item fling effects

    .EXAMPLE
        Get-PokeItemFlingEffect -Offset 20 -Limit 100

        Gets the next 100 item fling effects after skipping the first 20

    .EXAMPLE
        Get-PokeItemFlingEffect -AllResults

        Gets all of the item fling effects using 100 resources per page

    .EXAMPLE
        Get-PokeItemFlingEffect -Id 1

        Gets the item fling effect with the defined id

    .EXAMPLE
        Get-PokeItemFlingEffect -Name badly-poison

        Gets the item fling effect with the defined name

    .OUTPUTS
        System.Management.Automation.PSCustomObject

        Getting a resource by Id or Name returns the [ ItemFlingEffectDetail ] schema from the PokeAPI OpenAPI spec

        Listing resources returns the [ PaginatedItemFlingEffectSummaryList ] schema from the PokeAPI OpenAPI spec

    .NOTES
        Endpoint : GET /item-fling-effect
        Endpoint : GET /item-fling-effect/{id}
        Endpoint : GET /item-fling-effect/{name}

    .LINK
        https://celerium.github.io/Celerium.PokeAPI/site/Item/Get-PokeItemFlingEffect.html
#>

    [CmdletBinding(DefaultParameterSetName = 'ByAll')]
    Param (
        [Parameter(Mandatory = $true, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true, ParameterSetName = 'ById')]
        [ValidateRange(1, [Int]::MaxValue)]
        [Int]$Id,

        [Parameter(Mandatory = $true, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true, ParameterSetName = 'ByName')]
        [ValidatePattern('^[A-Za-z0-9-]+$')]
        [string]$Name,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateRange(0, [Int]::MaxValue)]
        [Int]$Offset,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateRange(1, [Int]::MaxValue)]
        [Int]$Limit,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [Alias('AllPages')]
        [Switch]$AllResults,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateNotNullOrEmpty()]
        [string]$Query,

        [Parameter(Mandatory = $false)]
        [Switch]$NoCache
    )

    begin {}

    process {

        switch ($PSCmdlet.ParameterSetName) {
            'ByAll'  { $ResourceUri = '/item-fling-effect' }
            'ById'   { $ResourceUri = "/item-fling-effect/$Id" }
            'ByName' { $ResourceUri = "/item-fling-effect/$($Name.ToLowerInvariant())" }
        }

        Write-Verbose "[ Get-PokeItemFlingEffect ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        Set-Variable -Name 'Get_PokeItemFlingEffect_Parameters' -Value $PSBoundParameters -Scope Global -Force -Confirm:$false -WhatIf:$false

        Invoke-PokeAPIRequest -Method GET -ResourceUri $ResourceUri -UriFilter $PSBoundParameters -AllResults:$AllResults -NoCache:$NoCache

    }

    end {}

}
#EndRegion '.\Public\Item\Get-PokeItemFlingEffect.ps1' 134
#Region '.\Public\Item\Get-PokeItemPocket.ps1' -1

function Get-PokeItemPocket {
<#
    .SYNOPSIS
        Gets item pockets from PokeAPI

    .DESCRIPTION
        The Get-PokeItemPocket cmdlet gets item pockets from PokeAPI

        Pockets within the players bag used for storing items by category.

    .PARAMETER Id
        Defines id of the resource

    .PARAMETER Name
        Defines name of the resource

    .PARAMETER Offset
        Defines the resource to start from when listing resources

        By default the list starts at the first resource

    .PARAMETER Limit
        Defines the amount of resources to return with each page

        By default only 20 resources are returned

    .PARAMETER AllResults
        Returns all resources from an endpoint by following each next page link

        If the Limit parameter is not defined then 100 resources are requested per page

    .PARAMETER Query
        Defines a case-insensitive search applied to the name of the resources

        This is only available on a self-hosted PokeAPI and is not supported by pokeapi.co

    .PARAMETER NoCache
        Bypasses the in-memory response cache and requests the resource from PokeAPI

        By default successful responses are cached for one hour

    .EXAMPLE
        Get-PokeItemPocket

        Gets the first 20 item pockets

    .EXAMPLE
        Get-PokeItemPocket -Offset 20 -Limit 100

        Gets the next 100 item pockets after skipping the first 20

    .EXAMPLE
        Get-PokeItemPocket -AllResults

        Gets all of the item pockets using 100 resources per page

    .EXAMPLE
        Get-PokeItemPocket -Id 1

        Gets the item pocket with the defined id

    .EXAMPLE
        Get-PokeItemPocket -Name misc

        Gets the item pocket with the defined name

    .OUTPUTS
        System.Management.Automation.PSCustomObject

        Getting a resource by Id or Name returns the [ ItemPocketDetail ] schema from the PokeAPI OpenAPI spec

        Listing resources returns the [ PaginatedItemPocketSummaryList ] schema from the PokeAPI OpenAPI spec

    .NOTES
        Endpoint : GET /item-pocket
        Endpoint : GET /item-pocket/{id}
        Endpoint : GET /item-pocket/{name}

    .LINK
        https://celerium.github.io/Celerium.PokeAPI/site/Item/Get-PokeItemPocket.html
#>

    [CmdletBinding(DefaultParameterSetName = 'ByAll')]
    Param (
        [Parameter(Mandatory = $true, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true, ParameterSetName = 'ById')]
        [ValidateRange(1, [Int]::MaxValue)]
        [Int]$Id,

        [Parameter(Mandatory = $true, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true, ParameterSetName = 'ByName')]
        [ValidatePattern('^[A-Za-z0-9-]+$')]
        [string]$Name,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateRange(0, [Int]::MaxValue)]
        [Int]$Offset,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateRange(1, [Int]::MaxValue)]
        [Int]$Limit,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [Alias('AllPages')]
        [Switch]$AllResults,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateNotNullOrEmpty()]
        [string]$Query,

        [Parameter(Mandatory = $false)]
        [Switch]$NoCache
    )

    begin {}

    process {

        switch ($PSCmdlet.ParameterSetName) {
            'ByAll'  { $ResourceUri = '/item-pocket' }
            'ById'   { $ResourceUri = "/item-pocket/$Id" }
            'ByName' { $ResourceUri = "/item-pocket/$($Name.ToLowerInvariant())" }
        }

        Write-Verbose "[ Get-PokeItemPocket ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        Set-Variable -Name 'Get_PokeItemPocket_Parameters' -Value $PSBoundParameters -Scope Global -Force -Confirm:$false -WhatIf:$false

        Invoke-PokeAPIRequest -Method GET -ResourceUri $ResourceUri -UriFilter $PSBoundParameters -AllResults:$AllResults -NoCache:$NoCache

    }

    end {}

}
#EndRegion '.\Public\Item\Get-PokeItemPocket.ps1' 134
#Region '.\Public\Location\Get-PokeLocation.ps1' -1

function Get-PokeLocation {
<#
    .SYNOPSIS
        Gets locations from PokeAPI

    .DESCRIPTION
        The Get-PokeLocation cmdlet gets locations from PokeAPI

        Locations that can be visited within the games. Locations make up sizable portions of regions, like cities or routes.

    .PARAMETER Id
        Defines id of the resource

    .PARAMETER Name
        Defines name of the resource

    .PARAMETER Offset
        Defines the resource to start from when listing resources

        By default the list starts at the first resource

    .PARAMETER Limit
        Defines the amount of resources to return with each page

        By default only 20 resources are returned

    .PARAMETER AllResults
        Returns all resources from an endpoint by following each next page link

        If the Limit parameter is not defined then 100 resources are requested per page

    .PARAMETER Query
        Defines a case-insensitive search applied to the name of the resources

        This is only available on a self-hosted PokeAPI and is not supported by pokeapi.co

    .PARAMETER NoCache
        Bypasses the in-memory response cache and requests the resource from PokeAPI

        By default successful responses are cached for one hour

    .EXAMPLE
        Get-PokeLocation

        Gets the first 20 locations

    .EXAMPLE
        Get-PokeLocation -Offset 20 -Limit 100

        Gets the next 100 locations after skipping the first 20

    .EXAMPLE
        Get-PokeLocation -AllResults

        Gets all of the locations using 100 resources per page

    .EXAMPLE
        Get-PokeLocation -Id 1

        Gets the location with the defined id

    .EXAMPLE
        Get-PokeLocation -Name canalave-city

        Gets the location with the defined name

    .OUTPUTS
        System.Management.Automation.PSCustomObject

        Getting a resource by Id or Name returns the [ LocationDetail ] schema from the PokeAPI OpenAPI spec

        Listing resources returns the [ PaginatedLocationSummaryList ] schema from the PokeAPI OpenAPI spec

    .NOTES
        Endpoint : GET /location
        Endpoint : GET /location/{id}
        Endpoint : GET /location/{name}

    .LINK
        https://celerium.github.io/Celerium.PokeAPI/site/Location/Get-PokeLocation.html
#>

    [CmdletBinding(DefaultParameterSetName = 'ByAll')]
    Param (
        [Parameter(Mandatory = $true, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true, ParameterSetName = 'ById')]
        [ValidateRange(1, [Int]::MaxValue)]
        [Int]$Id,

        [Parameter(Mandatory = $true, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true, ParameterSetName = 'ByName')]
        [ValidatePattern('^[A-Za-z0-9-]+$')]
        [string]$Name,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateRange(0, [Int]::MaxValue)]
        [Int]$Offset,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateRange(1, [Int]::MaxValue)]
        [Int]$Limit,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [Alias('AllPages')]
        [Switch]$AllResults,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateNotNullOrEmpty()]
        [string]$Query,

        [Parameter(Mandatory = $false)]
        [Switch]$NoCache
    )

    begin {}

    process {

        switch ($PSCmdlet.ParameterSetName) {
            'ByAll'  { $ResourceUri = '/location' }
            'ById'   { $ResourceUri = "/location/$Id" }
            'ByName' { $ResourceUri = "/location/$($Name.ToLowerInvariant())" }
        }

        Write-Verbose "[ Get-PokeLocation ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        Set-Variable -Name 'Get_PokeLocation_Parameters' -Value $PSBoundParameters -Scope Global -Force -Confirm:$false -WhatIf:$false

        Invoke-PokeAPIRequest -Method GET -ResourceUri $ResourceUri -UriFilter $PSBoundParameters -AllResults:$AllResults -NoCache:$NoCache

    }

    end {}

}
#EndRegion '.\Public\Location\Get-PokeLocation.ps1' 134
#Region '.\Public\Location\Get-PokeLocationArea.ps1' -1

function Get-PokeLocationArea {
<#
    .SYNOPSIS
        Gets location areas from PokeAPI

    .DESCRIPTION
        The Get-PokeLocationArea cmdlet gets location areas from PokeAPI

        Location areas are sections of areas, such as floors in a building or cave. Each area has its own set of possible Pokemon encounters.

    .PARAMETER Id
        Defines id of the resource

    .PARAMETER Name
        Defines name of the resource

    .PARAMETER Offset
        Defines the resource to start from when listing resources

        By default the list starts at the first resource

    .PARAMETER Limit
        Defines the amount of resources to return with each page

        By default only 20 resources are returned

    .PARAMETER AllResults
        Returns all resources from an endpoint by following each next page link

        If the Limit parameter is not defined then 100 resources are requested per page

    .PARAMETER Query
        Defines a case-insensitive search applied to the name of the resources

        This is only available on a self-hosted PokeAPI and is not supported by pokeapi.co

    .PARAMETER NoCache
        Bypasses the in-memory response cache and requests the resource from PokeAPI

        By default successful responses are cached for one hour

    .EXAMPLE
        Get-PokeLocationArea

        Gets the first 20 location areas

    .EXAMPLE
        Get-PokeLocationArea -Offset 20 -Limit 100

        Gets the next 100 location areas after skipping the first 20

    .EXAMPLE
        Get-PokeLocationArea -AllResults

        Gets all of the location areas using 100 resources per page

    .EXAMPLE
        Get-PokeLocationArea -Id 1

        Gets the location area with the defined id

    .EXAMPLE
        Get-PokeLocationArea -Name canalave-city-area

        Gets the location area with the defined name

    .OUTPUTS
        System.Management.Automation.PSCustomObject

        Getting a resource by Id or Name returns the [ LocationAreaDetail ] schema from the PokeAPI OpenAPI spec

        Listing resources returns the [ PaginatedLocationAreaSummaryList ] schema from the PokeAPI OpenAPI spec

    .NOTES
        Endpoint : GET /location-area
        Endpoint : GET /location-area/{id}
        Endpoint : GET /location-area/{name}

    .LINK
        https://celerium.github.io/Celerium.PokeAPI/site/Location/Get-PokeLocationArea.html
#>

    [CmdletBinding(DefaultParameterSetName = 'ByAll')]
    Param (
        [Parameter(Mandatory = $true, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true, ParameterSetName = 'ById')]
        [ValidateRange(1, [Int]::MaxValue)]
        [Int]$Id,

        [Parameter(Mandatory = $true, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true, ParameterSetName = 'ByName')]
        [ValidatePattern('^[A-Za-z0-9-]+$')]
        [string]$Name,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateRange(0, [Int]::MaxValue)]
        [Int]$Offset,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateRange(1, [Int]::MaxValue)]
        [Int]$Limit,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [Alias('AllPages')]
        [Switch]$AllResults,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateNotNullOrEmpty()]
        [string]$Query,

        [Parameter(Mandatory = $false)]
        [Switch]$NoCache
    )

    begin {}

    process {

        switch ($PSCmdlet.ParameterSetName) {
            'ByAll'  { $ResourceUri = '/location-area' }
            'ById'   { $ResourceUri = "/location-area/$Id" }
            'ByName' { $ResourceUri = "/location-area/$($Name.ToLowerInvariant())" }
        }

        Write-Verbose "[ Get-PokeLocationArea ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        Set-Variable -Name 'Get_PokeLocationArea_Parameters' -Value $PSBoundParameters -Scope Global -Force -Confirm:$false -WhatIf:$false

        Invoke-PokeAPIRequest -Method GET -ResourceUri $ResourceUri -UriFilter $PSBoundParameters -AllResults:$AllResults -NoCache:$NoCache

    }

    end {}

}
#EndRegion '.\Public\Location\Get-PokeLocationArea.ps1' 134
#Region '.\Public\Location\Get-PokeLocationPalParkArea.ps1' -1

function Get-PokeLocationPalParkArea {
<#
    .SYNOPSIS
        Gets pal park areas from PokeAPI

    .DESCRIPTION
        The Get-PokeLocationPalParkArea cmdlet gets pal park areas from PokeAPI

        Areas used for grouping Pokemon encounters in Pal Park. They are like habitats that are specific to Pal Park.

    .PARAMETER Id
        Defines id of the resource

    .PARAMETER Name
        Defines name of the resource

    .PARAMETER Offset
        Defines the resource to start from when listing resources

        By default the list starts at the first resource

    .PARAMETER Limit
        Defines the amount of resources to return with each page

        By default only 20 resources are returned

    .PARAMETER AllResults
        Returns all resources from an endpoint by following each next page link

        If the Limit parameter is not defined then 100 resources are requested per page

    .PARAMETER Query
        Defines a case-insensitive search applied to the name of the resources

        This is only available on a self-hosted PokeAPI and is not supported by pokeapi.co

    .PARAMETER NoCache
        Bypasses the in-memory response cache and requests the resource from PokeAPI

        By default successful responses are cached for one hour

    .EXAMPLE
        Get-PokeLocationPalParkArea

        Gets the first 20 pal park areas

    .EXAMPLE
        Get-PokeLocationPalParkArea -Offset 20 -Limit 100

        Gets the next 100 pal park areas after skipping the first 20

    .EXAMPLE
        Get-PokeLocationPalParkArea -AllResults

        Gets all of the pal park areas using 100 resources per page

    .EXAMPLE
        Get-PokeLocationPalParkArea -Id 1

        Gets the pal park area with the defined id

    .EXAMPLE
        Get-PokeLocationPalParkArea -Name forest

        Gets the pal park area with the defined name

    .OUTPUTS
        System.Management.Automation.PSCustomObject

        Getting a resource by Id or Name returns the [ PalParkAreaDetail ] schema from the PokeAPI OpenAPI spec

        Listing resources returns the [ PaginatedPalParkAreaSummaryList ] schema from the PokeAPI OpenAPI spec

    .NOTES
        Endpoint : GET /pal-park-area
        Endpoint : GET /pal-park-area/{id}
        Endpoint : GET /pal-park-area/{name}

    .LINK
        https://celerium.github.io/Celerium.PokeAPI/site/Location/Get-PokeLocationPalParkArea.html
#>

    [CmdletBinding(DefaultParameterSetName = 'ByAll')]
    Param (
        [Parameter(Mandatory = $true, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true, ParameterSetName = 'ById')]
        [ValidateRange(1, [Int]::MaxValue)]
        [Int]$Id,

        [Parameter(Mandatory = $true, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true, ParameterSetName = 'ByName')]
        [ValidatePattern('^[A-Za-z0-9-]+$')]
        [string]$Name,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateRange(0, [Int]::MaxValue)]
        [Int]$Offset,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateRange(1, [Int]::MaxValue)]
        [Int]$Limit,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [Alias('AllPages')]
        [Switch]$AllResults,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateNotNullOrEmpty()]
        [string]$Query,

        [Parameter(Mandatory = $false)]
        [Switch]$NoCache
    )

    begin {}

    process {

        switch ($PSCmdlet.ParameterSetName) {
            'ByAll'  { $ResourceUri = '/pal-park-area' }
            'ById'   { $ResourceUri = "/pal-park-area/$Id" }
            'ByName' { $ResourceUri = "/pal-park-area/$($Name.ToLowerInvariant())" }
        }

        Write-Verbose "[ Get-PokeLocationPalParkArea ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        Set-Variable -Name 'Get_PokeLocationPalParkArea_Parameters' -Value $PSBoundParameters -Scope Global -Force -Confirm:$false -WhatIf:$false

        Invoke-PokeAPIRequest -Method GET -ResourceUri $ResourceUri -UriFilter $PSBoundParameters -AllResults:$AllResults -NoCache:$NoCache

    }

    end {}

}
#EndRegion '.\Public\Location\Get-PokeLocationPalParkArea.ps1' 134
#Region '.\Public\Location\Get-PokeLocationRegion.ps1' -1

function Get-PokeLocationRegion {
<#
    .SYNOPSIS
        Gets regions from PokeAPI

    .DESCRIPTION
        The Get-PokeLocationRegion cmdlet gets regions from PokeAPI

        A region is an organized area of the Pokemon world. Most often, the main difference between regions is the species of Pokemon that can be encountered within them.

    .PARAMETER Id
        Defines id of the resource

    .PARAMETER Name
        Defines name of the resource

    .PARAMETER Offset
        Defines the resource to start from when listing resources

        By default the list starts at the first resource

    .PARAMETER Limit
        Defines the amount of resources to return with each page

        By default only 20 resources are returned

    .PARAMETER AllResults
        Returns all resources from an endpoint by following each next page link

        If the Limit parameter is not defined then 100 resources are requested per page

    .PARAMETER Query
        Defines a case-insensitive search applied to the name of the resources

        This is only available on a self-hosted PokeAPI and is not supported by pokeapi.co

    .PARAMETER NoCache
        Bypasses the in-memory response cache and requests the resource from PokeAPI

        By default successful responses are cached for one hour

    .EXAMPLE
        Get-PokeLocationRegion

        Gets the first 20 regions

    .EXAMPLE
        Get-PokeLocationRegion -Offset 20 -Limit 100

        Gets the next 100 regions after skipping the first 20

    .EXAMPLE
        Get-PokeLocationRegion -AllResults

        Gets all of the regions using 100 resources per page

    .EXAMPLE
        Get-PokeLocationRegion -Id 1

        Gets the region with the defined id

    .EXAMPLE
        Get-PokeLocationRegion -Name kanto

        Gets the region with the defined name

    .OUTPUTS
        System.Management.Automation.PSCustomObject

        Getting a resource by Id or Name returns the [ RegionDetail ] schema from the PokeAPI OpenAPI spec

        Listing resources returns the [ PaginatedRegionSummaryList ] schema from the PokeAPI OpenAPI spec

    .NOTES
        Endpoint : GET /region
        Endpoint : GET /region/{id}
        Endpoint : GET /region/{name}

    .LINK
        https://celerium.github.io/Celerium.PokeAPI/site/Location/Get-PokeLocationRegion.html
#>

    [CmdletBinding(DefaultParameterSetName = 'ByAll')]
    Param (
        [Parameter(Mandatory = $true, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true, ParameterSetName = 'ById')]
        [ValidateRange(1, [Int]::MaxValue)]
        [Int]$Id,

        [Parameter(Mandatory = $true, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true, ParameterSetName = 'ByName')]
        [ValidatePattern('^[A-Za-z0-9-]+$')]
        [string]$Name,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateRange(0, [Int]::MaxValue)]
        [Int]$Offset,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateRange(1, [Int]::MaxValue)]
        [Int]$Limit,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [Alias('AllPages')]
        [Switch]$AllResults,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateNotNullOrEmpty()]
        [string]$Query,

        [Parameter(Mandatory = $false)]
        [Switch]$NoCache
    )

    begin {}

    process {

        switch ($PSCmdlet.ParameterSetName) {
            'ByAll'  { $ResourceUri = '/region' }
            'ById'   { $ResourceUri = "/region/$Id" }
            'ByName' { $ResourceUri = "/region/$($Name.ToLowerInvariant())" }
        }

        Write-Verbose "[ Get-PokeLocationRegion ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        Set-Variable -Name 'Get_PokeLocationRegion_Parameters' -Value $PSBoundParameters -Scope Global -Force -Confirm:$false -WhatIf:$false

        Invoke-PokeAPIRequest -Method GET -ResourceUri $ResourceUri -UriFilter $PSBoundParameters -AllResults:$AllResults -NoCache:$NoCache

    }

    end {}

}
#EndRegion '.\Public\Location\Get-PokeLocationRegion.ps1' 134
#Region '.\Public\Machine\Get-PokeMachine.ps1' -1

function Get-PokeMachine {
<#
    .SYNOPSIS
        Gets machines from PokeAPI

    .DESCRIPTION
        The Get-PokeMachine cmdlet gets machines from PokeAPI

        Machines are the representation of items that teach moves to Pokemon. They vary from version to version, so it is not certain that one specific TM or HM corresponds to a single Machine.

    .PARAMETER Id
        Defines id of the resource

    .PARAMETER Offset
        Defines the resource to start from when listing resources

        By default the list starts at the first resource

    .PARAMETER Limit
        Defines the amount of resources to return with each page

        By default only 20 resources are returned

    .PARAMETER AllResults
        Returns all resources from an endpoint by following each next page link

        If the Limit parameter is not defined then 100 resources are requested per page

    .PARAMETER Query
        Defines a case-insensitive search applied to the name of the resources

        This is only available on a self-hosted PokeAPI and is not supported by pokeapi.co

    .PARAMETER NoCache
        Bypasses the in-memory response cache and requests the resource from PokeAPI

        By default successful responses are cached for one hour

    .EXAMPLE
        Get-PokeMachine

        Gets the first 20 machines

    .EXAMPLE
        Get-PokeMachine -Offset 20 -Limit 100

        Gets the next 100 machines after skipping the first 20

    .EXAMPLE
        Get-PokeMachine -AllResults

        Gets all of the machines using 100 resources per page

    .EXAMPLE
        Get-PokeMachine -Id 1

        Gets the machine with the defined id

    .OUTPUTS
        System.Management.Automation.PSCustomObject

        Getting a resource by Id or Name returns the [ MachineDetail ] schema from the PokeAPI OpenAPI spec

        Listing resources returns the [ PaginatedMachineSummaryList ] schema from the PokeAPI OpenAPI spec

    .NOTES
        Endpoint : GET /machine
        Endpoint : GET /machine/{id}

    .LINK
        https://celerium.github.io/Celerium.PokeAPI/site/Machine/Get-PokeMachine.html
#>

    [CmdletBinding(DefaultParameterSetName = 'ByAll')]
    Param (
        [Parameter(Mandatory = $true, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true, ParameterSetName = 'ById')]
        [ValidateRange(1, [Int]::MaxValue)]
        [Int]$Id,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateRange(0, [Int]::MaxValue)]
        [Int]$Offset,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateRange(1, [Int]::MaxValue)]
        [Int]$Limit,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [Alias('AllPages')]
        [Switch]$AllResults,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateNotNullOrEmpty()]
        [string]$Query,

        [Parameter(Mandatory = $false)]
        [Switch]$NoCache
    )

    begin {}

    process {

        switch ($PSCmdlet.ParameterSetName) {
            'ByAll'  { $ResourceUri = '/machine' }
            'ById'   { $ResourceUri = "/machine/$Id" }
        }

        Write-Verbose "[ Get-PokeMachine ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        Set-Variable -Name 'Get_PokeMachine_Parameters' -Value $PSBoundParameters -Scope Global -Force -Confirm:$false -WhatIf:$false

        Invoke-PokeAPIRequest -Method GET -ResourceUri $ResourceUri -UriFilter $PSBoundParameters -AllResults:$AllResults -NoCache:$NoCache

    }

    end {}

}
#EndRegion '.\Public\Machine\Get-PokeMachine.ps1' 120
#Region '.\Public\Move\Get-PokeMove.ps1' -1

function Get-PokeMove {
<#
    .SYNOPSIS
        Gets moves from PokeAPI

    .DESCRIPTION
        The Get-PokeMove cmdlet gets moves from PokeAPI

        Moves are the skills of Pokemon in battle. In battle, a Pokemon uses one move each turn.

    .PARAMETER Id
        Defines id of the resource

    .PARAMETER Name
        Defines name of the resource

    .PARAMETER Offset
        Defines the resource to start from when listing resources

        By default the list starts at the first resource

    .PARAMETER Limit
        Defines the amount of resources to return with each page

        By default only 20 resources are returned

    .PARAMETER AllResults
        Returns all resources from an endpoint by following each next page link

        If the Limit parameter is not defined then 100 resources are requested per page

    .PARAMETER Query
        Defines a case-insensitive search applied to the name of the resources

        This is only available on a self-hosted PokeAPI and is not supported by pokeapi.co

    .PARAMETER NoCache
        Bypasses the in-memory response cache and requests the resource from PokeAPI

        By default successful responses are cached for one hour

    .EXAMPLE
        Get-PokeMove

        Gets the first 20 moves

    .EXAMPLE
        Get-PokeMove -Offset 20 -Limit 100

        Gets the next 100 moves after skipping the first 20

    .EXAMPLE
        Get-PokeMove -AllResults

        Gets all of the moves using 100 resources per page

    .EXAMPLE
        Get-PokeMove -Id 1

        Gets the move with the defined id

    .EXAMPLE
        Get-PokeMove -Name pound

        Gets the move with the defined name

    .OUTPUTS
        System.Management.Automation.PSCustomObject

        Getting a resource by Id or Name returns the [ MoveDetail ] schema from the PokeAPI OpenAPI spec

        Listing resources returns the [ PaginatedMoveSummaryList ] schema from the PokeAPI OpenAPI spec

    .NOTES
        Endpoint : GET /move
        Endpoint : GET /move/{id}
        Endpoint : GET /move/{name}

    .LINK
        https://celerium.github.io/Celerium.PokeAPI/site/Move/Get-PokeMove.html
#>

    [CmdletBinding(DefaultParameterSetName = 'ByAll')]
    Param (
        [Parameter(Mandatory = $true, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true, ParameterSetName = 'ById')]
        [ValidateRange(1, [Int]::MaxValue)]
        [Int]$Id,

        [Parameter(Mandatory = $true, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true, ParameterSetName = 'ByName')]
        [ValidatePattern('^[A-Za-z0-9-]+$')]
        [string]$Name,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateRange(0, [Int]::MaxValue)]
        [Int]$Offset,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateRange(1, [Int]::MaxValue)]
        [Int]$Limit,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [Alias('AllPages')]
        [Switch]$AllResults,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateNotNullOrEmpty()]
        [string]$Query,

        [Parameter(Mandatory = $false)]
        [Switch]$NoCache
    )

    begin {}

    process {

        switch ($PSCmdlet.ParameterSetName) {
            'ByAll'  { $ResourceUri = '/move' }
            'ById'   { $ResourceUri = "/move/$Id" }
            'ByName' { $ResourceUri = "/move/$($Name.ToLowerInvariant())" }
        }

        Write-Verbose "[ Get-PokeMove ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        Set-Variable -Name 'Get_PokeMove_Parameters' -Value $PSBoundParameters -Scope Global -Force -Confirm:$false -WhatIf:$false

        Invoke-PokeAPIRequest -Method GET -ResourceUri $ResourceUri -UriFilter $PSBoundParameters -AllResults:$AllResults -NoCache:$NoCache

    }

    end {}

}
#EndRegion '.\Public\Move\Get-PokeMove.ps1' 134
#Region '.\Public\Move\Get-PokeMoveAilment.ps1' -1

function Get-PokeMoveAilment {
<#
    .SYNOPSIS
        Gets move ailments from PokeAPI

    .DESCRIPTION
        The Get-PokeMoveAilment cmdlet gets move ailments from PokeAPI

        Move Ailments are status conditions caused by moves used during battle.

    .PARAMETER Id
        Defines id of the resource

    .PARAMETER Name
        Defines name of the resource

    .PARAMETER Offset
        Defines the resource to start from when listing resources

        By default the list starts at the first resource

    .PARAMETER Limit
        Defines the amount of resources to return with each page

        By default only 20 resources are returned

    .PARAMETER AllResults
        Returns all resources from an endpoint by following each next page link

        If the Limit parameter is not defined then 100 resources are requested per page

    .PARAMETER Query
        Defines a case-insensitive search applied to the name of the resources

        This is only available on a self-hosted PokeAPI and is not supported by pokeapi.co

    .PARAMETER NoCache
        Bypasses the in-memory response cache and requests the resource from PokeAPI

        By default successful responses are cached for one hour

    .EXAMPLE
        Get-PokeMoveAilment

        Gets the first 20 move ailments

    .EXAMPLE
        Get-PokeMoveAilment -Offset 20 -Limit 100

        Gets the next 100 move ailments after skipping the first 20

    .EXAMPLE
        Get-PokeMoveAilment -AllResults

        Gets all of the move ailments using 100 resources per page

    .EXAMPLE
        Get-PokeMoveAilment -Id 1

        Gets the move ailment with the defined id

    .EXAMPLE
        Get-PokeMoveAilment -Name paralysis

        Gets the move ailment with the defined name

    .OUTPUTS
        System.Management.Automation.PSCustomObject

        Getting a resource by Id or Name returns the [ MoveMetaAilmentDetail ] schema from the PokeAPI OpenAPI spec

        Listing resources returns the [ PaginatedMoveMetaAilmentSummaryList ] schema from the PokeAPI OpenAPI spec

    .NOTES
        Endpoint : GET /move-ailment
        Endpoint : GET /move-ailment/{id}
        Endpoint : GET /move-ailment/{name}

    .LINK
        https://celerium.github.io/Celerium.PokeAPI/site/Move/Get-PokeMoveAilment.html
#>

    [CmdletBinding(DefaultParameterSetName = 'ByAll')]
    Param (
        [Parameter(Mandatory = $true, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true, ParameterSetName = 'ById')]
        [ValidateRange(1, [Int]::MaxValue)]
        [Int]$Id,

        [Parameter(Mandatory = $true, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true, ParameterSetName = 'ByName')]
        [ValidatePattern('^[A-Za-z0-9-]+$')]
        [string]$Name,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateRange(0, [Int]::MaxValue)]
        [Int]$Offset,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateRange(1, [Int]::MaxValue)]
        [Int]$Limit,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [Alias('AllPages')]
        [Switch]$AllResults,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateNotNullOrEmpty()]
        [string]$Query,

        [Parameter(Mandatory = $false)]
        [Switch]$NoCache
    )

    begin {}

    process {

        switch ($PSCmdlet.ParameterSetName) {
            'ByAll'  { $ResourceUri = '/move-ailment' }
            'ById'   { $ResourceUri = "/move-ailment/$Id" }
            'ByName' { $ResourceUri = "/move-ailment/$($Name.ToLowerInvariant())" }
        }

        Write-Verbose "[ Get-PokeMoveAilment ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        Set-Variable -Name 'Get_PokeMoveAilment_Parameters' -Value $PSBoundParameters -Scope Global -Force -Confirm:$false -WhatIf:$false

        Invoke-PokeAPIRequest -Method GET -ResourceUri $ResourceUri -UriFilter $PSBoundParameters -AllResults:$AllResults -NoCache:$NoCache

    }

    end {}

}
#EndRegion '.\Public\Move\Get-PokeMoveAilment.ps1' 134
#Region '.\Public\Move\Get-PokeMoveBattleStyle.ps1' -1

function Get-PokeMoveBattleStyle {
<#
    .SYNOPSIS
        Gets move battle styles from PokeAPI

    .DESCRIPTION
        The Get-PokeMoveBattleStyle cmdlet gets move battle styles from PokeAPI

        Styles of moves when used in the Battle Palace.

    .PARAMETER Id
        Defines id of the resource

    .PARAMETER Name
        Defines name of the resource

    .PARAMETER Offset
        Defines the resource to start from when listing resources

        By default the list starts at the first resource

    .PARAMETER Limit
        Defines the amount of resources to return with each page

        By default only 20 resources are returned

    .PARAMETER AllResults
        Returns all resources from an endpoint by following each next page link

        If the Limit parameter is not defined then 100 resources are requested per page

    .PARAMETER Query
        Defines a case-insensitive search applied to the name of the resources

        This is only available on a self-hosted PokeAPI and is not supported by pokeapi.co

    .PARAMETER NoCache
        Bypasses the in-memory response cache and requests the resource from PokeAPI

        By default successful responses are cached for one hour

    .EXAMPLE
        Get-PokeMoveBattleStyle

        Gets the first 20 move battle styles

    .EXAMPLE
        Get-PokeMoveBattleStyle -Offset 20 -Limit 100

        Gets the next 100 move battle styles after skipping the first 20

    .EXAMPLE
        Get-PokeMoveBattleStyle -AllResults

        Gets all of the move battle styles using 100 resources per page

    .EXAMPLE
        Get-PokeMoveBattleStyle -Id 1

        Gets the move battle style with the defined id

    .EXAMPLE
        Get-PokeMoveBattleStyle -Name attack

        Gets the move battle style with the defined name

    .OUTPUTS
        System.Management.Automation.PSCustomObject

        Getting a resource by Id or Name returns the [ MoveBattleStyleDetail ] schema from the PokeAPI OpenAPI spec

        Listing resources returns the [ PaginatedMoveBattleStyleSummaryList ] schema from the PokeAPI OpenAPI spec

    .NOTES
        Endpoint : GET /move-battle-style
        Endpoint : GET /move-battle-style/{id}
        Endpoint : GET /move-battle-style/{name}

    .LINK
        https://celerium.github.io/Celerium.PokeAPI/site/Move/Get-PokeMoveBattleStyle.html
#>

    [CmdletBinding(DefaultParameterSetName = 'ByAll')]
    Param (
        [Parameter(Mandatory = $true, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true, ParameterSetName = 'ById')]
        [ValidateRange(1, [Int]::MaxValue)]
        [Int]$Id,

        [Parameter(Mandatory = $true, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true, ParameterSetName = 'ByName')]
        [ValidatePattern('^[A-Za-z0-9-]+$')]
        [string]$Name,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateRange(0, [Int]::MaxValue)]
        [Int]$Offset,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateRange(1, [Int]::MaxValue)]
        [Int]$Limit,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [Alias('AllPages')]
        [Switch]$AllResults,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateNotNullOrEmpty()]
        [string]$Query,

        [Parameter(Mandatory = $false)]
        [Switch]$NoCache
    )

    begin {}

    process {

        switch ($PSCmdlet.ParameterSetName) {
            'ByAll'  { $ResourceUri = '/move-battle-style' }
            'ById'   { $ResourceUri = "/move-battle-style/$Id" }
            'ByName' { $ResourceUri = "/move-battle-style/$($Name.ToLowerInvariant())" }
        }

        Write-Verbose "[ Get-PokeMoveBattleStyle ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        Set-Variable -Name 'Get_PokeMoveBattleStyle_Parameters' -Value $PSBoundParameters -Scope Global -Force -Confirm:$false -WhatIf:$false

        Invoke-PokeAPIRequest -Method GET -ResourceUri $ResourceUri -UriFilter $PSBoundParameters -AllResults:$AllResults -NoCache:$NoCache

    }

    end {}

}
#EndRegion '.\Public\Move\Get-PokeMoveBattleStyle.ps1' 134
#Region '.\Public\Move\Get-PokeMoveCategory.ps1' -1

function Get-PokeMoveCategory {
<#
    .SYNOPSIS
        Gets move categories from PokeAPI

    .DESCRIPTION
        The Get-PokeMoveCategory cmdlet gets move categories from PokeAPI

        Very general categories that loosely group move effects.

    .PARAMETER Id
        Defines id of the resource

    .PARAMETER Name
        Defines name of the resource

    .PARAMETER Offset
        Defines the resource to start from when listing resources

        By default the list starts at the first resource

    .PARAMETER Limit
        Defines the amount of resources to return with each page

        By default only 20 resources are returned

    .PARAMETER AllResults
        Returns all resources from an endpoint by following each next page link

        If the Limit parameter is not defined then 100 resources are requested per page

    .PARAMETER Query
        Defines a case-insensitive search applied to the name of the resources

        This is only available on a self-hosted PokeAPI and is not supported by pokeapi.co

    .PARAMETER NoCache
        Bypasses the in-memory response cache and requests the resource from PokeAPI

        By default successful responses are cached for one hour

    .EXAMPLE
        Get-PokeMoveCategory

        Gets the first 20 move categories

    .EXAMPLE
        Get-PokeMoveCategory -Offset 20 -Limit 100

        Gets the next 100 move categories after skipping the first 20

    .EXAMPLE
        Get-PokeMoveCategory -AllResults

        Gets all of the move categories using 100 resources per page

    .EXAMPLE
        Get-PokeMoveCategory -Id 1

        Gets the move category with the defined id

    .EXAMPLE
        Get-PokeMoveCategory -Name damage

        Gets the move category with the defined name

    .OUTPUTS
        System.Management.Automation.PSCustomObject

        Getting a resource by Id or Name returns the [ MoveMetaCategoryDetail ] schema from the PokeAPI OpenAPI spec

        Listing resources returns the [ PaginatedMoveMetaCategorySummaryList ] schema from the PokeAPI OpenAPI spec

    .NOTES
        Endpoint : GET /move-category
        Endpoint : GET /move-category/{id}
        Endpoint : GET /move-category/{name}

    .LINK
        https://celerium.github.io/Celerium.PokeAPI/site/Move/Get-PokeMoveCategory.html
#>

    [CmdletBinding(DefaultParameterSetName = 'ByAll')]
    Param (
        [Parameter(Mandatory = $true, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true, ParameterSetName = 'ById')]
        [ValidateRange(1, [Int]::MaxValue)]
        [Int]$Id,

        [Parameter(Mandatory = $true, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true, ParameterSetName = 'ByName')]
        [ValidatePattern('^[A-Za-z0-9-]+$')]
        [string]$Name,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateRange(0, [Int]::MaxValue)]
        [Int]$Offset,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateRange(1, [Int]::MaxValue)]
        [Int]$Limit,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [Alias('AllPages')]
        [Switch]$AllResults,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateNotNullOrEmpty()]
        [string]$Query,

        [Parameter(Mandatory = $false)]
        [Switch]$NoCache
    )

    begin {}

    process {

        switch ($PSCmdlet.ParameterSetName) {
            'ByAll'  { $ResourceUri = '/move-category' }
            'ById'   { $ResourceUri = "/move-category/$Id" }
            'ByName' { $ResourceUri = "/move-category/$($Name.ToLowerInvariant())" }
        }

        Write-Verbose "[ Get-PokeMoveCategory ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        Set-Variable -Name 'Get_PokeMoveCategory_Parameters' -Value $PSBoundParameters -Scope Global -Force -Confirm:$false -WhatIf:$false

        Invoke-PokeAPIRequest -Method GET -ResourceUri $ResourceUri -UriFilter $PSBoundParameters -AllResults:$AllResults -NoCache:$NoCache

    }

    end {}

}
#EndRegion '.\Public\Move\Get-PokeMoveCategory.ps1' 134
#Region '.\Public\Move\Get-PokeMoveDamageClass.ps1' -1

function Get-PokeMoveDamageClass {
<#
    .SYNOPSIS
        Gets move damage classes from PokeAPI

    .DESCRIPTION
        The Get-PokeMoveDamageClass cmdlet gets move damage classes from PokeAPI

        Damage classes moves can have, e.g. physical, special, or non-damaging.

    .PARAMETER Id
        Defines id of the resource

    .PARAMETER Name
        Defines name of the resource

    .PARAMETER Offset
        Defines the resource to start from when listing resources

        By default the list starts at the first resource

    .PARAMETER Limit
        Defines the amount of resources to return with each page

        By default only 20 resources are returned

    .PARAMETER AllResults
        Returns all resources from an endpoint by following each next page link

        If the Limit parameter is not defined then 100 resources are requested per page

    .PARAMETER Query
        Defines a case-insensitive search applied to the name of the resources

        This is only available on a self-hosted PokeAPI and is not supported by pokeapi.co

    .PARAMETER NoCache
        Bypasses the in-memory response cache and requests the resource from PokeAPI

        By default successful responses are cached for one hour

    .EXAMPLE
        Get-PokeMoveDamageClass

        Gets the first 20 move damage classes

    .EXAMPLE
        Get-PokeMoveDamageClass -Offset 20 -Limit 100

        Gets the next 100 move damage classes after skipping the first 20

    .EXAMPLE
        Get-PokeMoveDamageClass -AllResults

        Gets all of the move damage classes using 100 resources per page

    .EXAMPLE
        Get-PokeMoveDamageClass -Id 1

        Gets the move damage class with the defined id

    .EXAMPLE
        Get-PokeMoveDamageClass -Name status

        Gets the move damage class with the defined name

    .OUTPUTS
        System.Management.Automation.PSCustomObject

        Getting a resource by Id or Name returns the [ MoveDamageClassDetail ] schema from the PokeAPI OpenAPI spec

        Listing resources returns the [ PaginatedMoveDamageClassSummaryList ] schema from the PokeAPI OpenAPI spec

    .NOTES
        Endpoint : GET /move-damage-class
        Endpoint : GET /move-damage-class/{id}
        Endpoint : GET /move-damage-class/{name}

    .LINK
        https://celerium.github.io/Celerium.PokeAPI/site/Move/Get-PokeMoveDamageClass.html
#>

    [CmdletBinding(DefaultParameterSetName = 'ByAll')]
    Param (
        [Parameter(Mandatory = $true, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true, ParameterSetName = 'ById')]
        [ValidateRange(1, [Int]::MaxValue)]
        [Int]$Id,

        [Parameter(Mandatory = $true, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true, ParameterSetName = 'ByName')]
        [ValidatePattern('^[A-Za-z0-9-]+$')]
        [string]$Name,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateRange(0, [Int]::MaxValue)]
        [Int]$Offset,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateRange(1, [Int]::MaxValue)]
        [Int]$Limit,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [Alias('AllPages')]
        [Switch]$AllResults,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateNotNullOrEmpty()]
        [string]$Query,

        [Parameter(Mandatory = $false)]
        [Switch]$NoCache
    )

    begin {}

    process {

        switch ($PSCmdlet.ParameterSetName) {
            'ByAll'  { $ResourceUri = '/move-damage-class' }
            'ById'   { $ResourceUri = "/move-damage-class/$Id" }
            'ByName' { $ResourceUri = "/move-damage-class/$($Name.ToLowerInvariant())" }
        }

        Write-Verbose "[ Get-PokeMoveDamageClass ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        Set-Variable -Name 'Get_PokeMoveDamageClass_Parameters' -Value $PSBoundParameters -Scope Global -Force -Confirm:$false -WhatIf:$false

        Invoke-PokeAPIRequest -Method GET -ResourceUri $ResourceUri -UriFilter $PSBoundParameters -AllResults:$AllResults -NoCache:$NoCache

    }

    end {}

}
#EndRegion '.\Public\Move\Get-PokeMoveDamageClass.ps1' 134
#Region '.\Public\Move\Get-PokeMoveLearnMethod.ps1' -1

function Get-PokeMoveLearnMethod {
<#
    .SYNOPSIS
        Gets move learn methods from PokeAPI

    .DESCRIPTION
        The Get-PokeMoveLearnMethod cmdlet gets move learn methods from PokeAPI

        Methods by which Pokemon can learn moves.

    .PARAMETER Id
        Defines id of the resource

    .PARAMETER Name
        Defines name of the resource

    .PARAMETER Offset
        Defines the resource to start from when listing resources

        By default the list starts at the first resource

    .PARAMETER Limit
        Defines the amount of resources to return with each page

        By default only 20 resources are returned

    .PARAMETER AllResults
        Returns all resources from an endpoint by following each next page link

        If the Limit parameter is not defined then 100 resources are requested per page

    .PARAMETER Query
        Defines a case-insensitive search applied to the name of the resources

        This is only available on a self-hosted PokeAPI and is not supported by pokeapi.co

    .PARAMETER NoCache
        Bypasses the in-memory response cache and requests the resource from PokeAPI

        By default successful responses are cached for one hour

    .EXAMPLE
        Get-PokeMoveLearnMethod

        Gets the first 20 move learn methods

    .EXAMPLE
        Get-PokeMoveLearnMethod -Offset 20 -Limit 100

        Gets the next 100 move learn methods after skipping the first 20

    .EXAMPLE
        Get-PokeMoveLearnMethod -AllResults

        Gets all of the move learn methods using 100 resources per page

    .EXAMPLE
        Get-PokeMoveLearnMethod -Id 1

        Gets the move learn method with the defined id

    .EXAMPLE
        Get-PokeMoveLearnMethod -Name level-up

        Gets the move learn method with the defined name

    .OUTPUTS
        System.Management.Automation.PSCustomObject

        Getting a resource by Id or Name returns the [ MoveLearnMethodDetail ] schema from the PokeAPI OpenAPI spec

        Listing resources returns the [ PaginatedMoveLearnMethodSummaryList ] schema from the PokeAPI OpenAPI spec

    .NOTES
        Endpoint : GET /move-learn-method
        Endpoint : GET /move-learn-method/{id}
        Endpoint : GET /move-learn-method/{name}

    .LINK
        https://celerium.github.io/Celerium.PokeAPI/site/Move/Get-PokeMoveLearnMethod.html
#>

    [CmdletBinding(DefaultParameterSetName = 'ByAll')]
    Param (
        [Parameter(Mandatory = $true, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true, ParameterSetName = 'ById')]
        [ValidateRange(1, [Int]::MaxValue)]
        [Int]$Id,

        [Parameter(Mandatory = $true, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true, ParameterSetName = 'ByName')]
        [ValidatePattern('^[A-Za-z0-9-]+$')]
        [string]$Name,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateRange(0, [Int]::MaxValue)]
        [Int]$Offset,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateRange(1, [Int]::MaxValue)]
        [Int]$Limit,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [Alias('AllPages')]
        [Switch]$AllResults,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateNotNullOrEmpty()]
        [string]$Query,

        [Parameter(Mandatory = $false)]
        [Switch]$NoCache
    )

    begin {}

    process {

        switch ($PSCmdlet.ParameterSetName) {
            'ByAll'  { $ResourceUri = '/move-learn-method' }
            'ById'   { $ResourceUri = "/move-learn-method/$Id" }
            'ByName' { $ResourceUri = "/move-learn-method/$($Name.ToLowerInvariant())" }
        }

        Write-Verbose "[ Get-PokeMoveLearnMethod ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        Set-Variable -Name 'Get_PokeMoveLearnMethod_Parameters' -Value $PSBoundParameters -Scope Global -Force -Confirm:$false -WhatIf:$false

        Invoke-PokeAPIRequest -Method GET -ResourceUri $ResourceUri -UriFilter $PSBoundParameters -AllResults:$AllResults -NoCache:$NoCache

    }

    end {}

}
#EndRegion '.\Public\Move\Get-PokeMoveLearnMethod.ps1' 134
#Region '.\Public\Move\Get-PokeMoveTarget.ps1' -1

function Get-PokeMoveTarget {
<#
    .SYNOPSIS
        Gets move targets from PokeAPI

    .DESCRIPTION
        The Get-PokeMoveTarget cmdlet gets move targets from PokeAPI

        Targets moves can be directed at during battle. Targets can be Pokemon, environments or even other moves.

    .PARAMETER Id
        Defines id of the resource

    .PARAMETER Name
        Defines name of the resource

    .PARAMETER Offset
        Defines the resource to start from when listing resources

        By default the list starts at the first resource

    .PARAMETER Limit
        Defines the amount of resources to return with each page

        By default only 20 resources are returned

    .PARAMETER AllResults
        Returns all resources from an endpoint by following each next page link

        If the Limit parameter is not defined then 100 resources are requested per page

    .PARAMETER Query
        Defines a case-insensitive search applied to the name of the resources

        This is only available on a self-hosted PokeAPI and is not supported by pokeapi.co

    .PARAMETER NoCache
        Bypasses the in-memory response cache and requests the resource from PokeAPI

        By default successful responses are cached for one hour

    .EXAMPLE
        Get-PokeMoveTarget

        Gets the first 20 move targets

    .EXAMPLE
        Get-PokeMoveTarget -Offset 20 -Limit 100

        Gets the next 100 move targets after skipping the first 20

    .EXAMPLE
        Get-PokeMoveTarget -AllResults

        Gets all of the move targets using 100 resources per page

    .EXAMPLE
        Get-PokeMoveTarget -Id 1

        Gets the move target with the defined id

    .EXAMPLE
        Get-PokeMoveTarget -Name specific-move

        Gets the move target with the defined name

    .OUTPUTS
        System.Management.Automation.PSCustomObject

        Getting a resource by Id or Name returns the [ MoveTargetDetail ] schema from the PokeAPI OpenAPI spec

        Listing resources returns the [ PaginatedMoveTargetSummaryList ] schema from the PokeAPI OpenAPI spec

    .NOTES
        Endpoint : GET /move-target
        Endpoint : GET /move-target/{id}
        Endpoint : GET /move-target/{name}

    .LINK
        https://celerium.github.io/Celerium.PokeAPI/site/Move/Get-PokeMoveTarget.html
#>

    [CmdletBinding(DefaultParameterSetName = 'ByAll')]
    Param (
        [Parameter(Mandatory = $true, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true, ParameterSetName = 'ById')]
        [ValidateRange(1, [Int]::MaxValue)]
        [Int]$Id,

        [Parameter(Mandatory = $true, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true, ParameterSetName = 'ByName')]
        [ValidatePattern('^[A-Za-z0-9-]+$')]
        [string]$Name,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateRange(0, [Int]::MaxValue)]
        [Int]$Offset,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateRange(1, [Int]::MaxValue)]
        [Int]$Limit,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [Alias('AllPages')]
        [Switch]$AllResults,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateNotNullOrEmpty()]
        [string]$Query,

        [Parameter(Mandatory = $false)]
        [Switch]$NoCache
    )

    begin {}

    process {

        switch ($PSCmdlet.ParameterSetName) {
            'ByAll'  { $ResourceUri = '/move-target' }
            'ById'   { $ResourceUri = "/move-target/$Id" }
            'ByName' { $ResourceUri = "/move-target/$($Name.ToLowerInvariant())" }
        }

        Write-Verbose "[ Get-PokeMoveTarget ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        Set-Variable -Name 'Get_PokeMoveTarget_Parameters' -Value $PSBoundParameters -Scope Global -Force -Confirm:$false -WhatIf:$false

        Invoke-PokeAPIRequest -Method GET -ResourceUri $ResourceUri -UriFilter $PSBoundParameters -AllResults:$AllResults -NoCache:$NoCache

    }

    end {}

}
#EndRegion '.\Public\Move\Get-PokeMoveTarget.ps1' 134
#Region '.\Public\Pokemon\Get-PokePokemon.ps1' -1

function Get-PokePokemon {
<#
    .SYNOPSIS
        Gets Pokemon from PokeAPI

    .DESCRIPTION
        The Get-PokePokemon cmdlet gets Pokemon from PokeAPI

        Pokemon are the creatures that inhabit the world of the Pokemon games. They can be caught using Pokeballs and trained by battling with other Pokemon. Each Pokemon belongs to a specific species but may take on a variant which makes it differ from other Pokemon of the same species, such as base stats, available abilities and typings.

    .PARAMETER Id
        Defines id of the resource

    .PARAMETER Name
        Defines name of the resource

    .PARAMETER Offset
        Defines the resource to start from when listing resources

        By default the list starts at the first resource

    .PARAMETER Limit
        Defines the amount of resources to return with each page

        By default only 20 resources are returned

    .PARAMETER AllResults
        Returns all resources from an endpoint by following each next page link

        If the Limit parameter is not defined then 100 resources are requested per page

    .PARAMETER Query
        Defines a case-insensitive search applied to the name of the resources

        This is only available on a self-hosted PokeAPI and is not supported by pokeapi.co

    .PARAMETER NoCache
        Bypasses the in-memory response cache and requests the resource from PokeAPI

        By default successful responses are cached for one hour

    .EXAMPLE
        Get-PokePokemon

        Gets the first 20 Pokemon

    .EXAMPLE
        Get-PokePokemon -Offset 20 -Limit 100

        Gets the next 100 Pokemon after skipping the first 20

    .EXAMPLE
        Get-PokePokemon -AllResults

        Gets all of the Pokemon using 100 resources per page

    .EXAMPLE
        Get-PokePokemon -Id 1

        Gets the Pokemon with the defined id

    .EXAMPLE
        Get-PokePokemon -Name ditto

        Gets the Pokemon with the defined name

    .OUTPUTS
        System.Management.Automation.PSCustomObject

        Getting a resource by Id or Name returns the [ PokemonDetail ] schema from the PokeAPI OpenAPI spec

        Listing resources returns the [ PaginatedPokemonSummaryList ] schema from the PokeAPI OpenAPI spec

    .NOTES
        Endpoint : GET /pokemon
        Endpoint : GET /pokemon/{id}
        Endpoint : GET /pokemon/{name}

    .LINK
        https://celerium.github.io/Celerium.PokeAPI/site/Pokemon/Get-PokePokemon.html
#>

    [CmdletBinding(DefaultParameterSetName = 'ByAll')]
    Param (
        [Parameter(Mandatory = $true, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true, ParameterSetName = 'ById')]
        [ValidateRange(1, [Int]::MaxValue)]
        [Int]$Id,

        [Parameter(Mandatory = $true, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true, ParameterSetName = 'ByName')]
        [ValidatePattern('^[A-Za-z0-9-]+$')]
        [string]$Name,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateRange(0, [Int]::MaxValue)]
        [Int]$Offset,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateRange(1, [Int]::MaxValue)]
        [Int]$Limit,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [Alias('AllPages')]
        [Switch]$AllResults,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateNotNullOrEmpty()]
        [string]$Query,

        [Parameter(Mandatory = $false)]
        [Switch]$NoCache
    )

    begin {}

    process {

        switch ($PSCmdlet.ParameterSetName) {
            'ByAll'  { $ResourceUri = '/pokemon' }
            'ById'   { $ResourceUri = "/pokemon/$Id" }
            'ByName' { $ResourceUri = "/pokemon/$($Name.ToLowerInvariant())" }
        }

        Write-Verbose "[ Get-PokePokemon ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        Set-Variable -Name 'Get_PokePokemon_Parameters' -Value $PSBoundParameters -Scope Global -Force -Confirm:$false -WhatIf:$false

        Invoke-PokeAPIRequest -Method GET -ResourceUri $ResourceUri -UriFilter $PSBoundParameters -AllResults:$AllResults -NoCache:$NoCache

    }

    end {}

}
#EndRegion '.\Public\Pokemon\Get-PokePokemon.ps1' 134
#Region '.\Public\Pokemon\Get-PokePokemonAbility.ps1' -1

function Get-PokePokemonAbility {
<#
    .SYNOPSIS
        Gets Pokemon abilities from PokeAPI

    .DESCRIPTION
        The Get-PokePokemonAbility cmdlet gets Pokemon abilities from PokeAPI

        Abilities provide passive effects for Pokemon in battle or in the overworld. Pokemon have multiple possible abilities but can have only one ability at a time.

    .PARAMETER Id
        Defines id of the resource

    .PARAMETER Name
        Defines name of the resource

    .PARAMETER Offset
        Defines the resource to start from when listing resources

        By default the list starts at the first resource

    .PARAMETER Limit
        Defines the amount of resources to return with each page

        By default only 20 resources are returned

    .PARAMETER AllResults
        Returns all resources from an endpoint by following each next page link

        If the Limit parameter is not defined then 100 resources are requested per page

    .PARAMETER Query
        Defines a case-insensitive search applied to the name of the resources

        This is only available on a self-hosted PokeAPI and is not supported by pokeapi.co

    .PARAMETER NoCache
        Bypasses the in-memory response cache and requests the resource from PokeAPI

        By default successful responses are cached for one hour

    .EXAMPLE
        Get-PokePokemonAbility

        Gets the first 20 Pokemon abilities

    .EXAMPLE
        Get-PokePokemonAbility -Offset 20 -Limit 100

        Gets the next 100 Pokemon abilities after skipping the first 20

    .EXAMPLE
        Get-PokePokemonAbility -AllResults

        Gets all of the Pokemon abilities using 100 resources per page

    .EXAMPLE
        Get-PokePokemonAbility -Id 1

        Gets the Pokemon ability with the defined id

    .EXAMPLE
        Get-PokePokemonAbility -Name stench

        Gets the Pokemon ability with the defined name

    .OUTPUTS
        System.Management.Automation.PSCustomObject

        Getting a resource by Id or Name returns the [ AbilityDetail ] schema from the PokeAPI OpenAPI spec

        Listing resources returns the [ PaginatedAbilitySummaryList ] schema from the PokeAPI OpenAPI spec

    .NOTES
        Endpoint : GET /ability
        Endpoint : GET /ability/{id}
        Endpoint : GET /ability/{name}

    .LINK
        https://celerium.github.io/Celerium.PokeAPI/site/Pokemon/Get-PokePokemonAbility.html
#>

    [CmdletBinding(DefaultParameterSetName = 'ByAll')]
    Param (
        [Parameter(Mandatory = $true, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true, ParameterSetName = 'ById')]
        [ValidateRange(1, [Int]::MaxValue)]
        [Int]$Id,

        [Parameter(Mandatory = $true, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true, ParameterSetName = 'ByName')]
        [ValidatePattern('^[A-Za-z0-9-]+$')]
        [string]$Name,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateRange(0, [Int]::MaxValue)]
        [Int]$Offset,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateRange(1, [Int]::MaxValue)]
        [Int]$Limit,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [Alias('AllPages')]
        [Switch]$AllResults,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateNotNullOrEmpty()]
        [string]$Query,

        [Parameter(Mandatory = $false)]
        [Switch]$NoCache
    )

    begin {}

    process {

        switch ($PSCmdlet.ParameterSetName) {
            'ByAll'  { $ResourceUri = '/ability' }
            'ById'   { $ResourceUri = "/ability/$Id" }
            'ByName' { $ResourceUri = "/ability/$($Name.ToLowerInvariant())" }
        }

        Write-Verbose "[ Get-PokePokemonAbility ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        Set-Variable -Name 'Get_PokePokemonAbility_Parameters' -Value $PSBoundParameters -Scope Global -Force -Confirm:$false -WhatIf:$false

        Invoke-PokeAPIRequest -Method GET -ResourceUri $ResourceUri -UriFilter $PSBoundParameters -AllResults:$AllResults -NoCache:$NoCache

    }

    end {}

}
#EndRegion '.\Public\Pokemon\Get-PokePokemonAbility.ps1' 134
#Region '.\Public\Pokemon\Get-PokePokemonCharacteristic.ps1' -1

function Get-PokePokemonCharacteristic {
<#
    .SYNOPSIS
        Gets Pokemon characteristics from PokeAPI

    .DESCRIPTION
        The Get-PokePokemonCharacteristic cmdlet gets Pokemon characteristics from PokeAPI

        Characteristics indicate which stat contains a Pokemon highest IV. A Pokemon has exactly one Characteristic, which depends on its IVs in a certain way.

    .PARAMETER Id
        Defines id of the resource

    .PARAMETER Offset
        Defines the resource to start from when listing resources

        By default the list starts at the first resource

    .PARAMETER Limit
        Defines the amount of resources to return with each page

        By default only 20 resources are returned

    .PARAMETER AllResults
        Returns all resources from an endpoint by following each next page link

        If the Limit parameter is not defined then 100 resources are requested per page

    .PARAMETER Query
        Defines a case-insensitive search applied to the name of the resources

        This is only available on a self-hosted PokeAPI and is not supported by pokeapi.co

    .PARAMETER NoCache
        Bypasses the in-memory response cache and requests the resource from PokeAPI

        By default successful responses are cached for one hour

    .EXAMPLE
        Get-PokePokemonCharacteristic

        Gets the first 20 Pokemon characteristics

    .EXAMPLE
        Get-PokePokemonCharacteristic -Offset 20 -Limit 100

        Gets the next 100 Pokemon characteristics after skipping the first 20

    .EXAMPLE
        Get-PokePokemonCharacteristic -AllResults

        Gets all of the Pokemon characteristics using 100 resources per page

    .EXAMPLE
        Get-PokePokemonCharacteristic -Id 1

        Gets the Pokemon characteristic with the defined id

    .OUTPUTS
        System.Management.Automation.PSCustomObject

        Getting a resource by Id or Name returns the [ CharacteristicDetail ] schema from the PokeAPI OpenAPI spec

        Listing resources returns the [ PaginatedCharacteristicSummaryList ] schema from the PokeAPI OpenAPI spec

    .NOTES
        Endpoint : GET /characteristic
        Endpoint : GET /characteristic/{id}

    .LINK
        https://celerium.github.io/Celerium.PokeAPI/site/Pokemon/Get-PokePokemonCharacteristic.html
#>

    [CmdletBinding(DefaultParameterSetName = 'ByAll')]
    Param (
        [Parameter(Mandatory = $true, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true, ParameterSetName = 'ById')]
        [ValidateRange(1, [Int]::MaxValue)]
        [Int]$Id,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateRange(0, [Int]::MaxValue)]
        [Int]$Offset,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateRange(1, [Int]::MaxValue)]
        [Int]$Limit,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [Alias('AllPages')]
        [Switch]$AllResults,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateNotNullOrEmpty()]
        [string]$Query,

        [Parameter(Mandatory = $false)]
        [Switch]$NoCache
    )

    begin {}

    process {

        switch ($PSCmdlet.ParameterSetName) {
            'ByAll'  { $ResourceUri = '/characteristic' }
            'ById'   { $ResourceUri = "/characteristic/$Id" }
        }

        Write-Verbose "[ Get-PokePokemonCharacteristic ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        Set-Variable -Name 'Get_PokePokemonCharacteristic_Parameters' -Value $PSBoundParameters -Scope Global -Force -Confirm:$false -WhatIf:$false

        Invoke-PokeAPIRequest -Method GET -ResourceUri $ResourceUri -UriFilter $PSBoundParameters -AllResults:$AllResults -NoCache:$NoCache

    }

    end {}

}
#EndRegion '.\Public\Pokemon\Get-PokePokemonCharacteristic.ps1' 120
#Region '.\Public\Pokemon\Get-PokePokemonColor.ps1' -1

function Get-PokePokemonColor {
<#
    .SYNOPSIS
        Gets Pokemon colors from PokeAPI

    .DESCRIPTION
        The Get-PokePokemonColor cmdlet gets Pokemon colors from PokeAPI

        Colors used for sorting Pokemon in a Pokedex. The color listed in the Pokedex is usually the color most apparent or covering each Pokemon body.

    .PARAMETER Id
        Defines id of the resource

    .PARAMETER Name
        Defines name of the resource

    .PARAMETER Offset
        Defines the resource to start from when listing resources

        By default the list starts at the first resource

    .PARAMETER Limit
        Defines the amount of resources to return with each page

        By default only 20 resources are returned

    .PARAMETER AllResults
        Returns all resources from an endpoint by following each next page link

        If the Limit parameter is not defined then 100 resources are requested per page

    .PARAMETER Query
        Defines a case-insensitive search applied to the name of the resources

        This is only available on a self-hosted PokeAPI and is not supported by pokeapi.co

    .PARAMETER NoCache
        Bypasses the in-memory response cache and requests the resource from PokeAPI

        By default successful responses are cached for one hour

    .EXAMPLE
        Get-PokePokemonColor

        Gets the first 20 Pokemon colors

    .EXAMPLE
        Get-PokePokemonColor -Offset 20 -Limit 100

        Gets the next 100 Pokemon colors after skipping the first 20

    .EXAMPLE
        Get-PokePokemonColor -AllResults

        Gets all of the Pokemon colors using 100 resources per page

    .EXAMPLE
        Get-PokePokemonColor -Id 1

        Gets the Pokemon color with the defined id

    .EXAMPLE
        Get-PokePokemonColor -Name black

        Gets the Pokemon color with the defined name

    .OUTPUTS
        System.Management.Automation.PSCustomObject

        Getting a resource by Id or Name returns the [ PokemonColorDetail ] schema from the PokeAPI OpenAPI spec

        Listing resources returns the [ PaginatedPokemonColorSummaryList ] schema from the PokeAPI OpenAPI spec

    .NOTES
        Endpoint : GET /pokemon-color
        Endpoint : GET /pokemon-color/{id}
        Endpoint : GET /pokemon-color/{name}

    .LINK
        https://celerium.github.io/Celerium.PokeAPI/site/Pokemon/Get-PokePokemonColor.html
#>

    [CmdletBinding(DefaultParameterSetName = 'ByAll')]
    Param (
        [Parameter(Mandatory = $true, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true, ParameterSetName = 'ById')]
        [ValidateRange(1, [Int]::MaxValue)]
        [Int]$Id,

        [Parameter(Mandatory = $true, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true, ParameterSetName = 'ByName')]
        [ValidatePattern('^[A-Za-z0-9-]+$')]
        [string]$Name,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateRange(0, [Int]::MaxValue)]
        [Int]$Offset,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateRange(1, [Int]::MaxValue)]
        [Int]$Limit,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [Alias('AllPages')]
        [Switch]$AllResults,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateNotNullOrEmpty()]
        [string]$Query,

        [Parameter(Mandatory = $false)]
        [Switch]$NoCache
    )

    begin {}

    process {

        switch ($PSCmdlet.ParameterSetName) {
            'ByAll'  { $ResourceUri = '/pokemon-color' }
            'ById'   { $ResourceUri = "/pokemon-color/$Id" }
            'ByName' { $ResourceUri = "/pokemon-color/$($Name.ToLowerInvariant())" }
        }

        Write-Verbose "[ Get-PokePokemonColor ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        Set-Variable -Name 'Get_PokePokemonColor_Parameters' -Value $PSBoundParameters -Scope Global -Force -Confirm:$false -WhatIf:$false

        Invoke-PokeAPIRequest -Method GET -ResourceUri $ResourceUri -UriFilter $PSBoundParameters -AllResults:$AllResults -NoCache:$NoCache

    }

    end {}

}
#EndRegion '.\Public\Pokemon\Get-PokePokemonColor.ps1' 134
#Region '.\Public\Pokemon\Get-PokePokemonEggGroup.ps1' -1

function Get-PokePokemonEggGroup {
<#
    .SYNOPSIS
        Gets egg groups from PokeAPI

    .DESCRIPTION
        The Get-PokePokemonEggGroup cmdlet gets egg groups from PokeAPI

        Egg Groups are categories which determine which Pokemon are able to interbreed.

    .PARAMETER Id
        Defines id of the resource

    .PARAMETER Name
        Defines name of the resource

    .PARAMETER Offset
        Defines the resource to start from when listing resources

        By default the list starts at the first resource

    .PARAMETER Limit
        Defines the amount of resources to return with each page

        By default only 20 resources are returned

    .PARAMETER AllResults
        Returns all resources from an endpoint by following each next page link

        If the Limit parameter is not defined then 100 resources are requested per page

    .PARAMETER Query
        Defines a case-insensitive search applied to the name of the resources

        This is only available on a self-hosted PokeAPI and is not supported by pokeapi.co

    .PARAMETER NoCache
        Bypasses the in-memory response cache and requests the resource from PokeAPI

        By default successful responses are cached for one hour

    .EXAMPLE
        Get-PokePokemonEggGroup

        Gets the first 20 egg groups

    .EXAMPLE
        Get-PokePokemonEggGroup -Offset 20 -Limit 100

        Gets the next 100 egg groups after skipping the first 20

    .EXAMPLE
        Get-PokePokemonEggGroup -AllResults

        Gets all of the egg groups using 100 resources per page

    .EXAMPLE
        Get-PokePokemonEggGroup -Id 1

        Gets the egg group with the defined id

    .EXAMPLE
        Get-PokePokemonEggGroup -Name monster

        Gets the egg group with the defined name

    .OUTPUTS
        System.Management.Automation.PSCustomObject

        Getting a resource by Id or Name returns the [ EggGroupDetail ] schema from the PokeAPI OpenAPI spec

        Listing resources returns the [ PaginatedEggGroupSummaryList ] schema from the PokeAPI OpenAPI spec

    .NOTES
        Endpoint : GET /egg-group
        Endpoint : GET /egg-group/{id}
        Endpoint : GET /egg-group/{name}

    .LINK
        https://celerium.github.io/Celerium.PokeAPI/site/Pokemon/Get-PokePokemonEggGroup.html
#>

    [CmdletBinding(DefaultParameterSetName = 'ByAll')]
    Param (
        [Parameter(Mandatory = $true, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true, ParameterSetName = 'ById')]
        [ValidateRange(1, [Int]::MaxValue)]
        [Int]$Id,

        [Parameter(Mandatory = $true, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true, ParameterSetName = 'ByName')]
        [ValidatePattern('^[A-Za-z0-9-]+$')]
        [string]$Name,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateRange(0, [Int]::MaxValue)]
        [Int]$Offset,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateRange(1, [Int]::MaxValue)]
        [Int]$Limit,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [Alias('AllPages')]
        [Switch]$AllResults,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateNotNullOrEmpty()]
        [string]$Query,

        [Parameter(Mandatory = $false)]
        [Switch]$NoCache
    )

    begin {}

    process {

        switch ($PSCmdlet.ParameterSetName) {
            'ByAll'  { $ResourceUri = '/egg-group' }
            'ById'   { $ResourceUri = "/egg-group/$Id" }
            'ByName' { $ResourceUri = "/egg-group/$($Name.ToLowerInvariant())" }
        }

        Write-Verbose "[ Get-PokePokemonEggGroup ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        Set-Variable -Name 'Get_PokePokemonEggGroup_Parameters' -Value $PSBoundParameters -Scope Global -Force -Confirm:$false -WhatIf:$false

        Invoke-PokeAPIRequest -Method GET -ResourceUri $ResourceUri -UriFilter $PSBoundParameters -AllResults:$AllResults -NoCache:$NoCache

    }

    end {}

}
#EndRegion '.\Public\Pokemon\Get-PokePokemonEggGroup.ps1' 134
#Region '.\Public\Pokemon\Get-PokePokemonEncounter.ps1' -1

function Get-PokePokemonEncounter {
<#
    .SYNOPSIS
        Gets Pokemon location areas from PokeAPI

    .DESCRIPTION
        The Get-PokePokemonEncounter cmdlet gets Pokemon location areas from PokeAPI

        Pokemon Location Areas are areas where Pokemon can be found.

    .PARAMETER Id
        Defines id of the resource

    .PARAMETER Name
        Defines name of the resource

    .PARAMETER NoCache
        Bypasses the in-memory response cache and requests the resource from PokeAPI

        By default successful responses are cached for one hour

    .EXAMPLE
        Get-PokePokemonEncounter -Id 25

        Gets the Pokemon location area with the defined id

    .EXAMPLE
        Get-PokePokemonEncounter -Name pikachu

        Gets the Pokemon location area with the defined name

    .OUTPUTS
        System.Management.Automation.PSCustomObject

        Getting a resource by Id or Name returns the [ PokemonEncounterResponse[] ] schema from the PokeAPI OpenAPI spec

    .NOTES
        Endpoint : GET /pokemon/{id}/encounters
        Endpoint : GET /pokemon/{name}/encounters

    .LINK
        https://celerium.github.io/Celerium.PokeAPI/site/Pokemon/Get-PokePokemonEncounter.html
#>

    [CmdletBinding(DefaultParameterSetName = 'ById')]
    Param (
        [Parameter(Mandatory = $true, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true, ParameterSetName = 'ById')]
        [ValidateRange(1, [Int]::MaxValue)]
        [Int]$Id,

        [Parameter(Mandatory = $true, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true, ParameterSetName = 'ByName')]
        [ValidatePattern('^[A-Za-z0-9-]+$')]
        [string]$Name,

        [Parameter(Mandatory = $false)]
        [Switch]$NoCache
    )

    begin {}

    process {

        switch ($PSCmdlet.ParameterSetName) {
            'ById'   { $ResourceUri = "/pokemon/$Id/encounters" }
            'ByName' { $ResourceUri = "/pokemon/$($Name.ToLowerInvariant())/encounters" }
        }

        Write-Verbose "[ Get-PokePokemonEncounter ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        Set-Variable -Name 'Get_PokePokemonEncounter_Parameters' -Value $PSBoundParameters -Scope Global -Force -Confirm:$false -WhatIf:$false

        Invoke-PokeAPIRequest -Method GET -ResourceUri $ResourceUri -UriFilter $PSBoundParameters -NoCache:$NoCache

    }

    end {}

}
#EndRegion '.\Public\Pokemon\Get-PokePokemonEncounter.ps1' 79
#Region '.\Public\Pokemon\Get-PokePokemonForm.ps1' -1

function Get-PokePokemonForm {
<#
    .SYNOPSIS
        Gets Pokemon forms from PokeAPI

    .DESCRIPTION
        The Get-PokePokemonForm cmdlet gets Pokemon forms from PokeAPI

        Some Pokemon may appear in one of multiple, visually different forms. These differences are purely cosmetic. For variations within a Pokemon species, which do differ in more than just visuals, the Pokemon entity is used to represent such a variety.

    .PARAMETER Id
        Defines id of the resource

    .PARAMETER Name
        Defines name of the resource

    .PARAMETER Offset
        Defines the resource to start from when listing resources

        By default the list starts at the first resource

    .PARAMETER Limit
        Defines the amount of resources to return with each page

        By default only 20 resources are returned

    .PARAMETER AllResults
        Returns all resources from an endpoint by following each next page link

        If the Limit parameter is not defined then 100 resources are requested per page

    .PARAMETER Query
        Defines a case-insensitive search applied to the name of the resources

        This is only available on a self-hosted PokeAPI and is not supported by pokeapi.co

    .PARAMETER NoCache
        Bypasses the in-memory response cache and requests the resource from PokeAPI

        By default successful responses are cached for one hour

    .EXAMPLE
        Get-PokePokemonForm

        Gets the first 20 Pokemon forms

    .EXAMPLE
        Get-PokePokemonForm -Offset 20 -Limit 100

        Gets the next 100 Pokemon forms after skipping the first 20

    .EXAMPLE
        Get-PokePokemonForm -AllResults

        Gets all of the Pokemon forms using 100 resources per page

    .EXAMPLE
        Get-PokePokemonForm -Id 1

        Gets the Pokemon form with the defined id

    .EXAMPLE
        Get-PokePokemonForm -Name bulbasaur

        Gets the Pokemon form with the defined name

    .OUTPUTS
        System.Management.Automation.PSCustomObject

        Getting a resource by Id or Name returns the [ PokemonFormDetail ] schema from the PokeAPI OpenAPI spec

        Listing resources returns the [ PaginatedPokemonFormSummaryList ] schema from the PokeAPI OpenAPI spec

    .NOTES
        Endpoint : GET /pokemon-form
        Endpoint : GET /pokemon-form/{id}
        Endpoint : GET /pokemon-form/{name}

    .LINK
        https://celerium.github.io/Celerium.PokeAPI/site/Pokemon/Get-PokePokemonForm.html
#>

    [CmdletBinding(DefaultParameterSetName = 'ByAll')]
    Param (
        [Parameter(Mandatory = $true, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true, ParameterSetName = 'ById')]
        [ValidateRange(1, [Int]::MaxValue)]
        [Int]$Id,

        [Parameter(Mandatory = $true, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true, ParameterSetName = 'ByName')]
        [ValidatePattern('^[A-Za-z0-9-]+$')]
        [string]$Name,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateRange(0, [Int]::MaxValue)]
        [Int]$Offset,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateRange(1, [Int]::MaxValue)]
        [Int]$Limit,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [Alias('AllPages')]
        [Switch]$AllResults,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateNotNullOrEmpty()]
        [string]$Query,

        [Parameter(Mandatory = $false)]
        [Switch]$NoCache
    )

    begin {}

    process {

        switch ($PSCmdlet.ParameterSetName) {
            'ByAll'  { $ResourceUri = '/pokemon-form' }
            'ById'   { $ResourceUri = "/pokemon-form/$Id" }
            'ByName' { $ResourceUri = "/pokemon-form/$($Name.ToLowerInvariant())" }
        }

        Write-Verbose "[ Get-PokePokemonForm ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        Set-Variable -Name 'Get_PokePokemonForm_Parameters' -Value $PSBoundParameters -Scope Global -Force -Confirm:$false -WhatIf:$false

        Invoke-PokeAPIRequest -Method GET -ResourceUri $ResourceUri -UriFilter $PSBoundParameters -AllResults:$AllResults -NoCache:$NoCache

    }

    end {}

}
#EndRegion '.\Public\Pokemon\Get-PokePokemonForm.ps1' 134
#Region '.\Public\Pokemon\Get-PokePokemonGender.ps1' -1

function Get-PokePokemonGender {
<#
    .SYNOPSIS
        Gets genders from PokeAPI

    .DESCRIPTION
        The Get-PokePokemonGender cmdlet gets genders from PokeAPI

        Genders were introduced in Generation II for the purposes of breeding Pokemon but can also result in visual differences or differences in move sets.

    .PARAMETER Id
        Defines id of the resource

    .PARAMETER Name
        Defines name of the resource

    .PARAMETER Offset
        Defines the resource to start from when listing resources

        By default the list starts at the first resource

    .PARAMETER Limit
        Defines the amount of resources to return with each page

        By default only 20 resources are returned

    .PARAMETER AllResults
        Returns all resources from an endpoint by following each next page link

        If the Limit parameter is not defined then 100 resources are requested per page

    .PARAMETER Query
        Defines a case-insensitive search applied to the name of the resources

        This is only available on a self-hosted PokeAPI and is not supported by pokeapi.co

    .PARAMETER NoCache
        Bypasses the in-memory response cache and requests the resource from PokeAPI

        By default successful responses are cached for one hour

    .EXAMPLE
        Get-PokePokemonGender

        Gets the first 20 genders

    .EXAMPLE
        Get-PokePokemonGender -Offset 20 -Limit 100

        Gets the next 100 genders after skipping the first 20

    .EXAMPLE
        Get-PokePokemonGender -AllResults

        Gets all of the genders using 100 resources per page

    .EXAMPLE
        Get-PokePokemonGender -Id 1

        Gets the gender with the defined id

    .EXAMPLE
        Get-PokePokemonGender -Name female

        Gets the gender with the defined name

    .OUTPUTS
        System.Management.Automation.PSCustomObject

        Getting a resource by Id or Name returns the [ GenderDetail ] schema from the PokeAPI OpenAPI spec

        Listing resources returns the [ PaginatedGenderSummaryList ] schema from the PokeAPI OpenAPI spec

    .NOTES
        Endpoint : GET /gender
        Endpoint : GET /gender/{id}
        Endpoint : GET /gender/{name}

    .LINK
        https://celerium.github.io/Celerium.PokeAPI/site/Pokemon/Get-PokePokemonGender.html
#>

    [CmdletBinding(DefaultParameterSetName = 'ByAll')]
    Param (
        [Parameter(Mandatory = $true, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true, ParameterSetName = 'ById')]
        [ValidateRange(1, [Int]::MaxValue)]
        [Int]$Id,

        [Parameter(Mandatory = $true, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true, ParameterSetName = 'ByName')]
        [ValidatePattern('^[A-Za-z0-9-]+$')]
        [string]$Name,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateRange(0, [Int]::MaxValue)]
        [Int]$Offset,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateRange(1, [Int]::MaxValue)]
        [Int]$Limit,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [Alias('AllPages')]
        [Switch]$AllResults,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateNotNullOrEmpty()]
        [string]$Query,

        [Parameter(Mandatory = $false)]
        [Switch]$NoCache
    )

    begin {}

    process {

        switch ($PSCmdlet.ParameterSetName) {
            'ByAll'  { $ResourceUri = '/gender' }
            'ById'   { $ResourceUri = "/gender/$Id" }
            'ByName' { $ResourceUri = "/gender/$($Name.ToLowerInvariant())" }
        }

        Write-Verbose "[ Get-PokePokemonGender ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        Set-Variable -Name 'Get_PokePokemonGender_Parameters' -Value $PSBoundParameters -Scope Global -Force -Confirm:$false -WhatIf:$false

        Invoke-PokeAPIRequest -Method GET -ResourceUri $ResourceUri -UriFilter $PSBoundParameters -AllResults:$AllResults -NoCache:$NoCache

    }

    end {}

}
#EndRegion '.\Public\Pokemon\Get-PokePokemonGender.ps1' 134
#Region '.\Public\Pokemon\Get-PokePokemonGrowthRate.ps1' -1

function Get-PokePokemonGrowthRate {
<#
    .SYNOPSIS
        Gets growth rates from PokeAPI

    .DESCRIPTION
        The Get-PokePokemonGrowthRate cmdlet gets growth rates from PokeAPI

        Growth rates are the speed with which Pokemon gain levels through experience.

    .PARAMETER Id
        Defines id of the resource

    .PARAMETER Name
        Defines name of the resource

    .PARAMETER Offset
        Defines the resource to start from when listing resources

        By default the list starts at the first resource

    .PARAMETER Limit
        Defines the amount of resources to return with each page

        By default only 20 resources are returned

    .PARAMETER AllResults
        Returns all resources from an endpoint by following each next page link

        If the Limit parameter is not defined then 100 resources are requested per page

    .PARAMETER Query
        Defines a case-insensitive search applied to the name of the resources

        This is only available on a self-hosted PokeAPI and is not supported by pokeapi.co

    .PARAMETER NoCache
        Bypasses the in-memory response cache and requests the resource from PokeAPI

        By default successful responses are cached for one hour

    .EXAMPLE
        Get-PokePokemonGrowthRate

        Gets the first 20 growth rates

    .EXAMPLE
        Get-PokePokemonGrowthRate -Offset 20 -Limit 100

        Gets the next 100 growth rates after skipping the first 20

    .EXAMPLE
        Get-PokePokemonGrowthRate -AllResults

        Gets all of the growth rates using 100 resources per page

    .EXAMPLE
        Get-PokePokemonGrowthRate -Id 1

        Gets the growth rate with the defined id

    .EXAMPLE
        Get-PokePokemonGrowthRate -Name slow

        Gets the growth rate with the defined name

    .OUTPUTS
        System.Management.Automation.PSCustomObject

        Getting a resource by Id or Name returns the [ GrowthRateDetail ] schema from the PokeAPI OpenAPI spec

        Listing resources returns the [ PaginatedGrowthRateSummaryList ] schema from the PokeAPI OpenAPI spec

    .NOTES
        Endpoint : GET /growth-rate
        Endpoint : GET /growth-rate/{id}
        Endpoint : GET /growth-rate/{name}

    .LINK
        https://celerium.github.io/Celerium.PokeAPI/site/Pokemon/Get-PokePokemonGrowthRate.html
#>

    [CmdletBinding(DefaultParameterSetName = 'ByAll')]
    Param (
        [Parameter(Mandatory = $true, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true, ParameterSetName = 'ById')]
        [ValidateRange(1, [Int]::MaxValue)]
        [Int]$Id,

        [Parameter(Mandatory = $true, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true, ParameterSetName = 'ByName')]
        [ValidatePattern('^[A-Za-z0-9-]+$')]
        [string]$Name,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateRange(0, [Int]::MaxValue)]
        [Int]$Offset,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateRange(1, [Int]::MaxValue)]
        [Int]$Limit,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [Alias('AllPages')]
        [Switch]$AllResults,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateNotNullOrEmpty()]
        [string]$Query,

        [Parameter(Mandatory = $false)]
        [Switch]$NoCache
    )

    begin {}

    process {

        switch ($PSCmdlet.ParameterSetName) {
            'ByAll'  { $ResourceUri = '/growth-rate' }
            'ById'   { $ResourceUri = "/growth-rate/$Id" }
            'ByName' { $ResourceUri = "/growth-rate/$($Name.ToLowerInvariant())" }
        }

        Write-Verbose "[ Get-PokePokemonGrowthRate ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        Set-Variable -Name 'Get_PokePokemonGrowthRate_Parameters' -Value $PSBoundParameters -Scope Global -Force -Confirm:$false -WhatIf:$false

        Invoke-PokeAPIRequest -Method GET -ResourceUri $ResourceUri -UriFilter $PSBoundParameters -AllResults:$AllResults -NoCache:$NoCache

    }

    end {}

}
#EndRegion '.\Public\Pokemon\Get-PokePokemonGrowthRate.ps1' 134
#Region '.\Public\Pokemon\Get-PokePokemonHabitat.ps1' -1

function Get-PokePokemonHabitat {
<#
    .SYNOPSIS
        Gets Pokemon habitats from PokeAPI

    .DESCRIPTION
        The Get-PokePokemonHabitat cmdlet gets Pokemon habitats from PokeAPI

        Habitats are generally different terrain Pokemon can be found in but can also be areas designated for rare or legendary Pokemon.

    .PARAMETER Id
        Defines id of the resource

    .PARAMETER Name
        Defines name of the resource

    .PARAMETER Offset
        Defines the resource to start from when listing resources

        By default the list starts at the first resource

    .PARAMETER Limit
        Defines the amount of resources to return with each page

        By default only 20 resources are returned

    .PARAMETER AllResults
        Returns all resources from an endpoint by following each next page link

        If the Limit parameter is not defined then 100 resources are requested per page

    .PARAMETER Query
        Defines a case-insensitive search applied to the name of the resources

        This is only available on a self-hosted PokeAPI and is not supported by pokeapi.co

    .PARAMETER NoCache
        Bypasses the in-memory response cache and requests the resource from PokeAPI

        By default successful responses are cached for one hour

    .EXAMPLE
        Get-PokePokemonHabitat

        Gets the first 20 Pokemon habitats

    .EXAMPLE
        Get-PokePokemonHabitat -Offset 20 -Limit 100

        Gets the next 100 Pokemon habitats after skipping the first 20

    .EXAMPLE
        Get-PokePokemonHabitat -AllResults

        Gets all of the Pokemon habitats using 100 resources per page

    .EXAMPLE
        Get-PokePokemonHabitat -Id 1

        Gets the Pokemon habitat with the defined id

    .EXAMPLE
        Get-PokePokemonHabitat -Name cave

        Gets the Pokemon habitat with the defined name

    .OUTPUTS
        System.Management.Automation.PSCustomObject

        Getting a resource by Id or Name returns the [ PokemonHabitatDetail ] schema from the PokeAPI OpenAPI spec

        Listing resources returns the [ PaginatedPokemonHabitatSummaryList ] schema from the PokeAPI OpenAPI spec

    .NOTES
        Endpoint : GET /pokemon-habitat
        Endpoint : GET /pokemon-habitat/{id}
        Endpoint : GET /pokemon-habitat/{name}

    .LINK
        https://celerium.github.io/Celerium.PokeAPI/site/Pokemon/Get-PokePokemonHabitat.html
#>

    [CmdletBinding(DefaultParameterSetName = 'ByAll')]
    Param (
        [Parameter(Mandatory = $true, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true, ParameterSetName = 'ById')]
        [ValidateRange(1, [Int]::MaxValue)]
        [Int]$Id,

        [Parameter(Mandatory = $true, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true, ParameterSetName = 'ByName')]
        [ValidatePattern('^[A-Za-z0-9-]+$')]
        [string]$Name,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateRange(0, [Int]::MaxValue)]
        [Int]$Offset,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateRange(1, [Int]::MaxValue)]
        [Int]$Limit,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [Alias('AllPages')]
        [Switch]$AllResults,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateNotNullOrEmpty()]
        [string]$Query,

        [Parameter(Mandatory = $false)]
        [Switch]$NoCache
    )

    begin {}

    process {

        switch ($PSCmdlet.ParameterSetName) {
            'ByAll'  { $ResourceUri = '/pokemon-habitat' }
            'ById'   { $ResourceUri = "/pokemon-habitat/$Id" }
            'ByName' { $ResourceUri = "/pokemon-habitat/$($Name.ToLowerInvariant())" }
        }

        Write-Verbose "[ Get-PokePokemonHabitat ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        Set-Variable -Name 'Get_PokePokemonHabitat_Parameters' -Value $PSBoundParameters -Scope Global -Force -Confirm:$false -WhatIf:$false

        Invoke-PokeAPIRequest -Method GET -ResourceUri $ResourceUri -UriFilter $PSBoundParameters -AllResults:$AllResults -NoCache:$NoCache

    }

    end {}

}
#EndRegion '.\Public\Pokemon\Get-PokePokemonHabitat.ps1' 134
#Region '.\Public\Pokemon\Get-PokePokemonNature.ps1' -1

function Get-PokePokemonNature {
<#
    .SYNOPSIS
        Gets natures from PokeAPI

    .DESCRIPTION
        The Get-PokePokemonNature cmdlet gets natures from PokeAPI

        Natures influence how a Pokemon stats grow.

    .PARAMETER Id
        Defines id of the resource

    .PARAMETER Name
        Defines name of the resource

    .PARAMETER Offset
        Defines the resource to start from when listing resources

        By default the list starts at the first resource

    .PARAMETER Limit
        Defines the amount of resources to return with each page

        By default only 20 resources are returned

    .PARAMETER AllResults
        Returns all resources from an endpoint by following each next page link

        If the Limit parameter is not defined then 100 resources are requested per page

    .PARAMETER Query
        Defines a case-insensitive search applied to the name of the resources

        This is only available on a self-hosted PokeAPI and is not supported by pokeapi.co

    .PARAMETER NoCache
        Bypasses the in-memory response cache and requests the resource from PokeAPI

        By default successful responses are cached for one hour

    .EXAMPLE
        Get-PokePokemonNature

        Gets the first 20 natures

    .EXAMPLE
        Get-PokePokemonNature -Offset 20 -Limit 100

        Gets the next 100 natures after skipping the first 20

    .EXAMPLE
        Get-PokePokemonNature -AllResults

        Gets all of the natures using 100 resources per page

    .EXAMPLE
        Get-PokePokemonNature -Id 1

        Gets the nature with the defined id

    .EXAMPLE
        Get-PokePokemonNature -Name hardy

        Gets the nature with the defined name

    .OUTPUTS
        System.Management.Automation.PSCustomObject

        Getting a resource by Id or Name returns the [ NatureDetail ] schema from the PokeAPI OpenAPI spec

        Listing resources returns the [ PaginatedNatureSummaryList ] schema from the PokeAPI OpenAPI spec

    .NOTES
        Endpoint : GET /nature
        Endpoint : GET /nature/{id}
        Endpoint : GET /nature/{name}

    .LINK
        https://celerium.github.io/Celerium.PokeAPI/site/Pokemon/Get-PokePokemonNature.html
#>

    [CmdletBinding(DefaultParameterSetName = 'ByAll')]
    Param (
        [Parameter(Mandatory = $true, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true, ParameterSetName = 'ById')]
        [ValidateRange(1, [Int]::MaxValue)]
        [Int]$Id,

        [Parameter(Mandatory = $true, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true, ParameterSetName = 'ByName')]
        [ValidatePattern('^[A-Za-z0-9-]+$')]
        [string]$Name,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateRange(0, [Int]::MaxValue)]
        [Int]$Offset,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateRange(1, [Int]::MaxValue)]
        [Int]$Limit,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [Alias('AllPages')]
        [Switch]$AllResults,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateNotNullOrEmpty()]
        [string]$Query,

        [Parameter(Mandatory = $false)]
        [Switch]$NoCache
    )

    begin {}

    process {

        switch ($PSCmdlet.ParameterSetName) {
            'ByAll'  { $ResourceUri = '/nature' }
            'ById'   { $ResourceUri = "/nature/$Id" }
            'ByName' { $ResourceUri = "/nature/$($Name.ToLowerInvariant())" }
        }

        Write-Verbose "[ Get-PokePokemonNature ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        Set-Variable -Name 'Get_PokePokemonNature_Parameters' -Value $PSBoundParameters -Scope Global -Force -Confirm:$false -WhatIf:$false

        Invoke-PokeAPIRequest -Method GET -ResourceUri $ResourceUri -UriFilter $PSBoundParameters -AllResults:$AllResults -NoCache:$NoCache

    }

    end {}

}
#EndRegion '.\Public\Pokemon\Get-PokePokemonNature.ps1' 134
#Region '.\Public\Pokemon\Get-PokePokemonPokeathlonStat.ps1' -1

function Get-PokePokemonPokeathlonStat {
<#
    .SYNOPSIS
        Gets Pokeathlon stats from PokeAPI

    .DESCRIPTION
        The Get-PokePokemonPokeathlonStat cmdlet gets Pokeathlon stats from PokeAPI

        Pokeathlon Stats are different attributes of a Pokemon performance in Pokeathlon. In Pokeathlon, competitions happen on different courses; one for each of the different Pokeathlon stats.

    .PARAMETER Id
        Defines id of the resource

    .PARAMETER Name
        Defines name of the resource

    .PARAMETER Offset
        Defines the resource to start from when listing resources

        By default the list starts at the first resource

    .PARAMETER Limit
        Defines the amount of resources to return with each page

        By default only 20 resources are returned

    .PARAMETER AllResults
        Returns all resources from an endpoint by following each next page link

        If the Limit parameter is not defined then 100 resources are requested per page

    .PARAMETER Query
        Defines a case-insensitive search applied to the name of the resources

        This is only available on a self-hosted PokeAPI and is not supported by pokeapi.co

    .PARAMETER NoCache
        Bypasses the in-memory response cache and requests the resource from PokeAPI

        By default successful responses are cached for one hour

    .EXAMPLE
        Get-PokePokemonPokeathlonStat

        Gets the first 20 Pokeathlon stats

    .EXAMPLE
        Get-PokePokemonPokeathlonStat -Offset 20 -Limit 100

        Gets the next 100 Pokeathlon stats after skipping the first 20

    .EXAMPLE
        Get-PokePokemonPokeathlonStat -AllResults

        Gets all of the Pokeathlon stats using 100 resources per page

    .EXAMPLE
        Get-PokePokemonPokeathlonStat -Id 1

        Gets the Pokeathlon stat with the defined id

    .EXAMPLE
        Get-PokePokemonPokeathlonStat -Name speed

        Gets the Pokeathlon stat with the defined name

    .OUTPUTS
        System.Management.Automation.PSCustomObject

        Getting a resource by Id or Name returns the [ PokeathlonStatDetail ] schema from the PokeAPI OpenAPI spec

        Listing resources returns the [ PaginatedPokeathlonStatSummaryList ] schema from the PokeAPI OpenAPI spec

    .NOTES
        Endpoint : GET /pokeathlon-stat
        Endpoint : GET /pokeathlon-stat/{id}
        Endpoint : GET /pokeathlon-stat/{name}

    .LINK
        https://celerium.github.io/Celerium.PokeAPI/site/Pokemon/Get-PokePokemonPokeathlonStat.html
#>

    [CmdletBinding(DefaultParameterSetName = 'ByAll')]
    Param (
        [Parameter(Mandatory = $true, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true, ParameterSetName = 'ById')]
        [ValidateRange(1, [Int]::MaxValue)]
        [Int]$Id,

        [Parameter(Mandatory = $true, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true, ParameterSetName = 'ByName')]
        [ValidatePattern('^[A-Za-z0-9-]+$')]
        [string]$Name,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateRange(0, [Int]::MaxValue)]
        [Int]$Offset,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateRange(1, [Int]::MaxValue)]
        [Int]$Limit,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [Alias('AllPages')]
        [Switch]$AllResults,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateNotNullOrEmpty()]
        [string]$Query,

        [Parameter(Mandatory = $false)]
        [Switch]$NoCache
    )

    begin {}

    process {

        switch ($PSCmdlet.ParameterSetName) {
            'ByAll'  { $ResourceUri = '/pokeathlon-stat' }
            'ById'   { $ResourceUri = "/pokeathlon-stat/$Id" }
            'ByName' { $ResourceUri = "/pokeathlon-stat/$($Name.ToLowerInvariant())" }
        }

        Write-Verbose "[ Get-PokePokemonPokeathlonStat ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        Set-Variable -Name 'Get_PokePokemonPokeathlonStat_Parameters' -Value $PSBoundParameters -Scope Global -Force -Confirm:$false -WhatIf:$false

        Invoke-PokeAPIRequest -Method GET -ResourceUri $ResourceUri -UriFilter $PSBoundParameters -AllResults:$AllResults -NoCache:$NoCache

    }

    end {}

}
#EndRegion '.\Public\Pokemon\Get-PokePokemonPokeathlonStat.ps1' 134
#Region '.\Public\Pokemon\Get-PokePokemonShape.ps1' -1

function Get-PokePokemonShape {
<#
    .SYNOPSIS
        Gets Pokemon shapes from PokeAPI

    .DESCRIPTION
        The Get-PokePokemonShape cmdlet gets Pokemon shapes from PokeAPI

        Shapes used for sorting Pokemon in a Pokedex.

    .PARAMETER Id
        Defines id of the resource

    .PARAMETER Name
        Defines name of the resource

    .PARAMETER Offset
        Defines the resource to start from when listing resources

        By default the list starts at the first resource

    .PARAMETER Limit
        Defines the amount of resources to return with each page

        By default only 20 resources are returned

    .PARAMETER AllResults
        Returns all resources from an endpoint by following each next page link

        If the Limit parameter is not defined then 100 resources are requested per page

    .PARAMETER Query
        Defines a case-insensitive search applied to the name of the resources

        This is only available on a self-hosted PokeAPI and is not supported by pokeapi.co

    .PARAMETER NoCache
        Bypasses the in-memory response cache and requests the resource from PokeAPI

        By default successful responses are cached for one hour

    .EXAMPLE
        Get-PokePokemonShape

        Gets the first 20 Pokemon shapes

    .EXAMPLE
        Get-PokePokemonShape -Offset 20 -Limit 100

        Gets the next 100 Pokemon shapes after skipping the first 20

    .EXAMPLE
        Get-PokePokemonShape -AllResults

        Gets all of the Pokemon shapes using 100 resources per page

    .EXAMPLE
        Get-PokePokemonShape -Id 1

        Gets the Pokemon shape with the defined id

    .EXAMPLE
        Get-PokePokemonShape -Name ball

        Gets the Pokemon shape with the defined name

    .OUTPUTS
        System.Management.Automation.PSCustomObject

        Getting a resource by Id or Name returns the [ PokemonShapeDetail ] schema from the PokeAPI OpenAPI spec

        Listing resources returns the [ PaginatedPokemonShapeSummaryList ] schema from the PokeAPI OpenAPI spec

    .NOTES
        Endpoint : GET /pokemon-shape
        Endpoint : GET /pokemon-shape/{id}
        Endpoint : GET /pokemon-shape/{name}

    .LINK
        https://celerium.github.io/Celerium.PokeAPI/site/Pokemon/Get-PokePokemonShape.html
#>

    [CmdletBinding(DefaultParameterSetName = 'ByAll')]
    Param (
        [Parameter(Mandatory = $true, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true, ParameterSetName = 'ById')]
        [ValidateRange(1, [Int]::MaxValue)]
        [Int]$Id,

        [Parameter(Mandatory = $true, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true, ParameterSetName = 'ByName')]
        [ValidatePattern('^[A-Za-z0-9-]+$')]
        [string]$Name,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateRange(0, [Int]::MaxValue)]
        [Int]$Offset,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateRange(1, [Int]::MaxValue)]
        [Int]$Limit,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [Alias('AllPages')]
        [Switch]$AllResults,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateNotNullOrEmpty()]
        [string]$Query,

        [Parameter(Mandatory = $false)]
        [Switch]$NoCache
    )

    begin {}

    process {

        switch ($PSCmdlet.ParameterSetName) {
            'ByAll'  { $ResourceUri = '/pokemon-shape' }
            'ById'   { $ResourceUri = "/pokemon-shape/$Id" }
            'ByName' { $ResourceUri = "/pokemon-shape/$($Name.ToLowerInvariant())" }
        }

        Write-Verbose "[ Get-PokePokemonShape ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        Set-Variable -Name 'Get_PokePokemonShape_Parameters' -Value $PSBoundParameters -Scope Global -Force -Confirm:$false -WhatIf:$false

        Invoke-PokeAPIRequest -Method GET -ResourceUri $ResourceUri -UriFilter $PSBoundParameters -AllResults:$AllResults -NoCache:$NoCache

    }

    end {}

}
#EndRegion '.\Public\Pokemon\Get-PokePokemonShape.ps1' 134
#Region '.\Public\Pokemon\Get-PokePokemonSpecies.ps1' -1

function Get-PokePokemonSpecies {
<#
    .SYNOPSIS
        Gets Pokemon species from PokeAPI

    .DESCRIPTION
        The Get-PokePokemonSpecies cmdlet gets Pokemon species from PokeAPI

        A Pokemon Species forms the basis for at least one Pokemon. Attributes of a Pokemon species are shared across all varieties of Pokemon within the species. A good example is Wormadam; Wormadam is the species which can be found in three different varieties, Wormadam-Plant, Wormadam-Sandy and Wormadam-Trash.

    .PARAMETER Id
        Defines id of the resource

    .PARAMETER Name
        Defines name of the resource

    .PARAMETER Offset
        Defines the resource to start from when listing resources

        By default the list starts at the first resource

    .PARAMETER Limit
        Defines the amount of resources to return with each page

        By default only 20 resources are returned

    .PARAMETER AllResults
        Returns all resources from an endpoint by following each next page link

        If the Limit parameter is not defined then 100 resources are requested per page

    .PARAMETER Query
        Defines a case-insensitive search applied to the name of the resources

        This is only available on a self-hosted PokeAPI and is not supported by pokeapi.co

    .PARAMETER NoCache
        Bypasses the in-memory response cache and requests the resource from PokeAPI

        By default successful responses are cached for one hour

    .EXAMPLE
        Get-PokePokemonSpecies

        Gets the first 20 Pokemon species

    .EXAMPLE
        Get-PokePokemonSpecies -Offset 20 -Limit 100

        Gets the next 100 Pokemon species after skipping the first 20

    .EXAMPLE
        Get-PokePokemonSpecies -AllResults

        Gets all of the Pokemon species using 100 resources per page

    .EXAMPLE
        Get-PokePokemonSpecies -Id 1

        Gets the Pokemon species with the defined id

    .EXAMPLE
        Get-PokePokemonSpecies -Name wormadam

        Gets the Pokemon species with the defined name

    .OUTPUTS
        System.Management.Automation.PSCustomObject

        Getting a resource by Id or Name returns the [ PokemonSpeciesDetail ] schema from the PokeAPI OpenAPI spec

        Listing resources returns the [ PaginatedPokemonSpeciesSummaryList ] schema from the PokeAPI OpenAPI spec

    .NOTES
        Endpoint : GET /pokemon-species
        Endpoint : GET /pokemon-species/{id}
        Endpoint : GET /pokemon-species/{name}

    .LINK
        https://celerium.github.io/Celerium.PokeAPI/site/Pokemon/Get-PokePokemonSpecies.html
#>

    [CmdletBinding(DefaultParameterSetName = 'ByAll')]
    Param (
        [Parameter(Mandatory = $true, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true, ParameterSetName = 'ById')]
        [ValidateRange(1, [Int]::MaxValue)]
        [Int]$Id,

        [Parameter(Mandatory = $true, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true, ParameterSetName = 'ByName')]
        [ValidatePattern('^[A-Za-z0-9-]+$')]
        [string]$Name,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateRange(0, [Int]::MaxValue)]
        [Int]$Offset,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateRange(1, [Int]::MaxValue)]
        [Int]$Limit,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [Alias('AllPages')]
        [Switch]$AllResults,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateNotNullOrEmpty()]
        [string]$Query,

        [Parameter(Mandatory = $false)]
        [Switch]$NoCache
    )

    begin {}

    process {

        switch ($PSCmdlet.ParameterSetName) {
            'ByAll'  { $ResourceUri = '/pokemon-species' }
            'ById'   { $ResourceUri = "/pokemon-species/$Id" }
            'ByName' { $ResourceUri = "/pokemon-species/$($Name.ToLowerInvariant())" }
        }

        Write-Verbose "[ Get-PokePokemonSpecies ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        Set-Variable -Name 'Get_PokePokemonSpecies_Parameters' -Value $PSBoundParameters -Scope Global -Force -Confirm:$false -WhatIf:$false

        Invoke-PokeAPIRequest -Method GET -ResourceUri $ResourceUri -UriFilter $PSBoundParameters -AllResults:$AllResults -NoCache:$NoCache

    }

    end {}

}
#EndRegion '.\Public\Pokemon\Get-PokePokemonSpecies.ps1' 134
#Region '.\Public\Pokemon\Get-PokePokemonStat.ps1' -1

function Get-PokePokemonStat {
<#
    .SYNOPSIS
        Gets Pokemon stats from PokeAPI

    .DESCRIPTION
        The Get-PokePokemonStat cmdlet gets Pokemon stats from PokeAPI

        Stats determine certain aspects of battles. Each Pokemon has a value for each stat which grows as they gain levels and can be altered momentarily by effects in battles.

    .PARAMETER Id
        Defines id of the resource

    .PARAMETER Name
        Defines name of the resource

    .PARAMETER Offset
        Defines the resource to start from when listing resources

        By default the list starts at the first resource

    .PARAMETER Limit
        Defines the amount of resources to return with each page

        By default only 20 resources are returned

    .PARAMETER AllResults
        Returns all resources from an endpoint by following each next page link

        If the Limit parameter is not defined then 100 resources are requested per page

    .PARAMETER Query
        Defines a case-insensitive search applied to the name of the resources

        This is only available on a self-hosted PokeAPI and is not supported by pokeapi.co

    .PARAMETER NoCache
        Bypasses the in-memory response cache and requests the resource from PokeAPI

        By default successful responses are cached for one hour

    .EXAMPLE
        Get-PokePokemonStat

        Gets the first 20 Pokemon stats

    .EXAMPLE
        Get-PokePokemonStat -Offset 20 -Limit 100

        Gets the next 100 Pokemon stats after skipping the first 20

    .EXAMPLE
        Get-PokePokemonStat -AllResults

        Gets all of the Pokemon stats using 100 resources per page

    .EXAMPLE
        Get-PokePokemonStat -Id 1

        Gets the Pokemon stat with the defined id

    .EXAMPLE
        Get-PokePokemonStat -Name hp

        Gets the Pokemon stat with the defined name

    .OUTPUTS
        System.Management.Automation.PSCustomObject

        Getting a resource by Id or Name returns the [ StatDetail ] schema from the PokeAPI OpenAPI spec

        Listing resources returns the [ PaginatedStatSummaryList ] schema from the PokeAPI OpenAPI spec

    .NOTES
        Endpoint : GET /stat
        Endpoint : GET /stat/{id}
        Endpoint : GET /stat/{name}

    .LINK
        https://celerium.github.io/Celerium.PokeAPI/site/Pokemon/Get-PokePokemonStat.html
#>

    [CmdletBinding(DefaultParameterSetName = 'ByAll')]
    Param (
        [Parameter(Mandatory = $true, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true, ParameterSetName = 'ById')]
        [ValidateRange(1, [Int]::MaxValue)]
        [Int]$Id,

        [Parameter(Mandatory = $true, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true, ParameterSetName = 'ByName')]
        [ValidatePattern('^[A-Za-z0-9-]+$')]
        [string]$Name,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateRange(0, [Int]::MaxValue)]
        [Int]$Offset,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateRange(1, [Int]::MaxValue)]
        [Int]$Limit,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [Alias('AllPages')]
        [Switch]$AllResults,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateNotNullOrEmpty()]
        [string]$Query,

        [Parameter(Mandatory = $false)]
        [Switch]$NoCache
    )

    begin {}

    process {

        switch ($PSCmdlet.ParameterSetName) {
            'ByAll'  { $ResourceUri = '/stat' }
            'ById'   { $ResourceUri = "/stat/$Id" }
            'ByName' { $ResourceUri = "/stat/$($Name.ToLowerInvariant())" }
        }

        Write-Verbose "[ Get-PokePokemonStat ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        Set-Variable -Name 'Get_PokePokemonStat_Parameters' -Value $PSBoundParameters -Scope Global -Force -Confirm:$false -WhatIf:$false

        Invoke-PokeAPIRequest -Method GET -ResourceUri $ResourceUri -UriFilter $PSBoundParameters -AllResults:$AllResults -NoCache:$NoCache

    }

    end {}

}
#EndRegion '.\Public\Pokemon\Get-PokePokemonStat.ps1' 134
#Region '.\Public\Pokemon\Get-PokePokemonType.ps1' -1

function Get-PokePokemonType {
<#
    .SYNOPSIS
        Gets Pokemon types from PokeAPI

    .DESCRIPTION
        The Get-PokePokemonType cmdlet gets Pokemon types from PokeAPI

        Types are properties for Pokemon and their moves. Each type has three properties: which types of Pokemon it is super effective against, which types of Pokemon it is not very effective against, and which types of Pokemon it is completely ineffective against.

    .PARAMETER Id
        Defines id of the resource

    .PARAMETER Name
        Defines name of the resource

    .PARAMETER Offset
        Defines the resource to start from when listing resources

        By default the list starts at the first resource

    .PARAMETER Limit
        Defines the amount of resources to return with each page

        By default only 20 resources are returned

    .PARAMETER AllResults
        Returns all resources from an endpoint by following each next page link

        If the Limit parameter is not defined then 100 resources are requested per page

    .PARAMETER Query
        Defines a case-insensitive search applied to the name of the resources

        This is only available on a self-hosted PokeAPI and is not supported by pokeapi.co

    .PARAMETER NoCache
        Bypasses the in-memory response cache and requests the resource from PokeAPI

        By default successful responses are cached for one hour

    .EXAMPLE
        Get-PokePokemonType

        Gets the first 20 Pokemon types

    .EXAMPLE
        Get-PokePokemonType -Offset 20 -Limit 100

        Gets the next 100 Pokemon types after skipping the first 20

    .EXAMPLE
        Get-PokePokemonType -AllResults

        Gets all of the Pokemon types using 100 resources per page

    .EXAMPLE
        Get-PokePokemonType -Id 1

        Gets the Pokemon type with the defined id

    .EXAMPLE
        Get-PokePokemonType -Name fire

        Gets the Pokemon type with the defined name

    .OUTPUTS
        System.Management.Automation.PSCustomObject

        Getting a resource by Id or Name returns the [ TypeDetail ] schema from the PokeAPI OpenAPI spec

        Listing resources returns the [ PaginatedTypeSummaryList ] schema from the PokeAPI OpenAPI spec

    .NOTES
        Endpoint : GET /type
        Endpoint : GET /type/{id}
        Endpoint : GET /type/{name}

    .LINK
        https://celerium.github.io/Celerium.PokeAPI/site/Pokemon/Get-PokePokemonType.html
#>

    [CmdletBinding(DefaultParameterSetName = 'ByAll')]
    Param (
        [Parameter(Mandatory = $true, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true, ParameterSetName = 'ById')]
        [ValidateRange(1, [Int]::MaxValue)]
        [Int]$Id,

        [Parameter(Mandatory = $true, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true, ParameterSetName = 'ByName')]
        [ValidatePattern('^[A-Za-z0-9-]+$')]
        [string]$Name,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateRange(0, [Int]::MaxValue)]
        [Int]$Offset,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateRange(1, [Int]::MaxValue)]
        [Int]$Limit,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [Alias('AllPages')]
        [Switch]$AllResults,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateNotNullOrEmpty()]
        [string]$Query,

        [Parameter(Mandatory = $false)]
        [Switch]$NoCache
    )

    begin {}

    process {

        switch ($PSCmdlet.ParameterSetName) {
            'ByAll'  { $ResourceUri = '/type' }
            'ById'   { $ResourceUri = "/type/$Id" }
            'ByName' { $ResourceUri = "/type/$($Name.ToLowerInvariant())" }
        }

        Write-Verbose "[ Get-PokePokemonType ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        Set-Variable -Name 'Get_PokePokemonType_Parameters' -Value $PSBoundParameters -Scope Global -Force -Confirm:$false -WhatIf:$false

        Invoke-PokeAPIRequest -Method GET -ResourceUri $ResourceUri -UriFilter $PSBoundParameters -AllResults:$AllResults -NoCache:$NoCache

    }

    end {}

}
#EndRegion '.\Public\Pokemon\Get-PokePokemonType.ps1' 134
#Region '.\Public\Utility\Get-PokeEndpoint.ps1' -1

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
#EndRegion '.\Public\Utility\Get-PokeEndpoint.ps1' 56
#Region '.\Public\Utility\Get-PokeLanguage.ps1' -1

function Get-PokeLanguage {
<#
    .SYNOPSIS
        Gets languages from PokeAPI

    .DESCRIPTION
        The Get-PokeLanguage cmdlet gets languages from PokeAPI

        Languages for translations of API resource information.

    .PARAMETER Id
        Defines id of the resource

    .PARAMETER Name
        Defines name of the resource

    .PARAMETER Offset
        Defines the resource to start from when listing resources

        By default the list starts at the first resource

    .PARAMETER Limit
        Defines the amount of resources to return with each page

        By default only 20 resources are returned

    .PARAMETER AllResults
        Returns all resources from an endpoint by following each next page link

        If the Limit parameter is not defined then 100 resources are requested per page

    .PARAMETER Query
        Defines a case-insensitive search applied to the name of the resources

        This is only available on a self-hosted PokeAPI and is not supported by pokeapi.co

    .PARAMETER NoCache
        Bypasses the in-memory response cache and requests the resource from PokeAPI

        By default successful responses are cached for one hour

    .EXAMPLE
        Get-PokeLanguage

        Gets the first 20 languages

    .EXAMPLE
        Get-PokeLanguage -Offset 20 -Limit 100

        Gets the next 100 languages after skipping the first 20

    .EXAMPLE
        Get-PokeLanguage -AllResults

        Gets all of the languages using 100 resources per page

    .EXAMPLE
        Get-PokeLanguage -Id 9

        Gets the language with the defined id

    .EXAMPLE
        Get-PokeLanguage -Name en

        Gets the language with the defined name

    .OUTPUTS
        System.Management.Automation.PSCustomObject

        Getting a resource by Id or Name returns the [ LanguageDetail ] schema from the PokeAPI OpenAPI spec

        Listing resources returns the [ PaginatedLanguageSummaryList ] schema from the PokeAPI OpenAPI spec

    .NOTES
        Endpoint : GET /language
        Endpoint : GET /language/{id}
        Endpoint : GET /language/{name}

    .LINK
        https://celerium.github.io/Celerium.PokeAPI/site/Utility/Get-PokeLanguage.html
#>

    [CmdletBinding(DefaultParameterSetName = 'ByAll')]
    Param (
        [Parameter(Mandatory = $true, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true, ParameterSetName = 'ById')]
        [ValidateRange(1, [Int]::MaxValue)]
        [Int]$Id,

        [Parameter(Mandatory = $true, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true, ParameterSetName = 'ByName')]
        [ValidatePattern('^[A-Za-z0-9-]+$')]
        [string]$Name,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateRange(0, [Int]::MaxValue)]
        [Int]$Offset,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateRange(1, [Int]::MaxValue)]
        [Int]$Limit,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [Alias('AllPages')]
        [Switch]$AllResults,

        [Parameter(Mandatory = $false, ParameterSetName = 'ByAll')]
        [ValidateNotNullOrEmpty()]
        [string]$Query,

        [Parameter(Mandatory = $false)]
        [Switch]$NoCache
    )

    begin {}

    process {

        switch ($PSCmdlet.ParameterSetName) {
            'ByAll'  { $ResourceUri = '/language' }
            'ById'   { $ResourceUri = "/language/$Id" }
            'ByName' { $ResourceUri = "/language/$($Name.ToLowerInvariant())" }
        }

        Write-Verbose "[ Get-PokeLanguage ] - Running the [ $($PSCmdlet.ParameterSetName) ] parameterSet"

        Set-Variable -Name 'Get_PokeLanguage_Parameters' -Value $PSBoundParameters -Scope Global -Force -Confirm:$false -WhatIf:$false

        Invoke-PokeAPIRequest -Method GET -ResourceUri $ResourceUri -UriFilter $PSBoundParameters -AllResults:$AllResults -NoCache:$NoCache

    }

    end {}

}
#EndRegion '.\Public\Utility\Get-PokeLanguage.ps1' 134
#Region '.\Public\Utility\Get-PokeMeta.ps1' -1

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
#EndRegion '.\Public\Utility\Get-PokeMeta.ps1' 51

