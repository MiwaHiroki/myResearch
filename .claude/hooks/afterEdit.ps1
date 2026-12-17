# afterEdit.ps1  ファイルを編集した後に、確かめることを Claude に知らせるフック（PostToolUse）
# 目的は docs/hooks.md にある。どちらも知らせるだけで、止めない。
# 記号 J：.m を変えたら、checkcode で確かめるよう知らせる。フックから MATLAB を起動すると遅すぎるので、
#   checkcode そのものは実行しない（docs/rules/coding.md「確認」）。archive/ の中のファイルでは何もしない。
# 記号 O：.md を変えたら、埋め込んだ画像のパスを調べる。file:/// や絶対パスで書いた画像と、
#   .md のフォルダから相対パスでたどって見つからない画像を知らせる（docs/rules/explanation.md）。

$ErrorActionPreference = 'Stop'
$utf8 = New-Object Text.UTF8Encoding($false)

# .md の中の画像（![...](パス) と <img src="パス">）のうち、表示されないものを返す
function Get-BrokenImagePaths([string]$mdFile) {
    $text = [IO.File]::ReadAllText($mdFile, $utf8)
    $folder = Split-Path -Parent $mdFile
    $refs = @()
    foreach ($m in [regex]::Matches($text, '!\[[^\]]*\]\(\s*<?([^)>\s]+)>?(?:\s+"[^"]*")?\s*\)')) { $refs += $m.Groups[1].Value }
    foreach ($m in [regex]::Matches($text, '<img\b[^>]*\bsrc\s*=\s*["'']([^"'']+)["'']', 'IgnoreCase')) { $refs += $m.Groups[1].Value }
    # / で始まるパスは、リポジトリのルートからのパスとして読む（GitHub の表示に合わせる。docs/issues/README.md）
    $root = $folder
    while ($root -and -not (Test-Path -LiteralPath (Join-Path $root '.git'))) { $root = Split-Path -Parent $root }
    $broken = @()
    foreach ($ref in ($refs | Select-Object -Unique)) {
        if ($ref -match '^(https?|data):' -or $ref -match '<') { continue }   # ひな型の <名前> は調べない
        if ($ref -match '^file:' -or $ref -match '^[A-Za-z]:[\\/]' -or $ref -match '^(//|\\)') {
            $broken += "$ref（file:/// や絶対パスは表示されない）"
            continue
        }
        $path = [Uri]::UnescapeDataString(($ref -split '[#?]')[0])
        if ($path -match '^/') {
            if (-not $root) { continue }
            $target = Join-Path $root $path.TrimStart('/')
        } else {
            $target = Join-Path $folder $path
        }
        if (-not (Test-Path -LiteralPath $target)) { $broken += "$ref（ファイルが無い）" }
    }
    return $broken
}

try {
    $evt = (New-Object IO.StreamReader([Console]::OpenStandardInput(), $utf8)).ReadToEnd() | ConvertFrom-Json
    $file = [string]$evt.tool_input.file_path
    $name = Split-Path -Leaf $file

    if ($file -match '\.m$' -and $file -notmatch '[/\\]archive[/\\]') {
        $msg = "[hook J] $name を変えました。編集を終えたら、mcp__matlab__check_matlab_code で警告が出ないことを確かめてください（docs/rules/coding.md「確認」）。"
    } elseif ($file -match '\.md$' -and (Test-Path -LiteralPath $file)) {
        $broken = @(Get-BrokenImagePaths $file)
        if ($broken.Count -eq 0) { exit 0 }
        $list = ($broken | Select-Object -First 10) -join ' / '
        $msg = "[hook O] $name の画像のうち $($broken.Count) 個が表示されません：$list。画像は .md のフォルダからの相対パスで書き、ファイルがあることを確かめてください（docs/rules/explanation.md）。"
    } else {
        exit 0
    }
    $json = @{ hookSpecificOutput = @{ hookEventName = 'PostToolUse'; additionalContext = $msg } } | ConvertTo-Json -Depth 4 -Compress
    $stdout = [Console]::OpenStandardOutput()
    $bytes = $utf8.GetBytes($json)
    $stdout.Write($bytes, 0, $bytes.Length)
    $stdout.Flush()
    exit 0
} catch {
    exit 0
}
