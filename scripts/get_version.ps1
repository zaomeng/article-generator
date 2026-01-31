$json = Get-Content "$PSScriptRoot\..\version.json" | ConvertFrom-Json
Write-Output $json.version
