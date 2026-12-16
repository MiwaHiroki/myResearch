# coord.ps1  並行セッションの台帳を操作し、ファイルの重なりを調べるコマンド
# 使い方は docs/parallel-sessions.md と .claude/skills/coordinate-sessions/SKILL.md を参照。
#
#   register    セッションを台帳に載せる（テーマ、issue、変える予定のファイル）
#   lock        共有ファイルのロックを取る（別のブランチが持っていれば断る）
#   unlock      ロックを外す
#   set-status  セッションの状態を変える（active / merge-ready / merged）
#   release     セッションとそのロックを台帳から消す
#   status      全 worktree の変更ファイル、重なり、宣言外の変更、ロックを表示する
#   check-merge 1つのブランチをマージしてよいかを調べる
#   merge       check-merge が OK なら、メインのチェックアウトの master にブランチをマージする（一度に1つだけ）
#   finish      マージ済みの作業ブランチを worktree から外して消し、台帳から消す（その worktree の中で実行する）
#   prune       残った worktree（detached HEAD で、変更が無く、master に取り込み済み）を挙げる。-Apply で消す
#   hotspots    共有ファイルの一覧を表示する
#
# -Branch を省くと、カレントディレクトリのブランチを使う。

param(
    [Parameter(Position = 0, Mandatory = $true)]
    [ValidateSet('register', 'lock', 'unlock', 'set-status', 'release', 'status', 'check-merge', 'merge', 'finish', 'prune', 'hotspots')]
    [string]$Command,
    [string]$Branch,
    [string]$Theme = '',
    [int]$Issue = 0,
    [string[]]$Files = @(),
    [string[]]$Paths = @(),
    [ValidateSet('active', 'merge-ready', 'merged')]
    [string]$Status = 'active',
    [string]$Note = '',
    [string]$MessageFile = '',
    [switch]$Apply
)

. (Join-Path $PSScriptRoot 'coordLib.ps1')

$repo = Get-RepoInfo (Get-Location).Path
if (-not $repo) { Write-Error 'git リポジトリの中で実行してください。'; exit 1 }
$mainRoot = $repo.MainRoot
if (-not $Branch) { $Branch = $repo.Branch }
$now = (Get-Date).ToString('yyyy-MM-ddTHH:mm:ss')

# 複数の値を , 区切りの1つの文字列で渡されたときにも分ける（bash から呼ぶとき用）。
$Files = @($Files | ForEach-Object { $_ -split ',' } | ForEach-Object { $_.Trim() -replace '\\', '/' } | Where-Object { $_ })
$Paths = @($Paths | ForEach-Object { $_ -split ',' } | ForEach-Object { $_.Trim() -replace '\\', '/' } | Where-Object { $_ })

function Find-WorktreePath {
    param([string]$B)
    $wt = Get-Worktrees $mainRoot | Where-Object { $_.Branch -eq $B } | Select-Object -First 1
    if ($wt) { return $wt.Path }
    return $null
}

# ブランチごとの変更ファイルを集める（台帳に載っているか、worktree があるブランチ）。
function Get-BranchChanges {
    param($Ledger)
    $result = @{}
    foreach ($wt in Get-Worktrees $mainRoot) {
        # detached HEAD の worktree（アプリがアーカイブした後に残るもの）は作業中のブランチではないので数えない。
        # 数えると、同じコミットを指す台帳のブランチと「重なり」に見えてしまう。残ったものは prune で挙げる。
        if ($wt.Branch -eq 'HEAD') { continue }
        $result[$wt.Branch] =[pscustomobject]@{ Branch = $wt.Branch; Path = $wt.Path; Files = @(Get-ChangedFiles $wt.Path) }
    }
    foreach ($s in Get-ActiveSessions $Ledger) {
        if (-not $result.ContainsKey($s.branch)) {
            # worktree が無いブランチ（push 済みで worktree を消したものなど）はコミット済みの差分だけを見る。
            $diff = Invoke-Git $mainRoot @('diff', '--name-only', "$BASE_BRANCH...$($s.branch)")
            $result[$s.branch] = [pscustomobject]@{ Branch = $s.branch; Path = '(worktree なし)'; Files = @($diff) }
        }
    }
    return $result
}

