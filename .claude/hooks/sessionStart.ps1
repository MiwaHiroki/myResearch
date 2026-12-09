# sessionStart.ps1  セッションの始めに、worktree のブランチが台帳に載っているかを確かめるフック（SessionStart）
# 記号 G。目的は docs/hooks.md にある。
# worktree の中のセッションで、そのブランチが台帳（.claude/coordination/ledger.json）に無いときだけ、
# 登録するよう Claude に知らせる（docs/parallel-sessions.md「1つの作業セッションの範囲」）。止めはしない。
# メインのチェックアウトと、調べられなかったときは何もしない。

$ErrorActionPreference = 'Stop'
$utf8 = New-Object Text.UTF8Encoding($false)
try {
    . (Join-Path $PSScriptRoot '..\skills\coordinate-sessions\scripts\coordLib.ps1')
    $evt = (New-Object IO.StreamReader([Console]::OpenStandardInput(), $utf8)).ReadToEnd() | ConvertFrom-Json
    $cwd = $evt.cwd
    if (-not $cwd) { $cwd = (Get-Location).Path }

    # git の作業用フォルダと共通のフォルダが違えば、worktree の中である（.githooks/post-checkout と同じ判定）。
    $gitDir = Invoke-Git $cwd @('rev-parse', '--path-format=absolute', '--git-dir')
    $common = Invoke-Git $cwd @('rev-parse', '--path-format=absolute', '--git-common-dir')
    if (-not $gitDir -or -not $common -or $gitDir -eq $common) { exit 0 }

    $repo = Get-RepoInfo $cwd
    if (-not $repo -or $repo.Branch -eq 'HEAD') { exit 0 }
    $ledger = Read-Ledger $repo.MainRoot
    if (@($ledger.sessions | Where-Object { $_.branch -eq $repo.Branch }).Count -gt 0) { exit 0 }

    $msg = "[hook G] この worktree のブランチ $($repo.Branch) は、並行作業の台帳に載っていません。作業を始める前に、" +
        "powershell -NoProfile -ExecutionPolicy Bypass -File .claude/skills/coordinate-sessions/scripts/coord.ps1 register -Theme `"<テーマ>`" -Files `"<変える予定のファイル>`" " +
        "で登録してください（docs/parallel-sessions.md）。"
    $json = @{ hookSpecificOutput = @{ hookEventName = 'SessionStart'; additionalContext = $msg } } | ConvertTo-Json -Depth 4 -Compress
    $stdout = [Console]::OpenStandardOutput()
    $bytes = $utf8.GetBytes($json)
    $stdout.Write($bytes, 0, $bytes.Length)
    $stdout.Flush()
    exit 0
} catch {
    exit 0
}
