# guard.ps1  ツールを使う前に、ルールに反する操作を止めるフック（PreToolUse）
# .claude/settings.json から、Edit・Write・NotebookEdit・Bash・PowerShell の前に呼ばれる。
# 各ルールの目的と一覧は docs/hooks.md にある（記号 A〜L は docs/hooks.md の表と同じ）。
#
# 結果は JSON で返す。
#   deny（止める）> ask（ユーザーに確かめさせる）> 知らせ（additionalContext、止めない）の順に強い。
# 入力が読めない・git に尋ねられないなど、調べられなかったときは止めない（exit 0）。
# 誤って止めると、並行して動くすべてのセッションが止まるためである。

$ErrorActionPreference = 'Stop'
$utf8 = New-Object Text.UTF8Encoding($false)

function Write-Result {
    param([string]$Decision, [string]$Reason, [string[]]$Context)
    $out = @{ hookEventName = 'PreToolUse' }
    if ($Decision) {
        $out.permissionDecision = $Decision
        $out.permissionDecisionReason = $Reason
    }
    if ($Context) { $out.additionalContext = ($Context -join "`n") }
    $json = @{ hookSpecificOutput = $out } | ConvertTo-Json -Depth 4 -Compress
    $stdout = [Console]::OpenStandardOutput()
    $bytes = $utf8.GetBytes($json)
    $stdout.Write($bytes, 0, $bytes.Length)
    $stdout.Flush()
}

# B: ユーザーが最後に送ったメッセージの本文を、会話の記録（transcript、JSONL）から返す。
# ユーザーの入力の行は "origin":{"kind":"human"} を持つ。ほかのセッションからの知らせ（kind が peer）や、
# ツールの結果・システムの知らせは数えない。記録は大きくなるので、末尾から少しずつ読む。
# 見つからない・読めないときは $null を返す。
function Get-LastHumanText {
    param([string]$Path)
    if (-not $Path -or -not (Test-Path -LiteralPath $Path -PathType Leaf)) { return $null }
    $fs = [IO.File]::Open($Path, 'Open', 'Read', 'ReadWrite')
    try {
        $size = $fs.Length
        $chunk = [long]524288
        while ($true) {
            $start = [Math]::Max([long]0, $size - $chunk)
            $fs.Seek($start, 'Begin') | Out-Null
            $buf = New-Object byte[] ($size - $start)
            $read = 0
            while ($read -lt $buf.Length) {
                $n = $fs.Read($buf, $read, $buf.Length - $read)
                if ($n -le 0) { break }
                $read += $n
            }
            $lines = $utf8.GetString($buf, 0, $read) -split "`n"
            # 途中から読んだときは、先頭の行が欠けているので使わない。
            $first = if ($start -gt 0) { 1 } else { 0 }
            for ($i = $lines.Count - 1; $i -ge $first; $i--) {
                $line = $lines[$i]
                if ($line -notmatch '"origin":\{"kind":"human"') { continue }
                $entry = $line | ConvertFrom-Json
                if ($entry.type -ne 'user') { continue }
                $content = $entry.message.content
                if ($content -is [string]) { return $content }
                return (@($content | Where-Object { $_.type -eq 'text' } | ForEach-Object { $_.text }) -join "`n")
            }
            if ($start -eq 0) { return $null }
            $chunk *= 4
        }
    } finally { $fs.Dispose() }
}

