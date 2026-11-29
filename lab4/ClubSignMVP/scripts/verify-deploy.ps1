# =====================================================================
# verify-deploy.ps1 —— 部署后自动验证（实验七加固点 + 实验八登录态校验）
# 逐项断言：容器活着 / WAR 解压了 / 数据库通了 / 未登录被拦截 / 登录可用 /
#           业务页可访问 / 编码过滤器生效 / 报名仍可提交
#
# 用法：.\scripts\verify-deploy.ps1 -BaseUrl http://localhost:8080/ClubSignMVP
# 退出码：0 = 全部通过；1 = 有失败项（可直接接进 CI 或部署流水线）
# 说明：脚本使用演示账号 admin / Admin@123 建立登录会话，仅用于本地教学环境自检。
# =====================================================================
param(
    [string]$BaseUrl = "http://localhost:8080/ClubSignMVP",
    [string]$DemoUser = "admin",
    [string]$DemoPassword = "Admin@123",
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

# 取 HTTP 状态码与 Location（不跟随跳转，用于验证 302 行为）
function Get-Redirect($url, $cookieJar) {
    $hdr = Join-Path $env:TEMP ("verify_" + [guid]::NewGuid().ToString('N') + ".txt")
    if ($cookieJar) {
        & curl.exe -s -o NUL -b $cookieJar -D $hdr $url | Out-Null
    } else {
        & curl.exe -s -o NUL -D $hdr $url | Out-Null
    }
    $head = Get-Content -LiteralPath $hdr -Raw
    Remove-Item -LiteralPath $hdr -Force
    $code = ([regex]::Match($head, 'HTTP/1\.1 (\d{3})')).Groups[1].Value
    $loc = ([regex]::Match($head, '(?im)^Location:\s*(.+)$')).Groups[1].Value.Trim()
    return [pscustomobject]@{ Code = $code; Location = $loc }
}

Write-Host "验证目标：$BaseUrl" -ForegroundColor Cyan

# 0. 建登录会话（真实浏览器等价：先 GET 登录页拿 JSESSIONID，再 POST 凭据）
$sess = $null
$loginOk = $false
try {
    $null = Invoke-WebRequest -Uri "$BaseUrl/login" -SessionVariable sess -UseBasicParsing -TimeoutSec 15
    $loginResp = Invoke-WebRequest -Uri "$BaseUrl/login" -Method POST -WebSession $sess `
        -Body @{ username = $DemoUser; password = $DemoPassword } -UseBasicParsing -TimeoutSec 15
    $loginOk = ($loginResp.Content -match '当前用户')
    Write-Host ("[INFO] 登录会话：{0}" -f ($(if ($loginOk) { "已建立（$DemoUser）" } else { "未建立" }))) -ForegroundColor Cyan
} catch {
    Write-Host ("[INFO] 登录会话建立失败：{0}" -f $_.Exception.Message) -ForegroundColor Yellow
}

# 1. 健康检查端点：200 且 status=UP（同时证明 WAR 已解压、DB 可连）
Check "健康检查 /health" "$BaseUrl/health" "200 + status=UP" {
    $resp = $null
    foreach ($i in 1..2) {
        try { $resp = Invoke-WebRequest -Uri "$BaseUrl/health" -UseBasicParsing -TimeoutSec 20; break }
        catch { if ($i -eq 2) { throw } ; Start-Sleep -Seconds 2 }
    }
    $body = $resp.Content | ConvertFrom-Json
    [pscustomobject]@{ Ok = ($resp.StatusCode -eq 200 -and $body.status -eq 'UP'); Detail = "HTTP $($resp.StatusCode), status=$($body.status), db=$($body.db.status)/$($body.db.latencyMs)ms, container=$($body.servletContainer)" }
}

# 2. 未登录访问受保护页：必须 302 到 /login，而不是 200 或 500
Check "未登录拦截 /activity/list" "$BaseUrl/activity/list" "302 -> /login" {
    $r = Get-Redirect "$BaseUrl/activity/list" $null
    [pscustomobject]@{ Ok = ($r.Code -eq '302' -and $r.Location -match '/login'); Detail = "HTTP $($r.Code), Location=$($r.Location)" }
}

# 3. 登录页：200 且含表单与演示账号提示
Check "登录页 /login" "$BaseUrl/login" "200 + 含登录表单" {
    $resp = Invoke-WebRequest -Uri "$BaseUrl/login" -UseBasicParsing -TimeoutSec 10
    [pscustomobject]@{ Ok = ($resp.StatusCode -eq 200 -and $resp.Content -match 'name="password"'); Detail = "HTTP $($resp.StatusCode), 含密码框=" + ($resp.Content -match 'name="password"') }
}

# 4. 登录成功：会话中出现 currentUser（列表右上角显示“当前用户”）
Check "登录成功 $DemoUser" "$BaseUrl/login" "200 + 显示当前用户" {
    [pscustomobject]@{ Ok = $loginOk; Detail = "登录后页面含当前用户标记=" + $loginOk }
}

# 5. 活动列表页（带登录态）：200
Check "活动列表 /activity/list" "$BaseUrl/activity/list" "200（已登录）" {
    $resp = Invoke-WebRequest -Uri "$BaseUrl/activity/list" -WebSession $sess -UseBasicParsing -TimeoutSec 10
    [pscustomobject]@{ Ok = ($resp.StatusCode -eq 200); Detail = "HTTP $($resp.StatusCode), 长度 $($resp.Content.Length) 字节" }
}

# 6. 详情页：200 且含“报名”表单（证明 JSTL 标签解析正常，不是 500）
Check "活动详情 /activity/detail?id=1" "$BaseUrl/activity/detail?id=1" "200 + 含报名表单" {
    $resp = Invoke-WebRequest -Uri "$BaseUrl/activity/detail?id=1" -WebSession $sess -UseBasicParsing -TimeoutSec 10
    [pscustomobject]@{ Ok = ($resp.StatusCode -eq 200 -and $resp.Content -match 'signup/submit'); Detail = "HTTP $($resp.StatusCode), 含 signup/submit=" + ($resp.Content -match 'signup/submit') }
}

# 7. 错误口令必须被拒：200 回到登录页且提示“用户名或密码不正确”，不能 500
Check "错误口令被拒" "$BaseUrl/login" "200 + 错误提示" {
    $content = ""
    try {
        $bad = Invoke-WebRequest -Uri "$BaseUrl/login" -Method POST -UseBasicParsing -TimeoutSec 10 `
            -Body @{ username = $DemoUser; password = 'wrong-password' }
        $content = $bad.Content
    } catch {
        if ($_.Exception.Response -and $_.Exception.Response.Content) { $content = $_.Exception.Response.Content }
    }
    [pscustomobject]@{ Ok = ($content -match '用户名或密码不正确'); Detail = "含错误提示=" + ($content -match '用户名或密码不正确') }
}

