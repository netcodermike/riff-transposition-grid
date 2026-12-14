param([Parameter(Mandatory=$true, Position=0)][string] $InputPath)
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
function Read-Integer($Value, [string] $Label, [int] $Minimum, [int] $Maximum) {
    if (($Value -isnot [long] -and $Value -isnot [int]) -or $Value -lt $Minimum -or $Value -gt $Maximum) {
        throw "$Label must be a whole number from $Minimum to $Maximum"
    }
    return [int] $Value
}

function Invoke-Analysis($Payload) {
    if ($Payload.notes -isnot [array] -or $Payload.notes.Count -lt 1 -or $Payload.notes.Count -gt 256 -or
        $Payload.openStrings -isnot [array] -or $Payload.openStrings.Count -lt 2 -or $Payload.openStrings.Count -gt 9) {
        throw "Provide 1 to 256 melody notes and 2 to 9 open strings"
    }
    $shift = Read-Integer $Payload.semitones 'semitones' -24 24
    $maxFret = Read-Integer $Payload.maxFret 'maxFret' 0 30
    $stringChangeCost = if ($Payload.Contains('stringChangeCost')) {
        Read-Integer $Payload.stringChangeCost 'stringChangeCost' 0 30
    } else { 1 }
    $open = @($Payload.openStrings | ForEach-Object { Read-Integer $_ 'open string' 0 127 })
    $notes = @($Payload.notes | ForEach-Object { (Read-Integer $_ 'melody note' 0 127) + $shift })
    if ($notes.Where({ $_ -lt 0 -or $_ -gt 127 }).Count) { throw "Transposed notes must fit MIDI's 0–127 range" }

    $states = @()
    foreach ($note in $notes) {
        $next = [System.Collections.Generic.List[object]]::new()
        for ($index = 0; $index -lt $open.Count; $index++) {
            $fret = $note - $open[$index]
            if ($fret -lt 0 -or $fret -gt $maxFret) { continue }
            $spot = @{ string = $open.Count - $index; fret = $fret }
            if (!$states.Count) {
                $next.Add(@{ spot = $spot; cost = 0; path = @($spot) })
                continue
            }
            $bestCost = [int]::MaxValue
            $best = $null
            foreach ($state in $states) {
                $cost = $state.cost + [Math]::Abs($state.spot.fret - $fret) +
                    $stringChangeCost * [Math]::Abs($state.spot.string - $spot.string)
                if ($cost -lt $bestCost) { $bestCost = $cost; $best = $state }
            }
            $next.Add(@{ spot = $spot; cost = $bestCost; path = @($best.path) + @($spot) })
        }
        if (!$next.Count) { throw "MIDI note $note has no reachable position" }
        $states = $next.ToArray()
    }
    $result = $states | Sort-Object -Property { $_.cost }, { $_.spot.string }, { $_.spot.fret } | Select-Object -First 1
    return @{ notes = $notes; positions = @($result.path); movementCost = $result.cost }
}

try {
    $payload = Get-Content -LiteralPath $InputPath -Raw | ConvertFrom-Json -AsHashtable
    if ($payload -isnot [System.Collections.IDictionary]) { throw 'Input must be a JSON object' }
    Invoke-Analysis $payload | ConvertTo-Json -Depth 30 -Compress
} catch {
    [Console]::Error.WriteLine($_.Exception.Message)
    exit 2
}
