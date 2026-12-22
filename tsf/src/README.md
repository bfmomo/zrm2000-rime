# Weasel 修改版源码（自然码2000）

本目录是随包三个二进制对应的**完整对应源码**（GPL-3.0）：

| 二进制 | 工程 | 说明 |
|---|---|---|
| `tsf/weaselx64.dll`、`tsf/weasel.dll` | WeaselTSF + WeaselIPC + WeaselUI | 文本服务（x64 / x86） |
| `tsf/WeaselServer.exe` | WeaselServer + RimeWithWeasel + WeaselIPC | 算法服务（含「检查更新」改造） |

另外包含对 `WeaselDeployer.exe` 的资源改动工具（不是重新编译）。

- 上游：https://github.com/rime/weasel
- 基线：`e019e31`（rime/weasel 0.18.0 之后的上游 master，2026-12-22 rebase 至此）
- 许可证：GPL-3.0（见上游 `LICENSE.txt`）

## `.rc` 与运行期删项

`WeaselServer.rc` / `WeaselTSF.rc` 是 **UTF-16** 资源，git 视为二进制，每次上游升级都容易整文件冲突。
`WeaselTSF.rc` 保持上游原样，语言栏菜单的「参加讨论」由 `LanguageBar.cpp` 运行期 DeleteMenu；
`WeaselServer.rc` 当前已删除 3 个语言的 `ID_WEASELTRAY_FORUM` 菜单项（见补丁），
`WeaselTrayIcon.cpp::CustomizeMenu()` 仍按 ID 和文字再删一次作兜底。

## 改动清单（21 个文件）

### WeaselTSF / 公共头（3）

| 文件 | 改动 |
|---|---|
| `WeaselTSF/LanguageBar.cpp` | 帮助文档改为打开随程序安装的 `zrm2000-help.html`（程序目录 → 用户目录 → 项目主页）；语言栏两处菜单（`TrackPopupMenuEx` / `InitMenu`）运行期删除「参加讨论」；「检查新版本」转交 WeaselServer；`open()` 增加 `cmd /c start` 兜底 |
| `WeaselTSF/EditSession.cpp` | 输入条编码末尾补一个空格（仅显示，避免 `ShiftStart` 光标偏移） |
| `include/WeaselIPCData.h` | `Context` 增加 `mode`（进程内用，不序列化）；`UIStyle` 按 0.16.x 的 69 字段布局对齐 |

### WeaselServer / RimeWithWeasel（5）

| 文件 | 改动 |
|---|---|
| `WeaselServer/WeaselServerApp.h` | 移除 WinSparkle，改 WinHTTP「检查更新」：注册表值不存在时用内置 Gitee 地址；`ZRM_VERSION`；`open_help()`；`execute()` 只在 `/deploy` 时 `SW_HIDE` |
| `WeaselServer/WeaselServerApp.cpp` | 去掉 WinSparkle 初始化，挂接新的检查更新与本地帮助 |
| `WeaselServer/WeaselServer.cpp` | 启动/退出流程配合上述改动 |
| `WeaselServer/WeaselTrayIcon.cpp` | `CustomizeMenu()` 运行期删除「参加讨论」（托盘菜单） |
| `RimeWithWeasel/RimeWithWeasel.cpp` | 把 `mode`（字简/调简/切形…）随上下文传给 UI；`_UpdateUI`/`_Respond` 相应调整 |

### WeaselIPC / WeaselUI（7）

| 文件 | 改动 |
|---|---|
| `WeaselIPC/ContextUpdater.cpp` | 读取 `mode` 字段 |
| `WeaselUI/Layout.h`、`StandardLayout.cpp/.h`、`HorizontalLayout.cpp` | 新增 `GetModeRect()`；编码行模式提示占位、预编辑区偏移 |
| `WeaselUI/WeaselPanel.cpp/.h` | 编码行行首绘制当前模式；`_TextOut` 增加对齐参数 |

### 1.2.1–1.4.0 累积改动补列（6）

| 文件 | 改动 |
|---|---|
| `WeaselUI/WeaselUI.cpp` | `ApplyZrmBufferDisplay()`：原自然码式双层提示行（上行缓冲/预览、下行 `编码│候选`）及无候选占位 |
| `WeaselUI/d2d.cpp` | 上行预览行改用 KaiTi +4pt |
| `WeaselServer/resource.h`、`include/resource.h` | 新增 `ID_WEASELTRAY_AUTOUPDATE` = 40017 |
| `include/WeaselUtility.h` | `ZrmAutoUpdateEnabled()` / `ZrmSetAutoUpdateEnabled()`（HKCU\Software\Rime\Weasel\AutoUpdate，默认开） |
| `WeaselServer/WeaselServer.rc` | 3 个语言的托盘菜单删除 `ID_WEASELTRAY_FORUM` 项（UTF-16 二进制差异） |

