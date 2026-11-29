# =====================================================================
# deploy.ps1 —— ClubSignMVP 一键构建 + 部署（JavaEE8 + Tomcat 9）
# 实验七加固：上下文路径、端口、数据库连接全部外置，不再写死在代码里
#
# 用法：
#   .\scripts\deploy.ps1                                  # 默认 /ClubSignMVP
#   .\scripts\deploy.ps1 -ContextPath ClubSignCheck       # 换上下文路径（同一台 Tomcat 可并存）
#   .\scripts\deploy.ps1 -DbUrl "jdbc:mysql://localhost:3306/club_sign_mvp?..."
#
# 说明：不删除已有部署目录，只覆盖文件；上下文路径由参数决定，无需改 web.xml。
# =====================================================================
param(
    [string]$ContextPath = "ClubSignMVP",
    [string]$ProjectDir  = "D:\eclipse-workspace\ClubSignMVP",
    [string]$JdkHome     = "D:\Java\jdk1.8.0_504",
    [string]$CatalinaHome= "D:\apache-tomcat-9.0.121",
    [string]$DbUrl       = "",
    [string]$DbUser      = "",
    [string]$DbPassword  = "",
    [switch]$SkipStart
)

$ErrorActionPreference = "Stop"

function Write-Step($msg) { Write-Host "[deploy] $msg" -ForegroundColor Cyan }

# ---- 0. 环境校验：JDK 必须是 8，Tomcat 必须是 9 ----
$javaExe = Join-Path $JdkHome "bin\java.exe"
if (-not (Test-Path $javaExe)) { throw "找不到 JDK：$JdkHome" }
$javaVer = (& $javaExe -version 2>&1 | Select-Object -First 1)
if ($javaVer -notmatch '1\.8') { throw "JDK 版本不是 1.8，当前：$javaVer（必须是 JDK 8）" }
$serverXml = Join-Path $CatalinaHome "conf\server.xml"
if (-not (Test-Path $serverXml)) { throw "找不到 Tomcat：$CatalinaHome" }
$tomcatVer = (cmd.exe /c "cd /d `"$CatalinaHome\bin`" && version.bat" 2>&1 | Select-String 'Server version:' | Select-Object -First 1) -as [string]
if ($tomcatVer -notmatch '9\.') { throw "Tomcat 版本不是 9.x，当前：$tomcatVer（Tomcat 10+ 为 jakarta 命名空间，编译不过）" }
Write-Step "JDK  : $javaVer"
Write-Step "Tomcat: $tomcatVer"

# ---- 1. 编译 ----
$classes = Join-Path $ProjectDir "build\classes"
if (Test-Path $classes) { Remove-Item -Recurse -Force $classes }
New-Item -ItemType Directory -Force -Path $classes | Out-Null
$files = Get-ChildItem (Join-Path $ProjectDir "src") -Recurse -Filter *.java | ForEach-Object { $_.FullName }
$cp = (Join-Path $CatalinaHome "lib\servlet-api.jar") + ";" +
      (Join-Path $CatalinaHome "lib\jsp-api.jar") + ";" +
      (Join-Path $ProjectDir "WebContent\WEB-INF\lib\mysql-connector-j-8.0.33.jar")
& (Join-Path $JdkHome "bin\javac.exe") -encoding UTF-8 -source 1.8 -target 1.8 -cp $cp -d $classes $files
if ($LASTEXITCODE -ne 0) { throw "javac 编译失败，退出码 $LASTEXITCODE" }
$classCount = (Get-ChildItem $classes -Recurse -Filter *.class).Count
Write-Step "编译完成：$classCount 个 .class（major version 52）"

# ---- 2. 部署（exploded），上下文路径来自参数 ----
$dst = Join-Path $CatalinaHome "webapps\$ContextPath"
New-Item -ItemType Directory -Force -Path $dst | Out-Null
Copy-Item -Path (Join-Path $ProjectDir "WebContent\*") -Destination $dst -Recurse -Force
New-Item -ItemType Directory -Force -Path (Join-Path $dst "WEB-INF\classes") | Out-Null
Copy-Item -Path "$classes\*" -Destination (Join-Path $dst "WEB-INF\classes") -Recurse -Force

# ---- 3. 配置：不写死口令；有 db.properties 就复制，没有就复制模板 ----
$propSrc = Join-Path $ProjectDir "src\db.properties"
if (-not (Test-Path $propSrc)) { $propSrc = Join-Path $ProjectDir "src\db.properties.template" }
$propDst = Join-Path $dst "WEB-INF\classes\db.properties"
Copy-Item -Path $propSrc -Destination $propDst -Force
Write-Step "部署目录：$dst"
Write-Step "配置来源：$propSrc"

# 若显式传入 -DbUrl，则把连接串写进本上下文的配置文件（用于故障注入/多环境并存验证）
if ($DbUrl) {
    $lines = Get-Content -LiteralPath $propDst
    $lines = $lines -replace '^jdbc\.url=.*', ("jdbc.url=" + $DbUrl)
    if ($DbUser) { $lines = $lines -replace '^jdbc\.username=.*', ("jdbc.username=" + $DbUser) }
    if ($DbPassword) { $lines = $lines -replace '^jdbc\.password=.*', ("jdbc.password=" + $DbPassword) }
    Set-Content -LiteralPath $propDst -Value $lines -Encoding UTF8
    Write-Step "已按 -DbUrl 覆盖本上下文 jdbc.url"
}

# ---- 4. 生成启动脚本，把外置参数以环境变量的形式注入 Tomcat 进程 ----
if ($SkipStart) {
    Write-Step "已指定 -SkipStart：跳过启动（由已在运行的 Tomcat 自动部署新上下文）"
    return
}
$startScript = Join-Path $ProjectDir "scripts\start-tomcat.ps1"
& $startScript -HttpPort 8080 -ContextPath $ContextPath -JdkHome $JdkHome -CatalinaHome $CatalinaHome `
    -DbUrl $DbUrl -DbUser $DbUser -DbPassword $DbPassword
