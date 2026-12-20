<div align="center">

<img src="assets/icon.png" alt="Mihomo.Windows" width="128" />

# Mihomo.Windows

**One-click Mihomo + NSSM Windows service deployment and management tool (auto-detects AMD64/ARM64, fetches latest kernel & GeoX rules)**

[中文](./README.md) | **English**

</div>

---

> Download **`Mihomo.Windows.exe`** from [Releases](https://github.com/Chuhe2333/Mihomo.Windows/releases/latest) and double-click to run.

## Features

- **One-Click Deployment**:
  - Downloads and installs NSSM (`C:\Program Files\Nssm\nssm.exe`) and adds it to system `PATH`
  - Auto-detects native OS architecture (**AMD64 / ARM64 / x86**) and fetches the latest `MetaCubeX/mihomo` `Prerelease-Alpha` binary
  - Downloads the latest `GeoIP.dat` and `GeoSite.dat` rule databases
  - Generates a default TUN `config.yaml` (preserving any existing config) and grants user read/write permissions to `C:\Program Files\Mihomo`
  - Registers and starts the `Mihomo` Windows service (`-f config.yaml`, auto-start on boot)
- **Visual Service Management**:
  - Live architecture, service status, kernel version, and config file indicators
  - One-click kernel update, GeoIP/GeoSite update, Start / Stop / Restart / NSSM Edit / Uninstall
  - Quick actions to edit `config.yaml`, open the install directory, and launch **Yacd** or **MetaCubeXD** dashboards
- **CLI Support**: Supports headless command-line switches for scripting and automation

## Paths & Conventions

| Item | Path |
| :--- | :--- |
| NSSM Binary | `C:\Program Files\Nssm\nssm.exe` (added to system `PATH`) |
| Mihomo Kernel | `C:\Program Files\Mihomo\Mihomo.exe` |
| Manager Copy | `C:\Program Files\Mihomo\Mihomo.Windows.exe` (auto-copied during deploy) |
| Config File | `C:\Program Files\Mihomo\config.yaml` |
| Service Data Dir | `C:\Windows\System32\config\systemprofile\.config\mihomo` (`GeoIP.dat` / `GeoSite.dat`) |
| Service Name | `Mihomo` (`-f config.yaml`) |

## Usage

### GUI (Recommended)
1. Download and double-click `Mihomo.Windows.exe` (accept the UAC prompt).
2. Click **一键安装部署** (Deploy) to set up NSSM, Mihomo, GeoX, and the Windows service.
3. Click **编辑 config.yaml** to add your proxies/subscriptions, save, and click **重启服务** (Restart).
4. Open **Yacd** or **MetaCubeXD** (API endpoint: `http://127.0.0.1:9090`).

### CLI (Elevated Terminal)
```powershell
Mihomo.Windows.exe --install
Mihomo.Windows.exe --update
Mihomo.Windows.exe --geo
Mihomo.Windows.exe --start
Mihomo.Windows.exe --stop
Mihomo.Windows.exe --restart
Mihomo.Windows.exe --status
Mihomo.Windows.exe --remove
```

## Build Locally

No Visual Studio or external SDK required — builds directly with Windows' built-in .NET Framework 4.8 compiler:

```powershell
.\build.ps1
```

Output: `dist\Mihomo.Windows.exe`.

## Credits

- [MetaCubeX/mihomo](https://github.com/MetaCubeX/mihomo)
- [MetaCubeX/meta-rules-dat](https://github.com/MetaCubeX/meta-rules-dat)
- [NSSM](https://nssm.cc/)
- [Yacd-meta](https://github.com/MetaCubeX/Yacd-meta) · [metacubexd](https://github.com/MetaCubeX/metacubexd)
