param([string]$OutputDirectory = "$PSScriptRoot\..\storage\backups")
$resolved = [System.IO.Path]::GetFullPath($OutputDirectory)
$workspace = [System.IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..'))
if ($resolved -ne $workspace -and -not $resolved.StartsWith($workspace.TrimEnd('\','/') + [System.IO.Path]::DirectorySeparatorChar, [System.StringComparison]::OrdinalIgnoreCase)) { throw 'Backup target must remain inside the project workspace.' }
New-Item -ItemType Directory -Force -Path $resolved | Out-Null
$php = Join-Path (Split-Path (Split-Path $workspace -Parent) -Parent) 'php\php.exe'
& $php (Join-Path $PSScriptRoot 'backup.php') $resolved
if ($LASTEXITCODE -ne 0) { throw 'Database backup failed.' }

