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
