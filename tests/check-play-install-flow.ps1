# docs/TESTING-IN-PLAY-INSTALLS.md's flow, proven with the RELEASED gobinator.exe 1.1 (dist\gobinator-1.1, made by
# package\make-zip.ps1) against the fake JK, in a throwaway install in TEMP: Gobinator kept outside the install with
# JK_FOLDER set, a dedicated MOD_FOLDER, and the workbench's own clean-up by hand afterwards. 18 checks, all passed on
# 2026-11-29. Windows Defender blocked the fake JK later that day (gob-q88h); until that is fixed this script fails too.
param([string]$Repo = "$PSScriptRoot\..")
$ErrorActionPreference = 'Stop'
$Root = Join-Path ([IO.Path]::GetTempPath()) 'gobinator-workbench-flow'
if (Test-Path $Root) { Remove-Item -Recurse -Force $Root }
$env:GOBINATOR_NO_MESSAGES = '1'
$helpers = (((Get-Content "$Repo\tests\run-v11-scenarios.ps1" -Raw) -split '# Makes the fake JK at')[0] -replace '(?s)^.*?\$UsersIni = [^\r\n]+', '')
. ([scriptblock]::Create($helpers))
$script:Failed = 0

$jk = "$Root\Community JK"                      # a space, like H:\Installed Programs\jk's parent
$wb = "$Root\workbench\vanilla"
New-Item -ItemType Directory -Force "$jk\Episode", $wb, "$Root\projects" | Out-Null
Copy-Item "$Repo\build\Release\fakejk.exe" "$jk\JK.EXE"
Write-Text "$jk\Jedi.EXE" ''                    # the 1997 launcher the community package also carries
Write-Text "$jk\Episode\JK1.GOB" "LucasArts' JK1.GOB"
Copy-Item "$Repo\dist\gobinator-1.1\gobinator.exe" $wb
Write-Text "$wb\gobinator.ini" "JK_FOLDER = $jk`r`nMOD_FOLDER = wbtest`r`n"
$before = @(Get-ChildItem -LiteralPath $jk -Recurse -Name | Sort-Object)

function Start-Gob([string[]]$a) {
    Remove-Item "$jk\launched.txt" -ErrorAction SilentlyContinue
    $p = if ($a.Count) { Start-Process -FilePath "$wb\gobinator.exe" -ArgumentList $a -PassThru -Wait }
         else { Start-Process -FilePath "$wb\gobinator.exe" -PassThru -Wait }
    Start-Sleep -Milliseconds 300
    @{ Code = $p.ExitCode; Log = (Get-Content "$wb\gobinator.log" -Raw); Launched = (Get-Content "$jk\launched.txt" -Raw -ErrorAction SilentlyContinue) }
}

"1: an episode, Gobinator outside the install"
$p71 = New-EpisodeGob "$Root\projects" 'P71.GOB' '01crab.jkl' 1 'The Crab Factory'
$r = Start-Gob @("`"$p71`"")
Check "exit 0" ($r.Code -eq 0)
Check "the log says it copied P71.GOB" ($r.Log.Contains("copied P71.GOB in $jk\Episode"))
Check "the log says it made Episode\P71" ($r.Log.Contains('made the empty folder Episode\P71'))
Check "JK.EXE started, not Jedi.EXE" ($r.Launched -match 'exe=.*\\JK\.EXE')
Check "with -devmode -path wbtest" ($r.Launched -match 'cmdline=.*-devmode -path wbtest')
Check "the dedicated mod folder was made" (Test-Path "$jk\wbtest")
Check "no gobinator.ini or log in the install" (-not (Test-Path "$jk\gobinator.ini") -and -not (Test-Path "$jk\gobinator.log"))
$after = @(Get-ChildItem -LiteralPath $jk -Recurse -Name | Sort-Object)
$added = @($after | Where-Object { $before -notcontains $_ })
"  written into the install: $($added -join ', ')"

"2: the workbench's clean-up by hand: the GOB it copied, the empty folder"
Remove-Item -LiteralPath "$jk\Episode\P71.GOB"
[IO.Directory]::Delete("$jk\Episode\P71")       # fails unless empty
Check "Episode back to JK1.GOB plus gobinator.state" ((Names "$jk\Episode") -eq 'gobinator.state JK1.GOB' -and (Folders "$jk\Episode") -eq '')

"3: a mod, placed by the workbench in wbtest, JK started by gobinator.exe alone"
$mod = New-ModGob "$jk\wbtest" 'CFEATURE.GOB'
$r = Start-Gob @()
Check "exit 0" ($r.Code -eq 0)
Check "nothing of Gobinator's left to clean (the state healed)" ($r.Log.Contains("nothing of Gobinator's to clean up"))
Check "gobinator.state is gone" (-not (Test-Path "$jk\Episode\gobinator.state"))
Check "the mod is untouched" (Test-Path $mod)
Check "with -devmode -path wbtest" ($r.Launched -match 'cmdline=.*-devmode -path wbtest')

"3b: the same mod passed to Gobinator instead: left where it is, JK at its menu"
$r = Start-Gob @("`"$mod`"")
Check "the log calls it a mod" ($r.Log.Contains('holds no episode.jk: it is a mod'))
Check "nothing added to Episode" ((Names "$jk\Episode") -eq 'JK1.GOB' -and (Folders "$jk\Episode") -eq '')
Remove-Item -LiteralPath $mod

"4: an episode already in Episode with the same content (the owner's copy): used, not copied"
Copy-Item $p71 "$jk\Episode\P71.GOB"
$r = Start-Gob @("`"$p71`"")
Check "the log says using, not copied" ($r.Log.Contains("using P71.GOB in") -and -not $r.Log.Contains('copied P71.GOB'))

"5: a different P71.GOB already there (an older build): the copy gets _2"
$p71new = New-EpisodeGob "$Root\projects\b9" 'P71.GOB' '01crab.jkl' 1 'The Crab Factory b9'
$r = Start-Gob @("`"$p71new`"")
Check "copied as P71_2.GOB" ($r.Log.Contains("copied P71_2.GOB in"))
Check "Episode\P71 removed, Episode\P71_2 made" ((Folders "$jk\Episode") -eq 'P71_2')

""
if ($script:Failed) { "$script:Failed check(s) FAILED"; exit 1 } else { "all checks passed" }
