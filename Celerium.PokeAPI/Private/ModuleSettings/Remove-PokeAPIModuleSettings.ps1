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
