param(
    [ValidateSet('menu', 'install', 'update', 'start', 'stop', 'restart', 'edit', 'status', 'remove')]
    [string]$Action = 'menu'
)

$ErrorActionPreference = 'Stop'
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

# ======================== 基础路径与常量 ========================
$ServiceName   = 'Mihomo'
$NssmDir       = 'C:\Program Files\Nssm'
$NssmExe       = Join-Path $NssmDir 'nssm.exe'
$MihomoDir     = 'C:\Program Files\Mihomo'
$MihomoExe     = Join-Path $MihomoDir 'Mihomo.exe'
$MihomoConfig  = Join-Path $MihomoDir 'config.yaml'
$MihomoHomeDir = 'C:\Windows\System32\config\systemprofile\.config\mihomo'
$ScriptDir     = Split-Path -Parent $MyInvocation.MyCommand.Path

$NssmZipUrl        = 'https://nssm.cc/release/nssm-2.24.zip'
$MihomoReleaseBase = 'https://github.com/MetaCubeX/mihomo/releases/download/Prerelease-Alpha'
$GeoReleaseBase    = 'https://github.com/MetaCubeX/meta-rules-dat/releases/download/latest'

# ======================== 管理员权限检查 ========================
function Ensure-Admin {
    $identity  = [Security.Principal.WindowsIdentity]::GetCurrent()
    $principal = New-Object Security.Principal.WindowsPrincipal($identity)
    if (-not $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
        Write-Host '[*] 正在请求管理员权限...' -ForegroundColor Yellow
        $argList = "-NoProfile -ExecutionPolicy Bypass -File `"$PSCommandPath`" -Action $Action"
        Start-Process powershell.exe -Verb RunAs -ArgumentList $argList
        exit
    }
}

# ======================== 系统架构识别 (AMD64 / ARM64) ========================
function Get-ArchInfo {
    $detected = $null

    # 1. 优先通过 .NET RuntimeInformation 获取真实 OS 架构（可穿透 ARM64 上的 x64 模拟层）
    try {
        $osArch = [System.Runtime.InteropServices.RuntimeInformation]::OSArchitecture.ToString().ToUpper()
        if ($osArch -in @('ARM64', 'X64', 'X86')) {
            $detected = $osArch
        }
    } catch { }

    # 2. 回退通过 WMI/CIM 查询真实处理器架构 (12=ARM64, 9=AMD64, 0=x86)
    if (-not $detected) {
        try {
            $cpuArch = (Get-CimInstance -ClassName Win32_Processor -ErrorAction Stop | Select-Object -First 1).Architecture
            switch ($cpuArch) {
                12 { $detected = 'ARM64' }
                9  { $detected = 'AMD64' }
                0  { $detected = 'X86' }
            }
        } catch { }
    }

    # 3. 兜底使用环境变量
    if (-not $detected) {
        $detected = if ($env:PROCESSOR_ARCHITEW6432) { $env:PROCESSOR_ARCHITEW6432 } else { $env:PROCESSOR_ARCHITECTURE }
        $detected = $detected.ToUpper()
    }

    switch ($detected) {
        { $_ -in @('AMD64', 'X64') } { return @{ Mihomo = 'amd64'; Nssm = 'win64'; Label = 'AMD64 (x64)' } }
        'ARM64'                      { return @{ Mihomo = 'arm64'; Nssm = 'win64'; Label = 'ARM64' } }
        'X86'                        { return @{ Mihomo = '386';   Nssm = 'win32'; Label = 'x86 (32-bit)' } }
        default                      { throw "不支持的系统架构: $detected" }
    }
}

# ======================== 环境变量配置 ========================
function Add-NssmToPath {
    $regPath = 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Environment'
    $currentPath = (Get-ItemProperty -Path $regPath -Name Path).Path
    $entries = $currentPath -split ';' | Where-Object { $_ -ne '' }
    $exists = $entries | Where-Object { $_.TrimEnd('\') -ieq $NssmDir.TrimEnd('\') }

    if (-not $exists) {
        $newPath = ($entries + $NssmDir) -join ';'
        Set-ItemProperty -Path $regPath -Name Path -Value $newPath
        # 广播环境变量更新消息
        try {
            if (-not ('Win32.NativeMethods' -as [type])) {
                Add-Type -Namespace Win32 -Name NativeMethods -MemberDefinition @'
[DllImport("user32.dll", SetLastError = true, CharSet = CharSet.Auto)]
public static extern IntPtr SendMessageTimeout(
    IntPtr hWnd, uint Msg, UIntPtr wParam, string lParam,
    uint fuFlags, uint uTimeout, out UIntPtr lpdwResult);
'@
            }
            $result = [UIntPtr]::Zero
            [Win32.NativeMethods]::SendMessageTimeout(
                [IntPtr]0xffff, 0x001A, [UIntPtr]::Zero, 'Environment', 2, 5000, [ref]$result
            ) | Out-Null
        } catch { }
        Write-Host "[+] 已将 $NssmDir 添加到系统环境变量 PATH" -ForegroundColor Green
    } else {
        Write-Host "[=] 系统环境变量 PATH 已包含 $NssmDir" -ForegroundColor DarkGray
    }

    if (($env:Path -split ';') -notcontains $NssmDir) {
        $env:Path = "$env:Path;$NssmDir"
    }
}

function Remove-NssmFromPath {
    $regPath = 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Environment'
    $currentPath = (Get-ItemProperty -Path $regPath -Name Path).Path
    $entries = $currentPath -split ';' | Where-Object { $_ -ne '' -and $_.TrimEnd('\') -ine $NssmDir.TrimEnd('\') }
    Set-ItemProperty -Path $regPath -Name Path -Value ($entries -join ';')
    Write-Host "[-] 已从系统环境变量 PATH 移除 $NssmDir" -ForegroundColor Yellow
}

# ======================== 下载辅助 ========================
function Download-File {
    param([string]$Url, [string]$OutFile)
    Write-Host "[*] 下载: $Url" -ForegroundColor Cyan
    if (Get-Command curl.exe -ErrorAction SilentlyContinue) {
        & curl.exe -fSL --ssl-no-revoke --connect-timeout 15 --retry 3 --retry-delay 2 --retry-all-errors $Url -o $OutFile
        if ($LASTEXITCODE -ne 0) { throw "下载失败: $Url" }
    } else {
        Invoke-WebRequest -Uri $Url -OutFile $OutFile -UseBasicParsing
    }
}

# ======================== 安装 NSSM ========================
function Install-Nssm {
    New-Item -ItemType Directory -Path $NssmDir -Force | Out-Null
    $localNssm = Join-Path $ScriptDir 'nssm.exe'

    if (Test-Path $NssmExe) {
        Write-Host "[=] 已存在 $NssmExe，跳过下载" -ForegroundColor DarkGray
    } elseif (Test-Path $localNssm) {
        Copy-Item -Path $localNssm -Destination $NssmExe -Force
        Write-Host "[+] 已从脚本目录复制 nssm.exe 到 $NssmExe" -ForegroundColor Green
    } else {
        $archInfo = Get-ArchInfo
        $tmpZip = Join-Path $env:TEMP 'nssm-2.24.zip'
        $tmpDir = Join-Path $env:TEMP 'nssm-extract'
        if (Test-Path $tmpDir) { Remove-Item $tmpDir -Recurse -Force }
        Download-File -Url $NssmZipUrl -OutFile $tmpZip
        Expand-Archive -Path $tmpZip -DestinationPath $tmpDir -Force
        $extracted = Get-ChildItem -Path $tmpDir -Recurse -Filter 'nssm.exe' |
            Where-Object { $_.DirectoryName -match $archInfo.Nssm } |
            Select-Object -First 1
        if (-not $extracted) { throw '压缩包中未找到对应架构的 nssm.exe' }
        Copy-Item -Path $extracted.FullName -Destination $NssmExe -Force
        Remove-Item $tmpZip, $tmpDir -Recurse -Force -ErrorAction SilentlyContinue
        Write-Host "[+] NSSM 已安装到 $NssmExe" -ForegroundColor Green
    }

    Add-NssmToPath
}

# ======================== 下载/更新 Mihomo 内核 ========================
function Install-MihomoBinary {
    New-Item -ItemType Directory -Path $MihomoDir -Force | Out-Null
    $archInfo = Get-ArchInfo

    Write-Host "[*] 正在获取 Mihomo Prerelease-Alpha 最新版本 ($($archInfo.Mihomo))..." -ForegroundColor Cyan
    $verBytes = (Invoke-WebRequest -Uri "$MihomoReleaseBase/version.txt" -UseBasicParsing).Content
    $version = ([System.Text.Encoding]::UTF8.GetString($verBytes)).Trim()
    if (-not $version) { throw '获取 Mihomo 版本号失败' }

    $zipName = "mihomo-windows-$($archInfo.Mihomo)-$version.zip"
    $tmpZip  = Join-Path $env:TEMP $zipName
    $tmpDir  = Join-Path $env:TEMP 'mihomo-extract'
    if (Test-Path $tmpDir) { Remove-Item $tmpDir -Recurse -Force }

    Download-File -Url "$MihomoReleaseBase/$zipName" -OutFile $tmpZip
    Expand-Archive -Path $tmpZip -DestinationPath $tmpDir -Force
    $exe = Get-ChildItem -Path $tmpDir -Recurse -Filter '*.exe' | Select-Object -First 1
    if (-not $exe) { throw 'Mihomo 压缩包中未找到 exe 文件' }

    # 若服务正在运行则先停止以便覆盖文件
    $svc = Get-Service -Name $ServiceName -ErrorAction SilentlyContinue
    if ($svc -and $svc.Status -ne 'Stopped') {
        Write-Host "[*] 正在停止 $ServiceName 服务以更新内核..." -ForegroundColor Yellow
        & $NssmExe stop $ServiceName | Out-Null
        Start-Sleep -Seconds 2
    }

    Copy-Item -Path $exe.FullName -Destination $MihomoExe -Force
    Remove-Item $tmpZip, $tmpDir -Recurse -Force -ErrorAction SilentlyContinue
    Write-Host "[+] Mihomo 内核 ($version) 已安装到 $MihomoExe" -ForegroundColor Green
}

# ======================== 下载 GeoIP / GeoSite ========================
function Install-GeoData {
    New-Item -ItemType Directory -Path $MihomoHomeDir -Force | Out-Null
    Download-File -Url "$GeoReleaseBase/geoip.dat"   -OutFile (Join-Path $MihomoHomeDir 'GeoIP.dat')
    Download-File -Url "$GeoReleaseBase/geosite.dat" -OutFile (Join-Path $MihomoHomeDir 'GeoSite.dat')
    Write-Host "[+] GeoIP.dat / GeoSite.dat 已下载到 $MihomoHomeDir" -ForegroundColor Green
}

# ======================== 初始化默认 config.yaml ========================
function Ensure-ConfigFile {
    New-Item -ItemType Directory -Path $MihomoDir -Force | Out-Null
    if (Test-Path $MihomoConfig) {
        Write-Host "[=] 已存在 $MihomoConfig，保留现有配置" -ForegroundColor DarkGray
        return
    }

    $localConfig = Join-Path $ScriptDir 'config.yaml'
    if (Test-Path $localConfig) {
        Copy-Item -Path $localConfig -Destination $MihomoConfig -Force
        Write-Host "[+] 已复制同目录 config.yaml 到 $MihomoConfig" -ForegroundColor Green
        return
    }

    $defaultConfig = @'
mixed-port: 8888
allow-lan: true
bind-address: "*"
find-process-mode: strict
mode: Rule
global-ua: clash.meta
geodata-mode: true
geodata-loader: standard
log-level: info
ipv6: true
external-controller: 0.0.0.0:9090
keep-alive-interval: 30
tcp-concurrent: true
unified-delay: true
profile:
  store-selected: true
  store-fake-ip: true
tun:
  enable: true
  device: Mihomo
  stack: mips
  dns-hijack: ['any:53']
  auto-route: true
  auto-detect-interface: true
sniffer:
  enable: true
  force-dns-mapping: true
  parse-pure-ip: true
  override-destination: false
  sniff:
    HTTP:
      ports: [80, 8080-8880]
      override-destination: true
    TLS:
      ports: [443, 8443]
    QUIC:
      ports: [443]
  sniffing:
    - tls
    - http
dns:
  enable: true
  cache-algorithm: arc
  prefer-h3: true
  use-hosts: true
  use-system-hosts: true
  listen: 0.0.0.0:53
  ipv6: true
  default-nameserver: ['tls://223.5.5.5:853']
  enhanced-mode: fake-ip
  fake-ip-range: 198.18.0.1/16
  fake-ip-range6: fdfe:dcba:9876::1/64
  fake-ip-filter-mode: blacklist
  fake-ip-filter: ['*.lan']
  nameserver: ['tls://223.5.5.5:853']
proxies:
proxy-providers:
  订阅名字: {interval: 3600, type: http, url: "链接"}
proxy-groups:
  - {name: "PROXY", type: select, url: 'http://www.gstatic.com/generate_204', interval: 300, include-all: true}
rules:
  - GEOSITE,PRIVATE,DIRECT
  - GEOSITE,CN,DIRECT
  - GEOIP,PRIVATE,DIRECT
  - GEOIP,CN,DIRECT
  - MATCH,PROXY
'@
    [System.IO.File]::WriteAllText($MihomoConfig, $defaultConfig, (New-Object System.Text.UTF8Encoding($false)))
    Write-Host "[+] 已生成默认配置文件 $MihomoConfig（请填入你的订阅链接）" -ForegroundColor Green
}

# ======================== 开放 Mihomo 目录读写权限 ========================
function Grant-MihomoFolderPermissions {
    if (Test-Path $MihomoDir) {
        # 使用 BUILTIN\Users 通用 SID (S-1-5-32-545)，原生 .NET ACL 授权，兼容中英文等所有系统语言
        $acl = Get-Acl -Path $MihomoDir
        $usersSid = New-Object System.Security.Principal.SecurityIdentifier('S-1-5-32-545')
        $rule = New-Object System.Security.AccessControl.FileSystemAccessRule(
            $usersSid,
            [System.Security.AccessControl.FileSystemRights]::FullControl,
            ([System.Security.AccessControl.InheritanceFlags]::ContainerInherit -bor [System.Security.AccessControl.InheritanceFlags]::ObjectInherit),
            [System.Security.AccessControl.PropagationFlags]::None,
            [System.Security.AccessControl.AccessControlType]::Allow
        )
        $acl.SetAccessRule($rule)
        Set-Acl -Path $MihomoDir -AclObject $acl
        Write-Host "[+] 已开放 $MihomoDir 目录读写权限（可直接编辑 config.yaml）" -ForegroundColor Green
    }
}

# ======================== 注册并启动 NSSM 服务 ========================
function Register-MihomoService {
    $svc = Get-Service -Name $ServiceName -ErrorAction SilentlyContinue
    if ($svc) {
        Write-Host "[*] 检测到已存在服务 $ServiceName，正在更新配置..." -ForegroundColor Yellow
        & $NssmExe stop $ServiceName 2>$null | Out-Null
        & $NssmExe set $ServiceName Application $MihomoExe
    } else {
        & $NssmExe install $ServiceName $MihomoExe
    }

    & $NssmExe set $ServiceName AppDirectory $MihomoDir
    & $NssmExe set $ServiceName AppParameters '-f config.yaml'
    & $NssmExe set $ServiceName Start SERVICE_AUTO_START
    & $NssmExe set $ServiceName Description 'Mihomo Transparent Proxy Service'
    & $NssmExe reset $ServiceName AppStdout 2>$null | Out-Null
    & $NssmExe reset $ServiceName AppStderr 2>$null | Out-Null

    Write-Host "[*] 正在启动服务 $ServiceName..." -ForegroundColor Cyan
    & $NssmExe start $ServiceName
    Start-Sleep -Seconds 1
    Show-Status
}

# ======================== 服务管理动作 ========================
function Invoke-Deploy {
    Write-Host '========== 开始一键部署 Mihomo.Windows ==========' -ForegroundColor Cyan
    Install-Nssm
    Install-MihomoBinary
    Install-GeoData
    Ensure-ConfigFile
    Grant-MihomoFolderPermissions
    Register-MihomoService
    Write-Host ''
    Write-Host '[OK] 部署完成！' -ForegroundColor Green
    Write-Host "  - NSSM 路径  : $NssmExe"
    Write-Host "  - Mihomo 路径: $MihomoExe"
    Write-Host "  - 配置文件   : $MihomoConfig"
    Write-Host "  - 数据目录   : $MihomoHomeDir"
    Write-Host '  - 提示：请编辑 config.yaml 填入订阅后执行 nssm restart Mihomo' -ForegroundColor Yellow
}

function Invoke-Update {
    if (-not (Test-Path $NssmExe)) { Install-Nssm }
    Install-MihomoBinary
    if (Get-Service -Name $ServiceName -ErrorAction SilentlyContinue) {
        & $NssmExe start $ServiceName
        Start-Sleep -Seconds 1
        Show-Status
    }
}

function Show-Status {
    Write-Host '---------- 服务状态 ----------' -ForegroundColor Cyan
    if (Test-Path $NssmExe) {
        & $NssmExe status $ServiceName
    } else {
        Write-Host '[!] 未检测到 nssm.exe' -ForegroundColor Red
    }
    if (Test-Path $MihomoExe) {
        Write-Host '---------- 内核版本 ----------' -ForegroundColor Cyan
        & $MihomoExe -v
    }
}

function Invoke-Remove {
    if (Get-Service -Name $ServiceName -ErrorAction SilentlyContinue) {
        & $NssmExe stop $ServiceName 2>$null | Out-Null
        & $NssmExe remove $ServiceName confirm
        Write-Host "[+] 已删除服务 $ServiceName" -ForegroundColor Green
    } else {
        Write-Host "[=] 服务 $ServiceName 不存在" -ForegroundColor DarkGray
    }

    if ($Action -eq 'menu') {
        $clean = Read-Host '是否同时删除 Mihomo/Nssm 程序目录并清理环境变量? (Y/N)'
        if ($clean -and ($clean.Trim() -imatch '^(y|yes)$')) {
            Start-Sleep -Seconds 1
            Remove-Item $MihomoDir, $NssmDir -Recurse -Force -ErrorAction SilentlyContinue
            Remove-NssmFromPath
            Write-Host '[+] 已清理安装目录与环境变量' -ForegroundColor Green
        }
    }
}

# ======================== 交互菜单 ========================
function Show-Menu {
    while ($true) {
        Write-Host ''
        Write-Host '==========================================' -ForegroundColor Cyan
        Write-Host '         Mihomo.Windows 一键部署工具       ' -ForegroundColor Cyan
        Write-Host '==========================================' -ForegroundColor Cyan
        Write-Host '  1. 一键安装部署 (NSSM + 环境变量 + Mihomo + GeoX + 注册服务)'
        Write-Host '  2. 更新 Mihomo 内核 (Prerelease-Alpha)'
        Write-Host '  3. 启动服务 (nssm start Mihomo)'
        Write-Host '  4. 停止服务 (nssm stop Mihomo)'
        Write-Host '  5. 重启服务 (nssm restart Mihomo)'
        Write-Host '  6. 修改服务界面 (nssm edit Mihomo)'
        Write-Host '  7. 查看服务状态'
        Write-Host '  8. 卸载服务 (nssm remove Mihomo confirm)'
        Write-Host '  0. 退出'
        Write-Host '------------------------------------------'
        $choice = Read-Host '请选择操作 [0-8]'
        try {
            switch ($choice) {
                '1' { Invoke-Deploy }
                '2' { Invoke-Update }
                '3' { & $NssmExe start $ServiceName }
                '4' { & $NssmExe stop $ServiceName }
                '5' { & $NssmExe restart $ServiceName }
                '6' { & $NssmExe edit $ServiceName }
                '7' { Show-Status }
                '8' { Invoke-Remove }
                '0' { break }
                default { Write-Host '[!] 无效选项' -ForegroundColor Red }
            }
        } catch {
            Write-Host "[错误] $($_.Exception.Message)" -ForegroundColor Red
        }
        if ($choice -eq '0') { break }
    }
}

# ======================== 主入口 ========================
Ensure-Admin

switch ($Action) {
    'menu'    { Show-Menu }
    'install' { Invoke-Deploy }
    'update'  { Invoke-Update }
    'start'   { & $NssmExe start $ServiceName }
    'stop'    { & $NssmExe stop $ServiceName }
    'restart' { & $NssmExe restart $ServiceName }
    'edit'    { & $NssmExe edit $ServiceName }
    'status'  { Show-Status }
    'remove'  { Invoke-Remove }
}
