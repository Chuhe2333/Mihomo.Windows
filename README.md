# Mihomo.Windows

**中文** | [English](./README_EN.md)

Windows 端 **Mihomo + NSSM** 系统服务一键部署工具（支持自动下载 NSSM、配置系统环境变量、自动识别 AMD64/ARM64/x86 架构拉取最新 Mihomo Prerelease-Alpha 内核与 GeoIP/GeoSite 规则、开放配置目录权限、注册开机自启服务）。

> 前往 [Releases (Alpha)](https://github.com/Chuhe2333/Mihomo.Windows/releases/tag/Alpha) 下载 `Mihomo.Windows.zip` 并解压即可使用。

## 目录与路径约定

| 项目 | 路径 |
| :--- | :--- |
| NSSM 主程序 | `C:\Program Files\Nssm\nssm.exe`（自动加入系统 `PATH`） |
| Mihomo 内核 | `C:\Program Files\Mihomo\Mihomo.exe` |
| Mihomo 配置 | `C:\Program Files\Mihomo\config.yaml`（部署时自动开放目录读写权限） |
| 系统服务数据目录 | `C:\Windows\System32\config\systemprofile\.config\mihomo` |
| 服务名称 | `Mihomo` |
| 执行参数 | `-f config.yaml` |

## 配置文件说明

- 完整官方配置示例请参考：[/docs/config.yaml](https://github.com/MetaCubeX/mihomo/blob/Alpha/docs/config.yaml)
- 本工具默认提供 TUN 透明代理模板，部署后可直接编辑 `C:\Program Files\Mihomo\config.yaml` 填入你的节点或订阅（`proxy-providers`），保存后重启 `Mihomo` 服务即可生效。

## 使用方法

> **注意：本脚本涉及写入 `C:\Program Files\`、修改系统环境变量及注册 Windows 系统服务，必须以「管理员身份」运行！**

### 方式一：双击交互菜单（推荐）
右键 **`一键部署.bat`** → 选择 **「以管理员身份运行」**（直接双击也会自动弹出 UAC 请求管理员权限），按菜单编号选择操作：
1. **一键安装部署**：安装 NSSM → 写入系统环境变量 → 自动识别 Windows 架构（AMD64 / ARM64 / x86）并下载最新 Mihomo 内核 → 下载 `GeoIP.dat`/`GeoSite.dat` → 生成 `config.yaml` 并开放目录权限 → 注册并启动 `Mihomo` 服务。
2. **更新 Mihomo 内核**：自动停止服务 → 拉取最新 `Prerelease-Alpha` 内核 → 重启服务。
3. **启动 / 停止 / 重启 / 图形界面修改 / 查看状态 / 卸载服务**。

### 方式二：命令行直接执行（需以管理员身份打开 PowerShell）
```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\Mihomo.Windows.ps1 -Action install
powershell -NoProfile -ExecutionPolicy Bypass -File .\Mihomo.Windows.ps1 -Action update
powershell -NoProfile -ExecutionPolicy Bypass -File .\Mihomo.Windows.ps1 -Action restart
powershell -NoProfile -ExecutionPolicy Bypass -File .\Mihomo.Windows.ps1 -Action status
powershell -NoProfile -ExecutionPolicy Bypass -File .\Mihomo.Windows.ps1 -Action remove
```

## 管理面板

- **在线面板地址**：[Yacd](https://yacd.metacubex.one/#/proxies) / [MetaCubeXD](https://metacubex.github.io/metacubexd/)
- **后端 API 地址**：`http://127.0.0.1:9090`（对应 `config.yaml` 中的 `external-controller: 0.0.0.0:9090`）

## Windows 图形界面管理服务

除了使用脚本和命令行外，也可以直接通过 Windows 自带界面管理 `Mihomo` 服务：

- **任务管理器快速启停**：打开 **任务管理器** → 切换到 **服务** 选项卡 → 找到 **`Mihomo`** 服务，右键即可直接 **启动 / 停止（暂停）/ 重新启动**。
- **设置是否开机自启动**：按 `Win + R` 输入 `services.msc` 打开 **服务** 设置（或在任务管理器右键 `Mihomo` 选择 **打开服务**）→ 双击 **`Mihomo`** → 修改 **启动类型**：
  - `自动`：开机自动启动
  - `手动`：仅在手动启动时运行（取消开机自启）
  - `禁用`：禁止启动服务

## 常用 NSSM 命令速查

环境变量配置完成后，可在任意管理员终端直接执行：

```cmd
:: 安装服务
nssm install Mihomo

:: 删除服务（弹窗确认 / 直接确认）
nssm remove Mihomo
nssm remove Mihomo confirm

:: 图形界面修改服务
nssm edit Mihomo

:: 启动 / 停止 / 重启服务
nssm start Mihomo
nssm stop Mihomo
nssm restart Mihomo
```

## 致谢

- [MetaCubeX/mihomo](https://github.com/MetaCubeX/mihomo)
- [MetaCubeX/meta-rules-dat](https://github.com/MetaCubeX/meta-rules-dat)
- [MetaCubeX/Yacd-meta: Yet Another Clash Dashboard](https://github.com/MetaCubeX/Yacd-meta)
- [MetaCubeX/metacubexd: Mihomo Dashboard, The Official One, XD](https://github.com/MetaCubeX/metacubexd)
