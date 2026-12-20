<div align="center">

<img src="assets/icon.png" alt="Mihomo.Windows" width="128" />

# Mihomo.Windows

**Windows 端 Mihomo + NSSM 系统服务一键部署工具（自动识别 AMD64/ARM64 架构，在线拉取内核与规则库）**

**中文** | [English](./README_EN.md)

</div>

---

> 前往 [Releases](https://github.com/Chuhe2333/Mihomo.Windows/releases/latest) 直接下载 **`Mihomo.Windows.exe`** 双击运行即可。

## 核心功能

- **一键安装部署**：
  - 自动下载安装 NSSM 并写入系统环境变量 `PATH`
  - 自动识别真实系统架构（**AMD64 / ARM64 / x86**，可穿透 ARM64 的 x64 模拟层）并拉取最新 `MetaCubeX/mihomo` `Prerelease-Alpha` 内核
  - 自动下载最新 `GeoIP.dat` / `GeoSite.dat` 规则库
  - 自动生成默认 TUN 透明代理 `config.yaml`（若已存在则保留原配置）并开放配置目录读写权限
  - 注册为开机自启的 `Mihomo` Windows 系统服务并立即启动
- **图形化运维管理**：
  - 实时展示系统架构、服务运行状态、Mihomo 内核版本与配置文件状态
  - 一键更新 Mihomo 内核、更新 GeoIP/GeoSite 规则库
  - 一键启动 / 停止 / 重启服务、打开 NSSM 服务编辑界面、卸载服务（可选是否清理程序目录与环境变量）
  - 快捷入口：直接编辑 `config.yaml`、打开安装目录、一键打开 **Yacd** / **MetaCubeXD** 管理面板
- **兼顾命令行调用**：支持通过命令行参数执行无界面静默操作，适合脚本集成

## 目录与路径约定

| 项目 | 路径 |
| :--- | :--- |
| NSSM 主程序 | `C:\Program Files\Nssm\nssm.exe`（自动加入系统 `PATH`） |
| Mihomo 内核 | `C:\Program Files\Mihomo\Mihomo.exe` |
| 管理工具副本 | `C:\Program Files\Mihomo\Mihomo.Windows.exe`（部署时自动复制并创建开始菜单快捷方式） |
| Mihomo 配置 | `C:\Program Files\Mihomo\config.yaml`（部署时自动开放普通用户读写权限） |
| 服务数据目录 | `C:\Windows\System32\config\systemprofile\.config\mihomo`（存放 `GeoIP.dat` / `GeoSite.dat`） |
| Windows 服务名 | `Mihomo`（启动参数 `-f config.yaml`） |

## 使用方法

### 图形界面（推荐）
1. 下载并双击运行 `Mihomo.Windows.exe`（自动弹出 UAC 请求管理员权限）。
2. 点击 **「一键安装部署」** 完成全套环境搭建。
3. 点击 **「编辑 config.yaml」** 填入你的节点或订阅（`proxy-providers`），保存后点击 **「重启服务」** 即可生效。
4. 点击 **「打开 Yacd 面板」** 或 **「打开 MetaCubeXD」**（后端地址 `http://127.0.0.1:9090`）切换节点与查看流量。

### 命令行参数（需管理员终端）
```powershell
Mihomo.Windows.exe --install   # 一键安装部署
Mihomo.Windows.exe --update    # 更新 Mihomo 内核
Mihomo.Windows.exe --geo       # 更新 GeoIP / GeoSite 规则库
Mihomo.Windows.exe --start     # 启动服务
Mihomo.Windows.exe --stop      # 停止服务
Mihomo.Windows.exe --restart   # 重启服务
Mihomo.Windows.exe --status    # 查看架构、服务与内核状态
Mihomo.Windows.exe --remove    # 卸载服务（保留配置）
```

## 本地构建

无需安装 Visual Studio 或额外 SDK，使用 Windows 自带 .NET Framework 4.8 编译器即可一键编译：

```powershell
.\build.ps1
```

编译产物位于 `dist\Mihomo.Windows.exe`。

## 管理面板与配置参考

- 在线面板：[Yacd](https://yacd.metacubex.one/#/proxies) | [MetaCubeXD](https://metacubex.github.io/metacubexd/)（后端 API：`http://127.0.0.1:9090`）
- 官方配置参考：[MetaCubeX/mihomo docs/config.yaml](https://github.com/MetaCubeX/mihomo/blob/Alpha/docs/config.yaml)

## 致谢

- [MetaCubeX/mihomo](https://github.com/MetaCubeX/mihomo)
- [MetaCubeX/meta-rules-dat](https://github.com/MetaCubeX/meta-rules-dat)
- [NSSM - the Non-Sucking Service Manager](https://nssm.cc/)
- [MetaCubeX/Yacd-meta](https://github.com/MetaCubeX/Yacd-meta) · [MetaCubeX/metacubexd](https://github.com/MetaCubeX/metacubexd)