function Get-Overlaps {
    param($Changes, [string]$B)
    $mine = @($Changes[$B].Files)
    $out = @()
    foreach ($other in $Changes.Values) {
        if ($other.Branch -eq $B) { continue }
        foreach ($f in $mine) {
            if (@($other.Files) -contains $f) { $out += [pscustomobject]@{ File = $f; Other = $other.Branch } }
        }
    }
    return $out
}

$MERGE_MUTEX_NAME = 'Global\myResearchMasterMerge'

# $Branch をマージしてよいかを調べ、結果を書き出す。すべて OK なら $script:mergeOk を $true にする。
# （結果を戻り値で返すと、Write-Output の行と混ざるため）
function Test-MergeReady {
    $script:mergeOk = $false
    $ledger = Read-Ledger $mainRoot
    $changes = Get-BranchChanges $ledger
    if (-not $changes.ContainsKey($Branch)) { Write-Output "NG  ブランチが見つかりません: $Branch"; return }
    $ok = $true
    Write-Output "== マージの確認: $Branch"
    $wt = $changes[$Branch].Path
    $dirty = if (Test-Path $wt) { Invoke-Git $wt @('status', '--porcelain') } else { $null }
    if ($dirty) { Write-Output 'NG  worktree に未コミットの変更がある。'; $ok = $false }
    else { Write-Output 'OK  未コミットの変更はない。' }
    & git -C $mainRoot merge-base --is-ancestor $BASE_BRANCH $Branch 2>$null
    if ($LASTEXITCODE -ne 0) { Write-Output "NG  $BASE_BRANCH の最新を取り込んでいない（$BASE_BRANCH を merge してテストをやり直す）。"; $ok = $false }
    else { Write-Output "OK  $BASE_BRANCH の最新を取り込んでいる。" }
    $overlaps = @(Get-Overlaps $changes $Branch | Where-Object { $_.Other -ne $BASE_BRANCH })
    if ($overlaps.Count) {
        Write-Output 'NG  ほかの作業中のブランチと同じファイルを変えている（マージの順番と、後のブランチへの取り込みを決める）。'
        $overlaps | ForEach-Object { Write-Output "      $($_.File)  <- $($_.Other)" }
        $ok = $false
    } else { Write-Output 'OK  ほかの作業中のブランチと重なるファイルはない。' }
    $foreign = @()
    foreach ($f in $changes[$Branch].Files) {
        $held = $ledger.locks | Where-Object { $_.branch -ne $Branch -and $f -like $_.pattern } | Select-Object -First 1
        if ($held) { $foreign += "$f <- $($held.branch)" }
    }
    if ($foreign.Count) { Write-Output 'NG  ほかのブランチがロックしているファイルを変えている。'; $foreign | ForEach-Object { Write-Output "      $_" }; $ok = $false }
    Write-Output ''
    $script:mergeOk = $ok
}

