# =====================================================================
# start-tomcat.ps1 —— 用环境变量配置启动 Tomcat 9（端口/数据库连接全部外置）
# 实验七加固：server.xml 里的端口不再手改，由 -HttpPort 决定（改前自动备份）
#
# 用法：
#   .\scripts\start-tomcat.ps1 -HttpPort 8081
#   .\scripts\start-tomcat.ps1 -DbUrl "jdbc:mysql://localhost:3306/club_sign_mvp?..." -DbPassword "..."
# =====================================================================
param(
    [int]$HttpPort = 8080,
    [string]$ContextPath = "ClubSignMVP",
    [string]$JdkHome = "D:\Java\jdk1.8.0_504",
    [string]$CatalinaHome = "D:\apache-tomcat-9.0.121",
    [string]$DbUrl = "",
    [string]$DbUser = "",
    [string]$DbPassword = ""
)

$ErrorActionPreference = "Stop"
function Write-Step($msg) { Write-Host "[start] $msg" -ForegroundColor Cyan }

# ---- 1. 端口外置：按需改写 server.xml 的 HTTP Connector 端口（带备份） ----
$serverXml = Join-Path $CatalinaHome "conf\server.xml"
$bak = Join-Path $CatalinaHome "conf\server.xml.bak-lab7"
$xml = Get-Content -LiteralPath $serverXml -Raw -Encoding UTF8
$m = [regex]::Match($xml, '<Connector port="(\d+)" protocol="HTTP/1.1"')
if (-not $m.Success) { throw "server.xml 中未找到 HTTP Connector，无法设置端口" }
$currentPort = [int]$m.Groups[1].Value
if ($currentPort -ne $HttpPort) {
    if (-not (Test-Path $bak)) { Copy-Item $serverXml $bak -Force }
    $xml = [regex]::Replace($xml, '(<Connector port=")\d+(" protocol="HTTP/1.1")', ('${1}' + $HttpPort + '${2}'))
    Set-Content -LiteralPath $serverXml -Value $xml -Encoding UTF8
    Write-Step "server.xml 端口 $currentPort -> $HttpPort（备份：server.xml.bak-lab7）"
} else {
    Write-Step "server.xml 端口已是 $HttpPort，无需改动"
}

# ---- 2. 占用检查：端口被别的进程占住时直接给出 PID，不再让 Tomcat 静默失败 ----
$conn = Get-NetTCPConnection -LocalPort $HttpPort -State Listen -ErrorAction SilentlyContinue
if ($conn) {
    $p = Get-Process -Id $conn[0].OwningProcess -ErrorAction SilentlyContinue
    Write-Step "警告：端口 $HttpPort 已被 $($p.ProcessName)（PID $($p.Id)）占用，请先停止或换端口 -HttpPort 8081"
    throw "端口 $HttpPort 被占用"
}

# ---- 3. 环境变量注入（DB 口令不落到磁盘上的 properties 文件里） ----
# 关键：系统 JAVA_HOME 可能是 JDK 24（本机实测为 D:\jdk-24），catalina.bat 会优先捡它，
# 必须显式指向 JDK 8，否则 Tomcat 9 跑在 JVM 24 上（JSP 编译/字节码校验都会出问题）。
$env:JAVA_HOME = $JdkHome
$env:JRE_HOME = $JdkHome
$env:CATALINA_HOME = $CatalinaHome
$env:CLUBSIGN_CONTEXT = $ContextPath
if ($DbUrl) { $env:CLUBSIGN_DB_URL = $DbUrl }
if ($DbUser) { $env:CLUBSIGN_DB_USERNAME = $DbUser }
if ($DbPassword) { $env:CLUBSIGN_DB_PASSWORD = $DbPassword }

# ---- 4. 后台启动，日志落到 logs\console-lab7.log（stdout）与 console-lab7.err（stderr，Tomcat 控制台信息走这里） ----
$log = Join-Path $CatalinaHome "logs\console-lab7.log"
$errLog = Join-Path $CatalinaHome "logs\console-lab7.err"
$proc = Start-Process -FilePath (Join-Path $CatalinaHome "bin\catalina.bat") -ArgumentList "run" `
    -WindowStyle Hidden -RedirectStandardOutput $log -RedirectStandardError $errLog -PassThru
Write-Step "Tomcat 已启动，PID $($proc.Id)，日志：$log"

# ---- 5. 等待端口就绪（最多 60 秒） ----
$deadline = (Get-Date).AddSeconds(60)
do {
    Start-Sleep -Milliseconds 800
    $ok = Get-NetTCPConnection -LocalPort $HttpPort -State Listen -ErrorAction SilentlyContinue
} while (-not $ok -and (Get-Date) -lt $deadline)
if (-not $ok) { throw "Tomcat 在 60 秒内未监听 $HttpPort，请查看 $log" }

$startup = $null; $jvmLine = $null
foreach ($f in @($log, $errLog)) {
    if (-not (Test-Path $f)) { continue }
    if (-not $startup) { $startup = Select-String -LiteralPath $f -Pattern 'Server startup in' -ErrorAction SilentlyContinue | Select-Object -Last 1 }
    if (-not $jvmLine) { $jvmLine = Select-String -LiteralPath $f -Pattern 'JVM Version' -ErrorAction SilentlyContinue | Select-Object -Last 1 }
}
if ($jvmLine) { Write-Step $jvmLine.Line.Trim() }
if ($startup) { Write-Step "端口 $HttpPort 已监听；$($startup.Line.Trim())" } else { Write-Step "端口 $HttpPort 已监听（未取到 startup 行，见 $errLog）" }
Write-Step "访问入口：http://localhost:$HttpPort/$ContextPath/health"
