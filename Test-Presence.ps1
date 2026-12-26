param([string]$Path = (Join-Path $PSScriptRoot 'compatibility/vcpresence.ini'))
$ErrorActionPreference = 'Stop'
$config = @{}
$section = ''
foreach ($line in Get-Content -LiteralPath $Path) {
    if ($line -match '^\s*(;|$)') { continue }
    if ($line -cmatch '^\[(\w+)\]$') { $section = $Matches[1]; continue }
    if ($line -cnotmatch '^(\w+)\s*=\s*(.*)$') { throw "Invalid line in $section" }
    $key = "$section.$($Matches[1])"
    $value = $Matches[2].Trim()
    if ($config.ContainsKey($key)) { throw "Duplicate $key" }
    if ($value -match 'money|amount|wallet|stash|bank|total|\$') { throw "Balance in $key" }
    $config.Add($key, $value)
}
foreach ($key in 'General.bEnabled','General.bElapsedTime','Show.bMission','Show.bCharacter','Show.bWanted') {
    if ($config[$key] -cne '1') { throw "$key must be enabled" }
}
if ($config['Show.bMoney'] -cne '0') { throw 'Disable balance display' }
$count = 0
foreach ($name in 'Jason','Lucia','') {
    foreach ($mission in $false,$true) {
        foreach ($level in 0,1,5) {
            $key = 'Text.sDetails'
            $expected = "Playing as $name"
            if (!$name) { $key += 'Anyone'; $expected = 'Exploring' }
            if ($mission) {
                $key += 'Mission'
                if ($name) { $expected += ' - On a mission' } else { $expected = 'On a mission' }
            }
            $details = $config[$key].Replace('{character}',[string]$config["Text.s$name"])
            $state = $config['Text.sState']
            $expectedState = 'Story Mode'
            if ($level) {
                $wanted = $config['Text.sWanted'].Replace('{level}',[string]$level)
                $state = $config['Text.sStateWanted'].Replace('{wanted}',$wanted)
                $expectedState = "Wanted level $level"
            }
            if ($details -cne $expected -or $state -cne $expectedState) { throw "Unexpected output for $key at level $level" }
            $count++
        }
    }
}
Write-Output "$count template fixtures passed"
