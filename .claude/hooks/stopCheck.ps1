# stopCheck.ps1  返答を終える時に、ロックを持たずに変えた共有ファイルが無いかを確かめるフック（Stop）
# 記号 M。目的は docs/hooks.md にある。
# lockHook.ps1 は Edit・Write しか確かめないので、Bash・PowerShell のコマンド（sed -i、Set-Content など）や
# MATLAB での書き換えは素通りする。その穴を、変えた後に git の差分で見つけて Claude に知らせる。止めはしない。
#
# 知らせるのは、ほかに作業中のセッションが台帳にあり、次のどちらかのファイルが変わっているときだけ。
#   (1) 共有ファイル（hotspots.txt）で、自分のロックが無い。
#   (2) 別のブランチがロックしている。
# 変わったファイルは、作業ブランチが master から変えたもの（コミット済み）と、未コミットのもの。
# 知らせた後の返答（stop_hook_active が真）では、同じ知らせを繰り返さない。調べられなかったときも何もしない。

$ErrorActionPreference = 'Stop'
$utf8 = New-Object Text.UTF8Encoding($false)
try {
    . (Join-Path $PSScriptRoot '..\skills\coordinate-sessions\scripts\coordLib.ps1')
    $evt = (New-Object IO.StreamReader([Console]::OpenStandardInput(), $utf8)).ReadToEnd() | ConvertFrom-Json
    if ($evt.stop_hook_active) { exit 0 }
    $cwd = $evt.cwd
    if (-not $cwd) { $cwd = (Get-Location).Path }

    $repo = Get-RepoInfo $cwd
    if (-not $repo -or $repo.Branch -eq 'HEAD') { exit 0 }
    $branch = $repo.Branch
    $ledger = Read-Ledger $repo.MainRoot
    $others = @(Get-ActiveSessions $ledger | Where-Object { $_.branch -ne $branch })
    if ($others.Count -eq 0) { exit 0 }

    $changed = @(Get-ChangedFiles $repo.Top)
    if ($changed.Count -eq 0) { exit 0 }
    $hotspots = Get-Hotspots
    $mine = @($ledger.locks | Where-Object { $_.branch -eq $branch } | ForEach-Object { $_.pattern })

    $problems = @()
    foreach ($rel in $changed) {
        $held = $ledger.locks | Where-Object { $_.branch -ne $branch -and $rel -like $_.pattern } | Select-Object -First 1
        if ($held) {
            $problems += "- $rel（ブランチ $($held.branch) がロックしている）"
        } elseif ((Test-PathMatch $rel $hotspots) -and -not (Test-PathMatch $rel $mine)) {
            $problems += "- $rel（共有ファイルで、自分のロックが無い）"
        }
    }
    if ($problems.Count -eq 0) { exit 0 }

    $reason = "[hook M] ほかのセッションが並行して作業している中で、ロックを持たずに次の共有ファイルが変わっています。`n" +
        ($problems -join "`n") + "`n" +
        "自分のロックが無いだけのファイルは、powershell -NoProfile -ExecutionPolicy Bypass -File .claude/skills/coordinate-sessions/scripts/coord.ps1 lock -Paths '<パス>' でロックを取ってください。" +
        "ロックが断られたときと、別のブランチがロックしているファイルは、変更を元に戻すか、ユーザーか司令塔のセッションに相談してください（docs/parallel-sessions.md）。" +
        "自分で変えた覚えが無いファイルなら、そのことをユーザーに伝えてください。"
    $json = @{ decision = 'block'; reason = $reason } | ConvertTo-Json -Compress
    $stdout = [Console]::OpenStandardOutput()
    $bytes = $utf8.GetBytes($json)
    $stdout.Write($bytes, 0, $bytes.Length)
    $stdout.Flush()
    exit 0
} catch {
    exit 0
}
