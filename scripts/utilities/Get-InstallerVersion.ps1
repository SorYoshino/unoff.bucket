function Get-InstallerVersion {
    # Resolve release tags before passing the URL. Only the filename after #/ needs $version.
    param(
        [Parameter(Mandatory)]
        [string] $App,

        [Parameter(Mandatory)]
        [string] $UrlTemplate,

        [ValidateSet('FileVersion', 'ProductVersion')]
        [string[]] $VersionProperty = @('ProductVersion')
    )

    $download_url = $UrlTemplate.Split('#/', 2)[0]
    try {
        $download_path = cache_path $App 'unknown' $download_url
        $ProgressPreference = 'SilentlyContinue'
        Invoke-WebRequest -Uri $download_url -OutFile $download_path -ErrorAction Stop
        $version_info = [System.Diagnostics.FileVersionInfo]::GetVersionInfo($download_path)
        $parts = foreach ($property in $VersionProperty) {
            $value = $version_info.$property
            if ([string]::IsNullOrWhiteSpace($value)) {
                throw "Downloaded file has no $property."
            }
            $value
        }

        $version = $parts -join '-'
        $final_url = $UrlTemplate.Replace('$version', $version)
        $destination = cache_path $App $version $final_url
        Move-Item -LiteralPath $download_path -Destination $destination -Force -ErrorAction Stop
        return $version
    } catch {
        . "$PSScriptRoot\Write-CheckverWarning.ps1"
        Write-CheckverWarning -App $App -Url $download_url -ErrorRecord $_
    }
}
