---
name: my-ais-terminal
description: 在 Windows 上安装并修复 MyAIs Terminal 工作台，自动部署终端美化，并按已安装的 AI CLI 动态打开分屏。
---

# My-AIs-Terminal Skill (Ultimate Edition)

这是一个面向 Windows 的环境部署技能，用于安装和修复 PowerShell 7、Windows Terminal、Oh My Posh、Nerd Font，以及 `myAIs` 快捷启动函数。

## 核心功能
*   **自动安装**: 检查并安装 PowerShell 7、Windows Terminal、Oh My Posh。
*   **终端美化**: 自动开启 60% 毛玻璃透明度 (Acrylic Effect) 并配置 Nerd Font。
*   **动态分屏**: `myAIs` 会只为当前机器上已安装的 `claude`、`gemini`、`codex` 打开对应分屏；不存在的命令会自动跳过。

## 核心工作流

### 1. 全自动部署 (初次使用)
运行以下命令进行完整环境安装和美化：
```powershell
powershell -ExecutionPolicy Bypass -File scripts/manage_env.ps1 -Action install-all
```

如果当前机器已经安装了 `pwsh`，也可以使用：
```powershell
pwsh -File scripts/manage_env.ps1 -Action install-all
```

### 2. 环境检查
验证当前系统组件（winget, PS7, Windows Terminal, Oh My Posh, AI CLI）是否已就绪：
```powershell
powershell -ExecutionPolicy Bypass -File scripts/manage_env.ps1 -Action check
```

### 3. 配置修复
如果分屏失效或透明度丢失，运行修复动作：
```powershell
powershell -ExecutionPolicy Bypass -File scripts/manage_env.ps1 -Action repair
```

## 重要提示
*   **刷新**: 任何操作完成后，务必告知用户运行 `. $PROFILE` 或重启终端。
*   **Winget**: `install-all` 依赖 Windows 的 `winget` 工具进行自动化安装。
*   **字体**: 字体安装通过 `oh-my-posh font install meslo` 完成，终端配置默认使用 `MesloLGM Nerd Font`。
*   **AI 工具**: `claude`、`gemini`、`codex` 不会由本技能自动安装；已安装哪些，就打开哪些分屏。
