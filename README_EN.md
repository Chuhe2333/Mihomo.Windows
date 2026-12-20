# Mihomo.Windows

[中文](./README.md) | **English**

One-click **Mihomo + NSSM** Windows Service deployment tool. Automatically installs NSSM, adds it to the System `PATH`, detects Windows architecture (`AMD64` / `ARM64` / `x86`), downloads the latest Mihomo `Prerelease-Alpha` core and `GeoIP.dat` / `GeoSite.dat`, grants user write permissions on the Mihomo directory, and registers an auto-start Windows service.

> Download `Mihomo.Windows.zip` from [Releases (Alpha)](https://github.com/Chuhe2333/Mihomo.Windows/releases/tag/Alpha) and extract it to get started.

## Paths & Service Convention

| Item | Path |
| :--- | :--- |
| NSSM Binary | `C:\Program Files\Nssm\nssm.exe` (automatically added to System `PATH`) |
| Mihomo Core | `C:\Program Files\Mihomo\Mihomo.exe` |
| Mihomo Config | `C:\Program Files\Mihomo\config.yaml` (folder write permissions granted automatically) |
| Service Data Directory | `C:\Windows\System32\config\systemprofile\.config\mihomo` |
| Service Name | `Mihomo` |
| Arguments | `-f config.yaml` |

## Configuration

- **Configuration example**: Configuration example is located at [/docs/config.yaml](https://github.com/MetaCubeX/mihomo/blob/Alpha/docs/config.yaml).
- A default TUN configuration template is included. After deployment, edit `C:\Program Files\Mihomo\config.yaml` to add your proxies or `proxy-providers`, then restart the `Mihomo` service.

## Usage

> **Note: This script writes to `C:\Program Files\`, modifies the System `PATH`, and manages Windows Services. It must be run as Administrator!**

### Option 1: Interactive Menu (Recommended)
Right-click **`一键部署.bat`** → **Run as administrator** (double-clicking also triggers UAC elevation), then choose from the menu:
1. **One-click Deploy**: Install NSSM → Add to System `PATH` → Auto-detect `AMD64`/`ARM64`/`x86` and download Mihomo core → Download `GeoIP.dat`/`GeoSite.dat` → Generate `config.yaml` & grant folder permissions → Register & start `Mihomo` service.
2. **Update Mihomo Core**: Stop service → Download latest `Prerelease-Alpha` → Restart service.
3. **Start / Stop / Restart / Edit GUI / Status / Uninstall Service**.

### Option 2: PowerShell CLI (Run as Administrator)
```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\Mihomo.Windows.ps1 -Action install
powershell -NoProfile -ExecutionPolicy Bypass -File .\Mihomo.Windows.ps1 -Action update
powershell -NoProfile -ExecutionPolicy Bypass -File .\Mihomo.Windows.ps1 -Action restart
powershell -NoProfile -ExecutionPolicy Bypass -File .\Mihomo.Windows.ps1 -Action status
powershell -NoProfile -ExecutionPolicy Bypass -File .\Mihomo.Windows.ps1 -Action remove
```

## Dashboard

- **Web Dashboard**: [Yacd](https://yacd.metacubex.one/#/proxies) / [MetaCubeXD](https://metacubex.github.io/metacubexd/)
- **API Endpoint**: `http://127.0.0.1:9090` (matches `external-controller: 0.0.0.0:9090` in `config.yaml`)

## Manage Service via Windows GUI

- **Task Manager**: Open **Task Manager** → **Services** tab → locate **`Mihomo`**, right-click to **Start / Stop / Restart**.
- **Auto-Start Settings**: Press `Win + R`, run `services.msc` (or right-click `Mihomo` in Task Manager → **Open Services**) → double-click **`Mihomo`** → change **Startup type**:
  - `Automatic`: Start automatically on boot
  - `Manual`: Start only manually (disables auto-start)
  - `Disabled`: Prevent service from starting

## Common NSSM Commands

Once `C:\Program Files\Nssm` is in `PATH`, run in any elevated terminal:

```cmd
:: Install service
nssm install Mihomo

:: Remove service (prompt / confirmed)
nssm remove Mihomo
nssm remove Mihomo confirm

:: Edit service in GUI
nssm edit Mihomo

:: Start / Stop / Restart service
nssm start Mihomo
nssm stop Mihomo
nssm restart Mihomo
```

## Acknowledgements

- [MetaCubeX/mihomo](https://github.com/MetaCubeX/mihomo)
- [MetaCubeX/meta-rules-dat](https://github.com/MetaCubeX/meta-rules-dat)
- [MetaCubeX/Yacd-meta: Yet Another Clash Dashboard](https://github.com/MetaCubeX/Yacd-meta)
- [MetaCubeX/metacubexd: Mihomo Dashboard, The Official One, XD](https://github.com/MetaCubeX/metacubexd)
