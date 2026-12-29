# sync.json 설정에 따라 저장소 파일을 Windchill에 맞추는 스크립트 (복사와 삭제)
param([switch]$Watch, [switch]$First, [switch]$Java, [switch]$List, [switch]$AllowDelete)
$ErrorActionPreference = 'Stop'
$repo = (Split-Path $PSScriptRoot).Replace('\', '/')
$name = Split-Path $repo -Leaf
$home2 = "$((Split-Path $repo).Replace('\', '/'))/eclipse/sync-$name"
$fileState = "$home2/files.tsv"

function Say($text, $color = 'Gray') { Write-Host "$(Get-Date -Format 'HH:mm:ss') $text" -ForegroundColor $color }

function Copy-One($from, $to) {
    [void][IO.Directory]::CreateDirectory((Split-Path $to))
    for ($i = 1; ; $i++) {
        try {
            if ([IO.File]::Exists($to)) { [IO.File]::SetAttributes($to, 'Normal') }
            [IO.File]::Copy($from, $to, $true); return
        } catch { if ($i -ge 4) { throw }; Start-Sleep -Milliseconds 500 }
    }
}

function Read-Config {
    $c = [IO.File]::ReadAllText("$repo/sync.json") | ConvertFrom-Json
    $w = [IO.Path]::GetFullPath("$repo/$($c.target)").Replace('\', '/').TrimEnd('/')
    if (![IO.File]::Exists("$w/codebase/wt.properties")) { throw "sync.json의 target이 Windchill 폴더가 아닙니다. $w" }
    $maps = @(foreach ($f in $c.folders) {
        $src = [IO.Path]::GetFullPath("$repo/$($f.from)").Replace('\', '/').TrimEnd('/')
        $dst = [IO.Path]::GetFullPath("$w/$($f.to)").Replace('\', '/').TrimEnd('/')
        if (!$f.from -or !$f.to -or !$src.StartsWith("$repo/") -or !$dst.StartsWith("$w/")) { throw "sync.json의 from은 저장소 안, to는 Windchill 안이어야 합니다. $($f.from) → $($f.to)" }
        [pscustomobject]@{ id = $f.from; src = $src; dst = $dst; skip = @($c.exclude) + @($f.exclude) | Where-Object { $_ } }
    })
    $max = if ($null -ne $c.maxDelete) { [int]$c.maxDelete } else { 20 }
    [pscustomobject]@{ w = $w; maps = $maps; max = $max }
}

function Sync-All($c, $maps, $stateFile, $isJava) {
    # 상태 파일: 대상 경로, 원본 시각, own(직접 만든 파일) 또는 orig(원래 있던 파일을 덮어씀), 설정 이름, 하위 경로
    $state = @{}
    if ([IO.File]::Exists($stateFile)) {
        foreach ($l in [IO.File]::ReadAllLines($stateFile)) { $p = $l.Split("`t"); if ($p.Count -eq 5) { $state[$p[0]] = $p } }
    }
    $copy = [Collections.ArrayList]::new(); $seen = @{}; $ready = @{}
    foreach ($m in $maps) {
        if (![IO.Directory]::Exists($m.src)) { continue }
        $ready[$m.id] = $m
        foreach ($f in [IO.Directory]::EnumerateFiles($m.src, '*', 'AllDirectories')) {
            $rel = $f.Replace('\', '/').Substring($m.src.Length + 1)
            $leaf = Split-Path $rel -Leaf
            if ($m.skip | Where-Object { $leaf -like $_ -or $rel -like $_ }) { continue }
            $to = "$($m.dst)/$rel"; $seen[$to] = 1
            $stamp = "$([IO.File]::GetLastWriteTimeUtc($f).Ticks)"
            if ($state[$to] -and $state[$to][1] -eq $stamp -and [IO.File]::Exists($to)) { continue }
            [void]$copy.Add(@($f, $to, $stamp, $m.id, $rel))
        }
    }
    $delete = @(foreach ($k in @($state.Keys)) {
        $e = $state[$k]; $m = $ready[$e[3]]
        if ($seen[$k] -or !$m -or [IO.File]::Exists("$($m.src)/$($e[4])")) { continue }
        if ($isJava) {
            $base = ($e[4] -replace '\.class$', '') -replace '\$.*$', ''
            if ([IO.File]::Exists("$repo/src/$base.java") -or [IO.File]::Exists("$($c.w)/src_gen/$base.java")) { continue }
            if ([IO.File]::Exists("$($m.dst)/$($base -replace '/_([^/]+)$', '/$1').ClassInfo.ser")) { if (!$List) { Say "모델 클래스는 자동으로 지우지 않습니다: $($e[4])" Yellow }; continue }
        }
        $k
    })
    if ($List) {
        foreach ($x in $copy) { "복사 $($x[1])" }
        foreach ($k in $delete) { if ($state[$k][2] -eq 'orig') { "원본으로 되돌림 $k" } else { "삭제 $k" } }
        "목록 끝. 복사 $($copy.Count)개, 삭제 $($delete.Count)개. 아무것도 바꾸지 않았습니다."; return
    }
    $bad = 0
    foreach ($x in $copy) {
        $from, $to, $stamp, $id, $rel = $x
        try {
            $kind = if ($state[$to]) { $state[$to][2] } else { 'own' }
            $same = $false
            if ([IO.File]::Exists($to)) {
                if (!$state[$to] -and !$isJava) {
                    $kind = 'orig'; $keep = "$home2/original/$($to.Substring($c.w.Length + 1))"
                    if (![IO.File]::Exists($keep)) { Copy-One $to $keep }
                }
                $same = (Get-FileHash -LiteralPath $from).Hash -eq (Get-FileHash -LiteralPath $to).Hash
            }
            if (!$same) { Copy-One $from $to; Say "복사 $id/$rel" Green }
            $state[$to] = @($to, $stamp, $kind, $id, $rel)
        } catch { $bad++; Say "복사 실패 $id/$rel | $($_.Exception.Message)" Red }
    }
    if ($delete.Count -gt $c.max -and !$AllowDelete) {
        Say "삭제할 파일이 $($delete.Count)개라 멈췄습니다. 목록을 확인하고 '많은 파일 삭제' 작업을 실행하세요." Yellow
    } else {
        $trash = "$home2/removed/$(Get-Date -Format 'yyyyMMdd-HHmmss')"
        foreach ($k in $delete) {
            $e = $state[$k]; $sub = $k.Substring($c.w.Length + 1)
            try {
                if ([IO.File]::Exists($k)) { Copy-One $k "$trash/$sub" }
                if ($e[2] -eq 'orig') { Copy-One "$home2/original/$sub" $k; Say "원본으로 되돌림 $($e[3])/$($e[4])" Cyan }
                else { if ([IO.File]::Exists($k)) { [IO.File]::Delete($k) }; Say "삭제 $($e[3])/$($e[4])" Cyan }
                $state.Remove($k)
            } catch { $bad++; Say "삭제 실패 $($e[3])/$($e[4]) | $($_.Exception.Message)" Red }
        }
    }
    [void][IO.Directory]::CreateDirectory($home2)
    [IO.File]::WriteAllLines("$stateFile.new", [string[]]@($state.Values | ForEach-Object { $_ -join "`t" }))
    if ([IO.File]::Exists($stateFile)) { [IO.File]::Delete($stateFile) }
    [IO.File]::Move("$stateFile.new", $stateFile)
    if ($bad) { Say "${bad}개를 처리하지 못했습니다." Red }
}

if ($Java) {
    $c = Read-Config
    $m = [pscustomobject]@{ id = 'java'; src = "$($c.w)/eclipse_codebase"; dst = "$($c.w)/codebase"; skip = @('.vscode/*') }
    Sync-All $c @($m) "$home2/java.tsv" $true
    if (!$List) { Say 'Java 맞추기 끝' }
    return
}
if ($List) { $c = Read-Config; Sync-All $c $c.maps $fileState $false; return }
if (!$Watch) {
    if (![IO.File]::Exists($fileState) -and !$First) { throw '처음 한 번은 -List로 목록을 확인한 뒤 -First로 실행하세요.' }
    $c = Read-Config; Sync-All $c $c.maps $fileState $false; Say '맞추기 끝'; return
}

# 감시: 저장소가 바뀌면 설정에 따라 맞춘다
$mutex = [Threading.Mutex]::new($false, "windchill-sync-$name")
if (!$mutex.WaitOne(0)) { '이미 다른 창에서 자동 맞추기가 실행 중입니다.'; return }
$fsw = [IO.FileSystemWatcher]::new($repo)
$fsw.IncludeSubdirectories = $true; $fsw.InternalBufferSize = 65536
$fsw.NotifyFilter = 'FileName, DirectoryName, LastWrite'
foreach ($e in 'Created', 'Changed', 'Renamed', 'Deleted', 'Error') { Register-ObjectEvent $fsw $e -SourceIdentifier "sync.$e" }
$fsw.EnableRaisingEvents = $true
$run = $true; $told = $false
Say "자동 맞추기 실행 중. 설정 파일 $repo/sync.json" Green
while ($true) {
    if ($run) {
        try {
            $c = Read-Config
            $any = [IO.File]::Exists($fileState) -or !($c.maps | Where-Object { [IO.Directory]::Exists($_.src) -and @([IO.Directory]::EnumerateFiles($_.src, '*', 'AllDirectories') | Select-Object -First 1).Count })
            if ($any) { Sync-All $c $c.maps $fileState $false; $told = $false }
            elseif (!$told) { Say "아직 처음 복사를 하지 않았습니다. '처음 복사' 작업을 실행하면 자동 맞추기가 시작됩니다." Yellow; $told = $true }
        } catch { Say "멈춤: $($_.Exception.Message)" Red }
    }
    $null = Wait-Event
    Start-Sleep -Milliseconds 500
    $run = $false
    foreach ($ev in @(Get-Event)) {
        Remove-Event -EventIdentifier $ev.EventIdentifier
        if ($ev.SourceIdentifier -eq 'sync.Error') { $run = $true; continue }
        $p = $ev.SourceEventArgs.FullPath.Replace('\', '/')
        if ($p -notlike "$repo/.git/*" -and $p -notlike "$repo/src/*" -and $p -notlike "$repo/cust_Windchill_src/*") { $run = $true }
    }
}