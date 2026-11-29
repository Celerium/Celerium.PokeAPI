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
