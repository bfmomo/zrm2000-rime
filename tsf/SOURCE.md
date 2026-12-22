# tsf/ 里的三个二进制是什么

`weaselx64.dll` / `weasel.dll` 是用 **Rime 小狼毫源码**自行编译的 Weasel TSF（文本服务，x64 / x86）；
`WeaselServer.exe` 是同源码树编译的算法服务（自然码2000 定制）；
`WeaselDeployer.exe` 是 0.18.0 官方 x64 版 + 4 处「中→确定」对话框资源补丁。
Weasel 采用 **GPL-3.0**，因此本仓库同时提供对应源码：

- `tsf/src/` — 改动后的 21 个文件（20 个源码文件 + `WeaselServer.rc`）、unified diff、编译 shim、复现说明（README.md）
- `tsf/src/files/` — 21 个改动后的完整文件

## 上游

https://github.com/rime/weasel — 基线 `e019e31`（0.18.0 正式版之后的上游 master，2026-12-22）

`zrm2000` 分支 = 6 个定制提交，rebase 在上游 `e019e31` 之上；`git diff upstream/master..zrm2000` 与 `tsf/src/zrm2000-tsf.patch` 一致。

## 改动摘要

1. `WeaselTSF/LanguageBar.cpp`：帮助文档改为打开随程序安装的 `zrm2000-help.html`（程序目录 → 用户目录 → 项目主页）；语言栏菜单运行期删除「参加讨论」；「检查新版本」交给 WeaselServer；「每天自动检查更新」开关；`open()` 增加 `cmd /c start` 兜底。
2. `WeaselTSF/EditSession.cpp`：非内联 preedit 末尾补一个空格（仅显示）。
3. `WeaselServer/WeaselServer.rc`：3 个语言的托盘菜单删除「参加讨论」项（`WeaselTrayIcon.cpp` 运行期还按 ID/文字双重删除）。
4. `include/WeaselIPCData.h`：`Context` 增加 `mode`（进程内，不序列化）；`UIStyle` 对齐旧 69 字段布局。
5. `WeaselServer/WeaselServerApp.{h,cpp}`、`WeaselServer.cpp`、`include/WeaselUtility.h`、`resource.h`：移除 WinSparkle，改为 WinHTTP 手动「检查更新」（内置 Gitee 地址兜底）+ 每天自动检查开关/自动升级；`ZRM_VERSION`；`open_help()`；`mode` 传给 UI。
6. `RimeWithWeasel/RimeWithWeasel.cpp`：`mode` 计算与传递；删词模式（Shift+Delete）与 `zrm_blacklist.txt`；`_ZrmBlacklistRestore`（重新造词复活）；`zrm_keys.log` 调试。
7. `WeaselIPC/ContextUpdater.cpp`、`WeaselUI/{Layout.h,StandardLayout.cpp,StandardLayout.h,HorizontalLayout.cpp,WeaselPanel.cpp,WeaselPanel.h}`：编码行模式提示（字/调+简/繁、切形）与排版。
8. `WeaselUI/WeaselUI.cpp`、`WeaselUI/d2d.cpp`：原自然码式双层提示行（上行缓冲/预览、下行 `编码│候选`）、无候选占位、上行 KaiTi +4pt。

## 编译

只编 WeaselTSF + WeaselIPC + WeaselUI 时**不需要 librime**；编 WeaselServer 需要 `rime.lib`（由 `rime.dll` 生成）。
两者都需要 ATL 静态库 + Boost 1.84（thread/chrono/serialization 自编）。
细节见 `tsf/src/README.md` 与 `tsf/src/build/WeaselServer-build.md`。

## 本版（2026-12-22 适配 Weasel 0.18.0 重编）

| 文件 | 字节 | FileVersion | sha256 |
|---|---|---|---|
| weaselx64.dll | 1,127,424 | 0.18.0.0 | 5324dc02e57496016616bca8fd9ed250a25b0efa29a7b937b46469bf63e7217a |
| weasel.dll | 980,992 | 0.18.0.0 | d2754f5ac95fdf21b545f729214ee6b06f7f51dc2a2b51ffdea2145010ec960e |
| WeaselServer.exe | 1,394,688 | 0.18.0.0 | 6fce39f9857ed68c33acadd952506f578f72e7846caae83d4dcb50f64164922e |

`WeaselServer.exe` 内嵌 ZRM_VERSION 仍为 `1.4.0`（自然码包版本，与上游版本独立）。