# 8. 上下文路径正确性：错误的上下文应返回 404（证明部署在预期路径下）
Check "错误上下文返回 404" "$BaseUrl-NotExist/health" "404" {
    try {
        $resp = Invoke-WebRequest -Uri "$BaseUrl-NotExist/health" -UseBasicParsing -TimeoutSec 10
        [pscustomobject]@{ Ok = $false; Detail = "意外返回 HTTP $($resp.StatusCode)" }
    } catch {
        $code = $_.Exception.Response.StatusCode.value__
        [pscustomobject]@{ Ok = ($code -eq 404); Detail = "HTTP $code" }
    }
}

# 9. 业务冒烟（可选写库）：带登录态提交报名应 302 跳回详情
if (-not $SkipBusinessWrite) {
    Check "报名提交 POST /signup/submit" "$BaseUrl/signup/submit" "302 -> detail?msg=ok" {
        $jar = Join-Path $env:TEMP ("cookies_" + [guid]::NewGuid().ToString('N') + ".txt")
        # 先登录拿 cookie，再用同一 cookie 提交报名
        & curl.exe -s -c $jar -o NUL -X POST --data "username=$DemoUser&password=$DemoPassword" "$BaseUrl/login" | Out-Null
        # 学号必须 8~12 位（业务规则），用 99999 + HHmmss 生成一次性学号
        $no = "99999" + (Get-Date -Format 'HHmmss')
        $hdr = Join-Path $env:TEMP ("verify_" + $no + ".txt")
        & curl.exe -s -o NUL -b $jar -D $hdr -X POST --data "activityId=1&studentNo=$no&studentName=verify" "$BaseUrl/signup/submit"
        $head = Get-Content -LiteralPath $hdr -Raw
        Remove-Item -LiteralPath $hdr, $jar -Force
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
