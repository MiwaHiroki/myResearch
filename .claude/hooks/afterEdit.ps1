# afterEdit.ps1  .m ファイルを編集した後に、checkcode で確かめるよう知らせるフック（PostToolUse）
# 記号 J。目的は docs/hooks.md にある。
# フックから MATLAB を起動すると遅すぎるので、checkcode そのものは実行せず、Claude に知らせるだけにする
# （docs/rules/coding.md「確認」）。archive/ の中のファイルと、.m 以外のファイルでは何もしない。

$ErrorActionPreference = 'Stop'
$utf8 = New-Object Text.UTF8Encoding($false)
try {
    $evt = (New-Object IO.StreamReader([Console]::OpenStandardInput(), $utf8)).ReadToEnd() | ConvertFrom-Json
    $file = [string]$evt.tool_input.file_path
    if ($file -notmatch '\.m$' -or $file -match '[/\\]archive[/\\]') { exit 0 }

    $name = Split-Path -Leaf $file
    $msg = "[hook J] $name を変えました。編集を終えたら、mcp__matlab__check_matlab_code で警告が出ないことを確かめてください（docs/rules/coding.md「確認」）。"
    $json = @{ hookSpecificOutput = @{ hookEventName = 'PostToolUse'; additionalContext = $msg } } | ConvertTo-Json -Depth 4 -Compress
    $stdout = [Console]::OpenStandardOutput()
    $bytes = $utf8.GetBytes($json)
    $stdout.Write($bytes, 0, $bytes.Length)
    $stdout.Flush()
    exit 0
} catch {
    exit 0
}
