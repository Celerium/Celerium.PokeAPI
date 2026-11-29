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
