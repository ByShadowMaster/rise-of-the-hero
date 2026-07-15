$ErrorActionPreference = 'Stop'

function Write-ToneWav {
	param(
		[string]$Path,
		[double]$DurationSec,
		[double[]]$Freqs,
		[double]$Volume = 0.35,
		[string]$Shape = 'sine',
		[int]$SampleRate = 22050
	)
	$dir = Split-Path -Parent $Path
	if (-not (Test-Path $dir)) {
		New-Item -ItemType Directory -Path $dir -Force | Out-Null
	}
	$n = [int]([math]::Floor($DurationSec * $SampleRate))
	$bytes = New-Object byte[] ($n * 2)
	for ($i = 0; $i -lt $n; $i++) {
		$t = $i / [double]$SampleRate
		$env = 1.0
		$attack = 0.01
		$release = [math]::Min(0.12, $DurationSec * 0.35)
		if ($t -lt $attack) {
			$env = $t / $attack
		}
		elseif ($t -gt ($DurationSec - $release)) {
			$env = [math]::Max(0.0, ($DurationSec - $t) / $release)
		}
		$sample = 0.0
		foreach ($f in $Freqs) {
			$phase = 2.0 * [math]::PI * $f * $t
			switch ($Shape) {
				'noise' { $sample += ((Get-Random -Minimum 0 -Maximum 1000) / 500.0) - 1.0 }
				'square' {
					if ([math]::Sin($phase) -ge 0) { $sample += 0.5 } else { $sample += -0.5 }
				}
				'saw' { $sample += (($t * $f) % 1.0) * 2.0 - 1.0 }
				default { $sample += [math]::Sin($phase) }
			}
		}
		$sample = ($sample / [math]::Max(1, $Freqs.Count)) * $Volume * $env
		if ($sample -gt 1.0) { $sample = 1.0 }
		if ($sample -lt -1.0) { $sample = -1.0 }
		$iv = [int]([math]::Round($sample * 32767))
		$bytes[2 * $i] = $iv -band 0xFF
		$bytes[2 * $i + 1] = ($iv -shr 8) -band 0xFF
	}
	$dataSize = $bytes.Length
	$fs = [System.IO.File]::Create($Path)
	$bw = New-Object System.IO.BinaryWriter($fs)
	$bw.Write([System.Text.Encoding]::ASCII.GetBytes('RIFF'))
	$bw.Write([int](36 + $dataSize))
	$bw.Write([System.Text.Encoding]::ASCII.GetBytes('WAVE'))
	$bw.Write([System.Text.Encoding]::ASCII.GetBytes('fmt '))
	$bw.Write([int]16)
	$bw.Write([int16]1)
	$bw.Write([int16]1)
	$bw.Write([int]$SampleRate)
	$bw.Write([int]($SampleRate * 2))
	$bw.Write([int16]2)
	$bw.Write([int16]16)
	$bw.Write([System.Text.Encoding]::ASCII.GetBytes('data'))
	$bw.Write([int]$dataSize)
	$bw.Write($bytes)
	$bw.Close()
	$fs.Close()
}

$root = Join-Path $PSScriptRoot '..\audio'
$specs = @(
	@{ p = 'sfx\player_jump.wav'; d = 0.18; f = @(420.0, 640.0); s = 'sine'; v = 0.32 },
	@{ p = 'sfx\player_hit.wav'; d = 0.22; f = @(180.0, 90.0); s = 'saw'; v = 0.4 },
	@{ p = 'sfx\player_death.wav'; d = 0.7; f = @(220.0, 160.0, 110.0); s = 'sine'; v = 0.38 },
	@{ p = 'sfx\enemy_aggro.wav'; d = 0.28; f = @(520.0, 780.0); s = 'square'; v = 0.28 },
	@{ p = 'sfx\enemy_attack.wav'; d = 0.2; f = @(240.0, 360.0); s = 'saw'; v = 0.34 },
	@{ p = 'sfx\enemy_hit.wav'; d = 0.16; f = @(300.0, 150.0); s = 'sine'; v = 0.36 },
	@{ p = 'sfx\ui_inventory_open.wav'; d = 0.14; f = @(500.0, 750.0); s = 'sine'; v = 0.28 },
	@{ p = 'sfx\ui_inventory_close.wav'; d = 0.14; f = @(400.0, 280.0); s = 'sine'; v = 0.28 },
	@{ p = 'sfx\ui_quest_complete.wav'; d = 0.55; f = @(523.0, 659.0, 784.0); s = 'sine'; v = 0.3 },
	@{ p = 'sfx\ui_level_up.wav'; d = 0.65; f = @(440.0, 554.0, 659.0, 880.0); s = 'sine'; v = 0.3 },
	@{ p = 'sfx\boss_intro.wav'; d = 0.9; f = @(80.0, 120.0, 160.0); s = 'square'; v = 0.35 },
	@{ p = 'sfx\boss_defeat.wav'; d = 1.0; f = @(330.0, 415.0, 523.0, 659.0); s = 'sine'; v = 0.34 },
	@{ p = 'ambient\wind.wav'; d = 4.0; f = @(90.0, 140.0); s = 'noise'; v = 0.18 },
	@{ p = 'ambient\river.wav'; d = 4.0; f = @(220.0, 340.0); s = 'noise'; v = 0.16 },
	@{ p = 'ambient\dungeon.wav'; d = 4.5; f = @(70.0, 95.0, 130.0); s = 'sine'; v = 0.2 },
	@{ p = 'ambient\cave.wav'; d = 4.5; f = @(60.0, 85.0, 110.0); s = 'sine'; v = 0.2 },
	@{ p = 'ambient\village.wav'; d = 4.0; f = @(260.0, 330.0, 390.0); s = 'sine'; v = 0.18 }
)

foreach ($spec in $specs) {
	$full = Join-Path $root $spec.p
	Write-ToneWav -Path $full -DurationSec $spec.d -Freqs $spec.f -Volume $spec.v -Shape $spec.s
	Write-Host "wrote $($spec.p)"
}
Write-Host 'done'
