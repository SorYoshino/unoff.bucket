function Write-CheckverWarning {
    param(
        [Parameter(Mandatory)]
        [string] $App,

        [Parameter(Mandatory)]
        [uri] $Url,

        [Parameter(Mandatory)]
        [System.Management.Automation.ErrorRecord] $ErrorRecord
    )

    $response = $ErrorRecord.Exception.Response
    if ($null -eq $response) {
        $reason = ($ErrorRecord.Exception.Message -split '[\r\n]', 2)[0]
    } else {
        $status = $response.StatusCode
        $reason = '{0} returned HTTP {1} ({2})' -f $Url.Host, [int]$status, $status
        $body = $ErrorRecord.ErrorDetails.Message
        if ($body -match 'Suspected Malware\s*\|\s*Cloudflare') {
            $reason += ' - Cloudflare blocked the download (Suspected Malware).'
        } elseif (-not [string]::IsNullOrWhiteSpace($body)) {
            $body = ($body -split 'Cloudflare Ray ID:|Your IP:', 2)[0]
            $body = $body -replace '(?is)<(script|style)\b[^>]*>.*?</\1>|<[^>]+>', [Environment]::NewLine
            $reader = [IO.StringReader]::new([Net.WebUtility]::HtmlDecode($body))
            $first_line = $null
            while ($null -ne ($line = $reader.ReadLine())) {
                if ($line.Length -eq 0) { continue }
                $line = ($line -replace '[\s\p{Cc}]+', ' ').Trim()
                if ([string]::IsNullOrWhiteSpace($line) -or
                    $line -match '[{}]|^(?:var |function |window\.|document\.)') {
                    continue
                }
                if ([string]::IsNullOrWhiteSpace($first_line)) {
                    $first_line = $line
                    $reason += " - $line"
                } elseif ($line -ne $first_line) {
                    $reason += " / $line"
                    break
                }
            }
            $reader.Dispose()
        }
    }
    if ($reason.Length -gt 200) { $reason = $reason.Substring(0, 197) + '...' }
    Write-Warning ('{0}: {1}' -f $App, $reason)
}
