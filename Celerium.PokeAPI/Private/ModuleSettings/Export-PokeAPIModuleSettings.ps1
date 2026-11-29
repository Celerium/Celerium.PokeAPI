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