# git worktree remove の後に残ったフォルダを消す。中にあるのが data・experiments のジャンクションだけのときに限る。
# ジャンクションは cmd の rmdir（/s なし）で1つずつ外す。Remove-Item -Recurse はリンク先の中身まで消すおそれがあるので使わない。
function Remove-LeftoverWorktreeFolder {
    param([string]$Dir)
    $items = @(Get-ChildItem -Force $Dir)
    $others = @($items | Where-Object { -not ($_.LinkType -eq 'Junction' -and @('data', 'experiments') -contains $_.Name) })
    if ($others.Count) { Write-Output "残す: $Dir（data・experiments のリンク以外のものがある。ユーザーに尋ねる）"; return }
    foreach ($j in $items) {
        & cmd /c rmdir "$($j.FullName -replace '/', '\')"
    }
    if (@(Get-ChildItem -Force $Dir).Count -eq 0) {
        [IO.Directory]::Delete(($Dir -replace '/', '\'))
        Write-Output "消しました: $Dir（data・experiments のリンクを外し、空のフォルダを消した）"
    } else { Write-Output "NG  消しきれなかった: $Dir" }
}

switch ($Command) {
    'hotspots' {
        Get-Hotspots
    }

    'register' {
        Invoke-WithLedgerLock {
            $ledger = Read-Ledger $mainRoot
            $wtPath = Find-WorktreePath $Branch
            $existing = $ledger.sessions | Where-Object { $_.branch -eq $Branch } | Select-Object -First 1
            if ($existing) {
                if ($Theme) { $existing.theme = $Theme }
                if ($Issue) { $existing.issue = $Issue }
                if ($Files.Count) { $existing.files = @(@($existing.files) + $Files | Sort-Object -Unique) }
                if ($Note) { $existing.note = $Note }
                if ($wtPath) { $existing.worktree = $wtPath }
                Write-Output "更新しました: $Branch"
            } else {
                $ledger.sessions = @($ledger.sessions) + [pscustomobject]@{
                    branch = $Branch; worktree = $wtPath; theme = $Theme; issue = $Issue
                    files = @($Files); status = 'active'; registered = $now; note = $Note
                }
                Write-Output "登録しました: $Branch"
            }
            Write-Ledger $mainRoot $ledger
            # 宣言したファイルが、ほかの作業中のセッションの宣言と重なっていたら知らせる。
            foreach ($o in Get-ActiveSessions $ledger | Where-Object { $_.branch -ne $Branch }) {
                foreach ($f in $Files) {
                    foreach ($g in @($o.files)) {
                        if ($f -like $g -or $g -like $f) { Write-Output "注意: $f は $($o.branch) の宣言（$g）と重なります。" }
                    }
                }
            }
        }
    }

    'lock' {
        if (-not $Paths.Count) { Write-Error '-Paths を指定してください。'; exit 1 }
        $denied = $false
        Invoke-WithLedgerLock {
            $ledger = Read-Ledger $mainRoot
            foreach ($p in $Paths) {
                # 同じパターンか、互いに一致するパターンを別のブランチが持っていたら断る。
                $held = $ledger.locks | Where-Object {
                    $_.branch -ne $Branch -and ($p -like $_.pattern -or $_.pattern -like $p)
                } | Select-Object -First 1
                if ($held) {
                    Write-Output "断りました: $p は $($held.branch) がロック中です（$($held.since) から）。"
                    $script:denied = $true
                    continue
                }
                if (-not ($ledger.locks | Where-Object { $_.branch -eq $Branch -and $_.pattern -eq $p })) {
                    $ledger.locks = @($ledger.locks) + [pscustomobject]@{ pattern = $p; branch = $Branch; since = $now }
                }
                Write-Output "ロックしました: $p ($Branch)"
            }
            Write-Ledger $mainRoot $ledger
        }
        if ($script:denied) { exit 2 }
    }

    'unlock' {
        Invoke-WithLedgerLock {
            $ledger = Read-Ledger $mainRoot
            $ledger.locks = @($ledger.locks | Where-Object {
                    -not ($_.branch -eq $Branch -and ($Paths.Count -eq 0 -or $Paths -contains $_.pattern))
                })
            Write-Ledger $mainRoot $ledger
            Write-Output "ロックを外しました: $Branch $($Paths -join ', ')"
        }
    }

    'set-status' {
        # merge-ready にするのは、作業をすべてコミットした後だけにする。
        # コミットがフックに止められたのに、同じコマンドの続きで merge-ready になってしまうのを防ぐ。
        if ($Status -eq 'merge-ready') {
            $wtPath = Find-WorktreePath $Branch
            if ($wtPath) {
                $dirty = Invoke-Git $wtPath @('status', '--porcelain')
                if ($dirty) {
                    Write-Output "断りました: $Branch の worktree に未コミットの変更があるので、merge-ready にしません。コミットしてからやり直してください。"
                    $dirty | ForEach-Object { Write-Output "      $_" }
                    exit 3
                }
            }
        }
        Invoke-WithLedgerLock {
            $ledger = Read-Ledger $mainRoot
            $s = $ledger.sessions | Where-Object { $_.branch -eq $Branch } | Select-Object -First 1
            if (-not $s) { Write-Error "台帳にありません: $Branch"; return }
            $s.status = $Status
            if ($Status -eq 'merged') { $ledger.locks = @($ledger.locks | Where-Object { $_.branch -ne $Branch }) }
            Write-Ledger $mainRoot $ledger
            Write-Output "状態を $Status にしました: $Branch"
        }
    }

    'release' {
        Invoke-WithLedgerLock {
            $ledger = Read-Ledger $mainRoot
            $ledger.sessions = @($ledger.sessions | Where-Object { $_.branch -ne $Branch })
            $ledger.locks = @($ledger.locks | Where-Object { $_.branch -ne $Branch })
            Write-Ledger $mainRoot $ledger
            Write-Output "台帳から消しました: $Branch"
        }
    }

    'status' {
        $ledger = Read-Ledger $mainRoot
        $hot = Get-Hotspots
        $changes = Get-BranchChanges $ledger
        Write-Output "台帳: $(Get-LedgerPath $mainRoot)"
        Write-Output ''
        foreach ($c in $changes.Values | Sort-Object Branch) {
            $s = $ledger.sessions | Where-Object { $_.branch -eq $c.Branch } | Select-Object -First 1
            $label = if ($s) { "[$($s.status)] $($s.theme)" + $(if ($s.issue) { " (#$($s.issue))" } else { '' }) } else { '[台帳になし]' }
            Write-Output "== $($c.Branch)  $label"
            Write-Output "   場所: $($c.Path)"
            Write-Output "   変更ファイル: $(@($c.Files).Count) 件"
            $myLocks = @($ledger.locks | Where-Object { $_.branch -eq $c.Branch } | ForEach-Object { $_.pattern })
            if ($myLocks.Count) { Write-Output "   ロック: $($myLocks -join ', ')" }
            foreach ($f in $c.Files) {
                $marks = @()
                if ($s -and -not (Test-PathMatch $f (@($s.files) + $myLocks))) { $marks += '宣言外' }
                if ((Test-PathMatch $f $hot) -and -not (Test-PathMatch $f $myLocks) -and $c.Branch -ne $BASE_BRANCH) { $marks += '共有ファイル・ロックなし' }
                foreach ($o in Get-Overlaps $changes $c.Branch | Where-Object { $_.File -eq $f }) { $marks += "重なり:$($o.Other)" }
                if ($marks.Count) { Write-Output "   ! $f  <$($marks -join ' / ')>" }
            }
            Write-Output ''
        }
        $stale = @($ledger.sessions | Where-Object { $_.status -ne 'merged' -and -not $changes.ContainsKey($_.branch) })
        foreach ($s in $stale) { Write-Output "台帳にあるがブランチが見つからない: $($s.branch)" }
    }

    'check-merge' {
        Test-MergeReady
        if ($script:mergeOk) { Write-Output '判定: マージしてよい（CI の結果は別に確かめる）。'; exit 0 }
        Write-Output '判定: まだマージしない。'
        exit 3
    }

    'merge' {
        if ($Branch -eq $BASE_BRANCH -or $Branch -eq 'HEAD') { Write-Error "マージする作業ブランチを -Branch で指定してください（いま: $Branch）。"; exit 1 }
        if (-not $MessageFile -or -not (Test-Path $MessageFile)) { Write-Error '-MessageFile にマージコミットのメッセージのファイルを指定してください。'; exit 1 }
        # 2つのセッションが同時にメインのチェックアウトでマージしないように、マージ専用のミューテックスを取る。
        $mergeMutex = New-Object Threading.Mutex($false, $MERGE_MUTEX_NAME)
        $acquired = $false
        try { $acquired = $mergeMutex.WaitOne(0) } catch [Threading.AbandonedMutexException] { $acquired = $true }
        if (-not $acquired) { Write-Output '断りました: ほかのセッションがいま master にマージしています。終わってから master を取り込み直し、やり直してください。'; $mergeMutex.Dispose(); exit 4 }
        $code = 0
        try {
            Test-MergeReady
            if (-not $script:mergeOk) { Write-Output '判定: まだマージしない。'; $code = 3 }
            # メインのチェックアウトが master にあり、追跡しているファイルに変更が無いときだけマージする。
            if ($code -eq 0) {
                $mainBranch = Invoke-Git $mainRoot @('branch', '--show-current')
                if ($mainBranch -ne $BASE_BRANCH) { Write-Output "NG  メインのチェックアウトが $BASE_BRANCH ではない（いま: $mainBranch）。進捗ログのタスクの途中かもしれないので、少し待ってやり直す。"; $code = 3 }
            }
            if ($code -eq 0) {
                $mainDirty = Invoke-Git $mainRoot @('status', '--porcelain', '--untracked-files=no')
                if ($mainDirty) { Write-Output 'NG  メインのチェックアウトに未コミットの変更がある。マージせずにユーザーに伝える。'; $mainDirty | ForEach-Object { Write-Output "      $_" }; $code = 3 }
            }
            if ($code -eq 0) {
                $msgPath = (Resolve-Path $MessageFile).Path
                & git -C $mainRoot merge --no-ff $Branch -F $msgPath
                if ($LASTEXITCODE -ne 0) {
                    & git -C $mainRoot merge --abort 2>$null
                    Write-Output 'NG  マージに失敗したので取り消した（git merge --abort）。メインのチェックアウトは元のまま。ユーザーに伝える。'
                    $code = 5
                }
            }
            if ($code -eq 0) {
                Invoke-WithLedgerLock {
                    $ledger = Read-Ledger $mainRoot
                    $s = $ledger.sessions | Where-Object { $_.branch -eq $Branch } | Select-Object -First 1
                    if ($s) { $s.status = 'merged' }
                    $ledger.locks = @($ledger.locks | Where-Object { $_.branch -ne $Branch })
                    Write-Ledger $mainRoot $ledger
                }
                Write-Output ''
                Write-Output "マージしました: $Branch -> $BASE_BRANCH（台帳の状態を merged にし、ロックを外した）"
                Write-Output "$BASE_BRANCH は push しない（$BASE_BRANCH の push は司令塔だけが行う）。マージしたブランチとマージコミットのハッシュを、司令塔のセッションに SendMessage で知らせる。"
            }
        } finally {
            $mergeMutex.ReleaseMutex()
            $mergeMutex.Dispose()
        }
        exit $code
    }

    'finish' {
        # 作業ブランチの worktree の中で実行する。ブランチを外して消すので、-Branch は使わない。
        $b = $repo.Branch
        if ($b -eq 'HEAD' -or $b -eq $BASE_BRANCH -or $repo.Top -eq $mainRoot) { Write-Error '作業ブランチの worktree の中で実行してください。'; exit 1 }
        & git -C $repo.Top merge-base --is-ancestor $b $BASE_BRANCH 2>$null
        if ($LASTEXITCODE -ne 0) { Write-Output "NG  $b は $BASE_BRANCH にまだ取り込まれていない。先に coord merge でマージする（PR なら、マージされた後にメインの $BASE_BRANCH へ origin/$BASE_BRANCH を取り込む）。"; exit 3 }
        $dirty = Invoke-Git $repo.Top @('status', '--porcelain')
        if ($dirty) { Write-Output 'NG  worktree に未コミットの変更がある。消さずにユーザーに尋ねる。'; $dirty | ForEach-Object { Write-Output "      $_" }; exit 3 }
        & git -C $repo.Top switch --detach -q
        if ($LASTEXITCODE -ne 0) { Write-Output 'NG  ブランチを外せなかった。'; exit 5 }
        & git -C $mainRoot branch -d $b
        if ($LASTEXITCODE -ne 0) { Write-Output "NG  ブランチ $b を消せなかった。"; exit 5 }
        Invoke-WithLedgerLock {
            $ledger = Read-Ledger $mainRoot
            $ledger.sessions = @($ledger.sessions | Where-Object { $_.branch -ne $b })
            $ledger.locks = @($ledger.locks | Where-Object { $_.branch -ne $b })
            Write-Ledger $mainRoot $ledger
        }
        Write-Output "ブランチ $b を外して消し、台帳から消しました。"
        if (Invoke-Git $mainRoot @('branch', '-r', '--list', "origin/$b")) {
            Write-Output "origin にも $b がある。消してよいとユーザーが決めていれば git -C `"$mainRoot`" push origin --delete $b を実行する。"
        }
        Write-Output 'この worktree のフォルダは、セッションのアーカイブの後に coord prune で消す（いま使っているフォルダは消せないため）。'
        Write-Output '最後に、ユーザーの了承を得て、このセッションをアーカイブする（archive_session の session_id に "self"）。'
    }

    'prune' {
        $wtRoot = (Join-Path $mainRoot '.claude/worktrees') -replace '\\', '/'
        $listed = @(Get-Worktrees $mainRoot | Where-Object { $_.Path -ne $mainRoot })
        $targets = @()
        foreach ($wt in $listed) {
            if ($wt.Branch -ne 'HEAD') { continue }
            & git -C $wt.Path merge-base --is-ancestor HEAD $BASE_BRANCH 2>$null
            $merged = ($LASTEXITCODE -eq 0)
            $dirty = Invoke-Git $wt.Path @('status', '--porcelain')
            if (-not $merged) { Write-Output "残す: $($wt.Path)（detached HEAD だが、$BASE_BRANCH に無いコミットがある。ユーザーに尋ねる）"; continue }
            if ($dirty) { Write-Output "残す: $($wt.Path)（未コミットの変更がある。ユーザーに尋ねる）"; continue }
            $targets += $wt.Path
        }
        # git worktree list に載っていない、.claude/worktrees の下のフォルダ（data・experiments のリンクだけが残ったものなど）。
        $orphans = @()
        if (Test-Path $wtRoot) {
            foreach ($d in Get-ChildItem -Directory -Force $wtRoot) {
                $p = $d.FullName -replace '\\', '/'
                if (@($listed | Where-Object { $_.Path -eq $p }).Count -eq 0) { $orphans += $p }
            }
        }
        if (-not $targets.Count -and -not $orphans.Count) { Write-Output '片付ける worktree はありません。'; exit 0 }
        foreach ($t in $targets) { Write-Output "消す: $t（detached HEAD、変更なし、$BASE_BRANCH に取り込み済み）" }
        foreach ($o in $orphans) { Write-Output "消す: $o（git worktree list に無いフォルダ。中が data・experiments のリンクだけなら消す）" }
        if (-not $Apply) { Write-Output ''; Write-Output '確かめるだけにしました。消すときは -Apply を付けて実行する。'; exit 0 }
        foreach ($t in $targets) {
            & git -C $mainRoot worktree remove $t
            if ($LASTEXITCODE -ne 0) { Write-Output "NG  消せなかった: $t（セッションがまだ使っているかもしれない）"; continue }
            Write-Output "消しました: $t"
            if (Test-Path $t) { $orphans += $t }
        }
        foreach ($o in $orphans) { Remove-LeftoverWorktreeFolder $o }
    }
}
