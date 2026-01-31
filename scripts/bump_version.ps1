$json = Get-Content "$PSScriptRoot\..\version.json" | ConvertFrom-Json
$v = [version]$json.version
$newVer = "$($v.Major).$($v.Minor).$($v.Build + 1)"
$json.version = $newVer
$json.date = Get-Date -Format "yyyy-MM-dd"
$json | ConvertTo-Json | Set-Content "$PSScriptRoot\..\version.json" -Encoding UTF8
Write-Output $newVer
