# cmatrix.ps1 - monochrome matrix rain for PowerShell 7
# usage: cmatrix            (press any key to exit)
#        cmatrix -Delay 30  (faster)
function cmatrix {
    param(
        [int]$Delay = 45,
        [int]$Tail  = 14
    )

    $chars = '01ABCDEFGHIJKLMNOPQRSTUVWXYZ@#$%&*+=<>?'.ToCharArray()
    $rand  = [System.Random]::new()
    $esc   = [char]27
    $w     = [Console]::WindowWidth
    $h     = [Console]::WindowHeight
    $drops = New-Object 'int[]' $w
    for ($i = 0; $i -lt $w; $i++) { $drops[$i] = $rand.Next(-$h, 0) }

    [Console]::CursorVisible = $false
    Clear-Host
    try {
        while (-not [Console]::KeyAvailable) {
            $sb = [System.Text.StringBuilder]::new()
            for ($x = 0; $x -lt $w; $x += 2) {
                $y = $drops[$x]
                if ($y -ge 0 -and $y -lt $h) {
                    # bright head
                    [void]$sb.Append("$esc[$($y + 1);$($x + 1)H$esc[97m$($chars[$rand.Next($chars.Length)])")
                    # dim body
                    if ($y -gt 0) {
                        [void]$sb.Append("$esc[$y;$($x + 1)H$esc[90m$($chars[$rand.Next($chars.Length)])")
                    }
                }
                # erase the tail
                $t = $y - $Tail
                if ($t -ge 0 -and $t -lt $h) {
                    [void]$sb.Append("$esc[$($t + 1);$($x + 1)H ")
                }
                $drops[$x] = $y + 1
                if (($drops[$x] - $Tail) -gt $h -and $rand.NextDouble() -gt 0.95) {
                    $drops[$x] = $rand.Next(-$h / 2, 0)
                }
            }
            [Console]::Write($sb.ToString())
            Start-Sleep -Milliseconds $Delay
        }
        [void][Console]::ReadKey($true)
    }
    finally {
        [Console]::Write("$esc[0m")
        [Console]::CursorVisible = $true
        Clear-Host
    }
}
