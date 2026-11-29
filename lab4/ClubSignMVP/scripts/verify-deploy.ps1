# =====================================================================
# verify-deploy.ps1 —— 部署后自动验证（实验七加固点）
# 逐项断言：容器活着 / WAR 解压了 / 数据库通了 / 业务页可访问 / 编码过滤器生效
#
# 用法：.\scripts\verify-deploy.ps1 -BaseUrl http://localhost:8080/ClubSignMVP
# 退出码：0 = 全部通过；1 = 有失败项（可直接接进 CI 或部署流水线）
# =====================================================================
param(
    [string]$BaseUrl = "http://localhost:8080/ClubSignMVP",
    [switch]$SkipBusinessWrite
)

$ErrorActionPreference = "Stop"
$failed = 0
$rows = @()

function Check($name, $url, $expected, $scriptBlock) {
    try {
        $r = & $scriptBlock
        if ($r.Ok) {
            $script:rows += [pscustomobject]@{ 检查项 = $name; 期望 = $expected; 实测 = $r.Detail; 结果 = "PASS" }
        } else {
            $script:failed++
            $script:rows += [pscustomobject]@{ 检查项 = $name; 期望 = $expected; 实测 = $r.Detail; 结果 = "FAIL" }
        }
    } catch {
        $script:failed++
        $script:rows += [pscustomobject]@{ 检查项 = $name; 期望 = $expected; 实测 = $_.Exception.Message; 结果 = "FAIL" }
    }
}

Write-Host "验证目标：$BaseUrl" -ForegroundColor Cyan

# 1. 健康检查端点：200 且 status=UP（同时证明 WAR 已解压、DB 可连）
Check "健康检查 /health" "$BaseUrl/health" "200 + status=UP" {
    # 首次访问要初始化连接，给 20 秒并重试一次
    $resp = $null
    foreach ($i in 1..2) {
        try { $resp = Invoke-WebRequest -Uri "$BaseUrl/health" -UseBasicParsing -TimeoutSec 20; break }
        catch { if ($i -eq 2) { throw } ; Start-Sleep -Seconds 2 }
    }
    $body = $resp.Content | ConvertFrom-Json
    [pscustomobject]@{ Ok = ($resp.StatusCode -eq 200 -and $body.status -eq 'UP'); Detail = "HTTP $($resp.StatusCode), status=$($body.status), db=$($body.db.status)/$($body.db.latencyMs)ms, container=$($body.servletContainer)" }
}

# 2. 活动列表页：200
Check "活动列表 /activity/list" "$BaseUrl/activity/list" "200" {
    $resp = Invoke-WebRequest -Uri "$BaseUrl/activity/list" -UseBasicParsing -TimeoutSec 10
    [pscustomobject]@{ Ok = ($resp.StatusCode -eq 200); Detail = "HTTP $($resp.StatusCode), 长度 $($resp.Content.Length) 字节" }
}

# 3. 详情页：200 且含“报名”表单（证明 JSTL 标签解析正常，不是 500）
Check "活动详情 /activity/detail?id=1" "$BaseUrl/activity/detail?id=1" "200 + 含报名表单" {
    $resp = Invoke-WebRequest -Uri "$BaseUrl/activity/detail?id=1" -UseBasicParsing -TimeoutSec 10
    [pscustomobject]@{ Ok = ($resp.StatusCode -eq 200 -and $resp.Content -match 'signup/submit'); Detail = "HTTP $($resp.StatusCode), 含 signup/submit=" + ($resp.Content -match 'signup/submit') }
}

# 4. 编码过滤器：首页中文不乱码（出现“社团”字样）
Check "中文编码过滤器" "$BaseUrl/" "200 + 中文正常" {
    $resp = Invoke-WebRequest -Uri "$BaseUrl/" -UseBasicParsing -TimeoutSec 10
    [pscustomobject]@{ Ok = ($resp.StatusCode -eq 200 -and $resp.Content -match '社团'); Detail = "HTTP $($resp.StatusCode), 含中文=" + ($resp.Content -match '社团') }
}

# 5. 上下文路径正确性：错误的上下文应返回 404（证明部署在预期路径下）
Check "错误上下文返回 404" "$BaseUrl-NotExist/health" "404" {
    try {
        $resp = Invoke-WebRequest -Uri "$BaseUrl-NotExist/health" -UseBasicParsing -TimeoutSec 10
        [pscustomobject]@{ Ok = $false; Detail = "意外返回 HTTP $($resp.StatusCode)" }
    } catch {
        $code = $_.Exception.Response.StatusCode.value__
        [pscustomobject]@{ Ok = ($code -eq 404); Detail = "HTTP $code" }
    }
}

# 6. 业务冒烟（可选写库）：报名提交应 302 跳回详情
if (-not $SkipBusinessWrite) {
    Check "报名提交 POST /signup/submit" "$BaseUrl/signup/submit" "302 -> detail?msg=ok" {
        # 学号必须 11 位（业务规则），用 99999+HHmmss 生成一次性学号
        $no = "99999" + (Get-Date -Format 'HHmmss')
        # 一次请求同时拿状态码与 Location：用 -D 把响应头写进临时文件，避免 -w 输出解析歧义
        $hdr = Join-Path $env:TEMP ("verify_" + $no + ".txt")
        & curl.exe -s -o NUL -D $hdr -X POST --data "activityId=1&studentNo=$no&studentName=verify" "$BaseUrl/signup/submit"
        $head = Get-Content -LiteralPath $hdr -Raw
        Remove-Item -LiteralPath $hdr -Force
        $code = ([regex]::Match($head, 'HTTP/1\.1 (\d{3})')).Groups[1].Value
        $loc = ([regex]::Match($head, '(?im)^Location:\s*(.+)$')).Groups[1].Value.Trim()
        [pscustomobject]@{ Ok = ($code -eq '302' -and $loc -match 'msg=ok'); Detail = "HTTP $code, Location=$loc" }
    }
}

foreach ($r in $rows) {
    if ($r.结果 -eq "PASS") {
        Write-Host ("[PASS] {0} —— {1}" -f $r.检查项, $r.实测) -ForegroundColor Green
    } else {
        Write-Host ("[FAIL] {0} —— {1}（期望：{2}）" -f $r.检查项, $r.实测, $r.期望) -ForegroundColor Red
    }
}
if ($failed -eq 0) {
    Write-Host "结论：全部通过（$($rows.Count) 项），退出码 0" -ForegroundColor Green
    exit 0
} else {
    Write-Host "结论：$failed 项失败（共 $($rows.Count) 项），退出码 1，请对照 DEPLOY.md 第 11 节故障分支排查" -ForegroundColor Red
    exit 1
}
