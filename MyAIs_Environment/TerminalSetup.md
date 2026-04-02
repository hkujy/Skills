# Windows Terminal 三屏联动解决方案 (myAIs)

本方案解决了 Windows Terminal 分屏时报错 `0x80070002` 以及 PowerShell 环境（Oh My Posh, 语法高亮）加载不全的问题。

## 1. 核心问题点
*   **报错 `0x80070002` (-3 .)**: 原因是原始命令中误加了 `3.`，被 Terminal 误认为是要运行的文件名。
*   **Profile 加载不全**: 使用自定义名称的 Profile（如 "Blue Pane"）时，默认不会加载 Oh My Posh 和语法高亮插件。
*   **参数不支持**: 部分版本的 `wt` 不支持命令行 `--background` 参数。

## 2. 最终解决方案
通过修改 `settings.json` 强制让自定义 Profile 运行 `pwsh.exe`，并在 PowerShell 中动态检测已安装的 AI CLI，只打开可用分屏。

### A. 终端配置文件 (`settings.json`)
已确保以下三个 Profile 的 `commandline` 指向 `pwsh.exe`：
*   **Blue Pane**: 背景 `#002B36` (深蓝)
*   **Green Pane**: 背景 `#013220` (深绿)
*   **Purple Pane**: 背景 `#2E0854` (深紫)

### B. PowerShell 函数 (`$PROFILE`)
在你的 PowerShell 配置文件中定义的快捷启动函数会动态检查 `claude`、`gemini`、`codex` 是否存在，只为已安装的命令打开分屏。
```powershell
function myAIs {
    # 按可用命令动态启动 Blue / Green / Purple 分屏
}
```

## 3. 使用方法
在任何终端窗口输入 `myAIs` 即可一键启动该环境。

---
*记录时间: 2026-03-21*