## 目录

- `zrm2000-tsf.patch` — 相对基线 `e019e31` 的 unified diff（21 个文件，含 `WeaselServer.rc` 的二进制差异）
- `files/` — 21 个改动后的完整文件（按仓库内路径摆放，可直接覆盖）
- `build/` — 编译辅助：`rcshim/afxres.h`（无 MFC 时的资源 shim）、`boostshim/tss_shim.cpp`、`weasel.props.example`、`WeaselServer-build.md`
- `tools/` — `patch_deployer_dialog.py`（Deployer 资源补丁）、`make_quanpin.py`、`quanpin.schema.yaml`

## 编译

公共依赖：ATL 静态库（`atls.lib`）、Boost 1.84 头文件；`thread`/`chrono`/`serialization` 需自编静态库（b2 不认 VS18）。

实测环境：VS 18 BuildTools（MSVC 14.50.35717），从 `e019e31` 起、覆盖 `files/` 后，三条 msbuild 命令即可产出全部三个二进制。

### 三个必须知道的坑

1. **`afxres.h` 要放进 `include\`**：`WeaselTSF.vcxproj` 把资源编译器的包含目录写成 `$(SolutionDir)\include`（不带 `%(AdditionalIncludeDirectories)`），
   `weasel.props` 里配的 rcshim 目录会被覆盖，所以要把 `build/rcshim/afxres.h` 复制到 `include\`。
2. **Boost 自动链接要的是 `wserialization`**，且库名带平台后缀（x64：`-x64-`，x86：`-x32-`）。
   同一个 serialization 库可以复制成 `libboost_wserialization-…`，但**必须剔除 `tss_shim.obj`**，
   否则与 `libboost_thread` 里的 `tss_pe.obj` 重复定义 `boost::tss_cleanup_implemented`（LNK2005）。
3. **WeaselServer 的 `lib64\` 要备齐** `atls.lib`、`rime.lib`、`weasel.lib` 与 boost 三个库；
   x64 Release 的库搜索路径是 `$(SolutionDir)\lib64`，x86 是 `$(SolutionDir)\lib`。

### WeaselTSF（weaselx64.dll / weasel.dll）

    msbuild WeaselTSF\WeaselTSF.vcxproj /p:Configuration=Release /p:Platform=x64 ^
            /p:PlatformToolset=v145 /p:BuildProjectReferences=false ^
            "/p:OutDir=<输出>\" "/p:IntDir=<中间>\" "/p:SolutionDir=<源码根>\"

- 先把 `WeaselUI.lib`/`WeaselIPC.lib` 放进 `OutDir`（链接器先在 OutDir 找）；
  两个工程各自 `msbuild …BuildProjectReferences=false` 先编一遍即可。
- x86 用 `/p:Platform=Win32`，产物名是 `weasel.dll`。

### WeaselServer（WeaselServer.exe）

见 `build/WeaselServer-build.md`；同样 `BuildProjectReferences=false`，并先编 `RimeWithWeasel`、`WeaselIPCServer`。

## 本版产物（2026-12-22，0.18.0 适配重编）

| 文件 | 大小 | sha256 |
|---|---|---|
| `weaselx64.dll` | 1,127,424 | `5324dc02e5749601…` |
| `weasel.dll` | 980,992 | `d2754f5ac95fdf21…` |
| `WeaselServer.exe` | 1,394,688 | `b1920788ae5b5b92…` |

三件 FileVersionRaw 均为 `0.18.0.0`；`WeaselServer.exe` 的 ZRM_VERSION 为 `1.5.0`（1.5.0 起随项目版本号）。
另附 `WeaselDeployer.exe`：0.18.0 官方 x64（1,200,128 B）+ 4 处「中→确定」资源补丁（sha256 `a9dc2ca46765f637…`）。

## 日常构建（轻量包装）

工程的权威构建仍是 msbuild（与上游一致）。日常只重编服务端时，用：

    D:\workspace\rea\zrm2000-intel\work\bld\build_server.cmd   # IPC + UI + IPCServer + RimeWithWeasel + WeaselServer

改 TSF 时用：

    D:\workspace\rea\zrm2000-intel\work\bld\build_tsf.cmd      # IPC/UI/TSF 的 x64 + x86

两者都是 vcvars64 + 若干条 msbuild /p:BuildProjectReferences=false 的包装，产物统一落在 input\weasel\output\。

链接选项：weasel.props 里加了 /OPT:REF /OPT:ICF，WeaselServer.exe 从 2.60 MB 压到约 1.37 MB（旧手链产物是 1.29 MB）。
