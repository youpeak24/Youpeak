# Reads flutter/.env.web.local (see flutter/web.env.example) into a hashtable.
# Returns an empty table when the file does not exist. Values are never printed.
function Read-WebEnvFile {
    $path = Join-Path (Split-Path -Parent $PSScriptRoot) 'flutter/.env.web.local'
    $values = @{}
    if (-not (Test-Path -LiteralPath $path)) { return $values }
    foreach ($line in Get-Content -LiteralPath $path -Encoding UTF8) {
        if ($line -match '^\s*([A-Za-z_][A-Za-z0-9_]*)\s*=\s*(.*?)\s*$') {
            $values[$Matches[1]] = $Matches[2].Trim('"', "'")
        }
    }
    return $values
}