try {
    . (Join-Path $PSScriptRoot '..\skills\coordinate-sessions\scripts\coordLib.ps1')
    $evt = (New-Object IO.StreamReader([Console]::OpenStandardInput(), $utf8)).ReadToEnd() | ConvertFrom-Json
    $tool = $evt.tool_name
    $denies = New-Object Collections.Generic.List[string]
    $asks = New-Object Collections.Generic.List[string]
    $notes = New-Object Collections.Generic.List[string]

    # サブエージェントの中のツール呼び出しでは、入力に agent_id が付く。
    $isSubagent = [bool]$evt.agent_id

    if ($tool -in @('Edit', 'Write', 'NotebookEdit')) {
        $file = $evt.tool_input.file_path
        if (-not $file) { $file = $evt.tool_input.notebook_path }
        if (-not $file) { exit 0 }
        $file = $file -replace '\\', '/'

        # リポジトリのルートからの相対パスを求める。新しく作るファイルは、存在するフォルダまでさかのぼって git に尋ねる。
        $dir = Split-Path -Parent $file
        while ($dir -and -not (Test-Path -LiteralPath $dir)) { $dir = Split-Path -Parent $dir }
        if (-not $dir) { exit 0 }
        $repo = Get-RepoInfo $dir
        if (-not $repo) { exit 0 }
        $rel = $null
        foreach ($root in @(($repo.Top -replace '\\', '/'), $repo.MainRoot)) {
            if ($file.StartsWith($root + '/', [StringComparison]::OrdinalIgnoreCase)) {
                $rel = $file.Substring($root.Length + 1); break
            }
        }
        if (-not $rel) { exit 0 }

        # A: data/・experiments/ の既存のファイルは変えない（docs/rules/data.md）。新しいファイルは止めない。
        if ($rel -match '^(data|experiments)/' -and (Test-Path -LiteralPath $file -PathType Leaf)) {
            $denies.Add("[hook A] $rel は生データ（data/・experiments/）の既存のファイルなので、変更・上書きしません（docs/rules/data.md）。必要なら、ユーザーに質問してください。")
        }

        # D: 進捗ログ docs/progress/ は、master のチェックアウトでだけ変える（CLAUDE.md、毎日のタスクが master に書くため）。
        if ($rel -match '^docs/progress/' -and $repo.Branch -ne 'master') {
            $denies.Add("[hook D] $rel は進捗ログで、master でだけ変えます（いまのブランチ：$($repo.Branch)）。変える必要があれば、master のセッションで更新するようユーザーに伝えてください（CLAUDE.md）。")
        }

        # H: archive/ は、頼まれない限り触らない（docs/rules/coding.md）。ユーザーに確かめさせる。
        if ($rel -match '(^|/)archive/') {
            $asks.Add("[hook H] $rel は archive/ の中のファイルです。archive/ は頼まれない限り触らない決まりです（docs/rules/coding.md）。編集してよいですか？")
        }

        # I: scripts/ のスクリプトの date は "YYYY-MMDD" のままにする（docs/rules/data.md）。
        if ($rel -match '^scripts/.*\.m$') {
            $text = @($evt.tool_input.content, $evt.tool_input.new_string) -join "`n"
            if ($text -match '(?m)^\s*date\s*=\s*"\d{4}-\d{4}"') {
                $denies.Add("[hook I] $rel の date に実際の日付を書こうとしています。リポジトリのスクリプトは date = `"YYYY-MMDD`" のままにし、日付を変えて実行したいときは temp/ にコピーして書き換えます（docs/rules/data.md の「出力の上書き」）。")
            }
        }
    }
    elseif ($tool -in @('Bash', 'PowerShell')) {
        $cmd = [string]$evt.tool_input.command
        if (-not $cmd) { exit 0 }
        # git の後に -C <パス> や -c <設定> が挟まっても、サブコマンドを見つけられるようにする。
        $git = '\bgit(?:\s+-[cC]\s+\S+|\s+--?[\w-]+(?:=\S+)?)*\s+'

        # A: data/・experiments/ のファイルを、コマンドで消したり動かしたりしない（docs/rules/data.md）。
        if ($cmd -match '(^|[\s;&|(])(rm|rmdir|mv|del|erase|rd|ren|Remove-Item|Move-Item|Rename-Item|ri|mi|rni)\s[^;&|]*\b(data|experiments)[/\\]') {
            $denies.Add('[hook A] data/・experiments/ のファイルを、削除・移動・改名するコマンドは実行しません（docs/rules/data.md。worktree では、メインのチェックアウトの実体まで消えます）。必要なら、ユーザーに質問してください。')
        }

        # B: 取り返しのつかない git・gh の操作を止める（docs/git-rules.md）。
        if ($cmd -match '\bgh\s+pr\s+merge\b') {
            $denies.Add('[hook B] PR のマージはユーザーが行います。gh pr merge は実行しません（docs/git-rules.md）。')
        }
        if ($cmd -match ($git + 'push\b[^;&|]*(\s--force\b|\s--force-with-lease\b|\s-f\b|\s\+\S)')) {
            $denies.Add('[hook B] force-push はしません（docs/git-rules.md）。')
        }
        elseif ($cmd -match ($git + 'push\b')) {
            # ユーザーが最後に送ったメッセージで push を頼んでいれば、確かめずに通す。
            # 頼んでいない・打ち消している（「push しない」など）・サブエージェントの中・記録が読めないときは、ユーザーに確かめさせる。
            $lastHuman = $null
            if (-not $isSubagent) {
                try { $lastHuman = Get-LastHumanText ([string]$evt.transcript_path) } catch { $lastHuman = $null }
            }
            $pushWord = '(?i)(push|プッシュ)'
            $pushNegated = '(?i)(push|プッシュ)[^。\n]{0,8}(しない|しなく|せず|不要|待|やめ|禁止|ダメ|だめ)'
            if ($lastHuman -and $lastHuman -match $pushWord -and $lastHuman -notmatch $pushNegated) {
                $notes.Add('[hook B] ユーザーが最後のメッセージで push を指示しているので、確認を省きました。push した範囲を報告してください。')
            } else {
                $asks.Add('[hook B] ユーザーが最後のメッセージで push を指示していません。git push はユーザーの指示があるときだけ行う決まりです（CLAUDE.md）。push してよいですか？')
            }
        }
        if ($cmd -match ($git + 'rebase\b') -and $cmd -notmatch ($git + 'rebase\s+--(abort|quit)\b')) {
            $denies.Add('[hook B] rebase はしません。コミットのハッシュが変わり、進捗ログの記録と食い違うためです（docs/git-rules.md の「ブランチ運用」）。master を取り込むときは git merge を使います。')
        }
        if ($cmd -match ($git + 'pull\b[^;&|]*\s(--rebase\b|-r\b)')) {
            $denies.Add('[hook B] git pull --rebase はしません（docs/git-rules.md の「ブランチ運用」）。')
        }
        if ($cmd -match ($git + 'reset\b[^;&|]*\s--hard\b')) {
            $asks.Add('[hook B] git reset --hard は、コミットしていない変更を消します。実行してよいですか？')
        }

        if ($cmd -match ($git + 'commit\b')) {
            # L: サブエージェントはコミットしない（docs/git-rules.md ルール6）。
            if ($isSubagent) {
                $denies.Add('[hook L] サブエージェントはコミットしません。成果物は、ユーザーの承認の後にメインのセッションがコミットします（docs/git-rules.md ルール6）。')
            }
            # E: コミットの前に、いまのブランチを Claude に知らせる（CLAUDE.md「Git ブランチの安全確認」）。
            $cwd = $evt.cwd
            if (-not $cwd) { $cwd = (Get-Location).Path }
            $repo = Get-RepoInfo $cwd
            if ($repo) {
                $notes.Add("[hook E] いまのブランチは $($repo.Branch) です（$($repo.Top)）。返信の中でブランチ名を書いてください。")
            }
        }

        # K: 日本語を含む gh issue/pr の本文は、--body ではなく --body-file で渡す（CLAUDE.md）。
        if ($cmd -match '\bgh\s+(issue|pr)\s+(create|edit|comment)\b' -and
            $cmd -match '\s(--body|-b)(\s|=)' -and $cmd -match '[^\x00-\x7F]') {
            $denies.Add('[hook K] 日本語を含む本文は、UTF-8（BOM なし）のファイルに書き出して --body-file で渡します（CLAUDE.md。--body では文字化けすることがあるため）。')
        }
    }

    if ($denies.Count -gt 0) { Write-Result -Decision 'deny' -Reason ($denies -join "`n") }
    elseif ($asks.Count -gt 0) { Write-Result -Decision 'ask' -Reason ($asks -join "`n") -Context $notes }
    elseif ($notes.Count -gt 0) { Write-Result -Context $notes }
    exit 0
} catch {
    exit 0
}
