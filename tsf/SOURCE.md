# tsf/ 里的三个二进制是什么

`weaselx64.dll` / `weasel.dll` 是用 **Rime 小狼毫源码**自行编译的 Weasel TSF（文本服务，x64 / x86）；
`WeaselServer.exe` 是同源码树编译的算法服务（自然码64位定制）；
`WeaselDeployer.exe` 是 0.18.0 官方 x64 版 + 4 处「中→确定」对话框资源补丁。
Weasel 采用 **GPL-3.0**，因此本仓库同时提供对应源码：

- `tsf/src/` — 改动后的 21 个文件（20 个源码文件 + `WeaselServer.rc`）、unified diff、编译 shim、复现说明（README.md）
- `tsf/src/files/` — 21 个改动后的完整文件

## 上游

https://github.com/rime/weasel — 基线 `e019e31`（0.18.0 正式版之后的上游 master，2026-12-22）

`zrm-rime` 分支 = 6 个定制提交，rebase 在上游 `e019e31` 之上；`git diff upstream/master..zrm-rime` 与 `tsf/src/zrm-rime-tsf.patch` 一致。

## 改动摘要

1. `WeaselTSF/LanguageBar.cpp`：帮助文档改为打开随程序安装的 `zrm-rime-help.html`（程序目录 → 用户目录 → 项目主页）；语言栏菜单运行期删除「参加讨论」；「检查新版本」交给 WeaselServer；「每天自动检查更新」开关；`open()` 增加 `cmd /c start` 兜底。
2. `WeaselTSF/EditSession.cpp`：非内联 preedit 末尾补一个空格（仅显示）。
3. `WeaselServer/WeaselServer.rc`：3 个语言的托盘菜单删除「参加讨论」项（`WeaselTrayIcon.cpp` 运行期还按 ID/文字双重删除）。
4. `include/WeaselIPCData.h`：`Context` 增加 `mode`（进程内，不序列化）；`UIStyle` 对齐旧 69 字段布局。
5. `WeaselServer/WeaselServerApp.{h,cpp}`、`WeaselServer.cpp`、`include/WeaselUtility.h`、`resource.h`：移除 WinSparkle，改为 WinHTTP 手动「检查更新」（内置 Gitee 地址兜底）+ 每天自动检查开关/自动升级；`ZRM_VERSION`；`open_help()`；`mode` 传给 UI。
6. `RimeWithWeasel/RimeWithWeasel.cpp`：`mode` 计算与传递；删词模式（Shift+Delete）与 `zrm_blacklist.txt`；`_ZrmBlacklistRestore`（重新造词复活）；`zrm_keys.log` 调试。
7. `WeaselIPC/ContextUpdater.cpp`、`WeaselUI/{Layout.h,StandardLayout.cpp,StandardLayout.h,HorizontalLayout.cpp,WeaselPanel.cpp,WeaselPanel.h}`：编码行模式提示（字/调+简/繁、切形）与排版。
8. `WeaselUI/WeaselUI.cpp`、`WeaselUI/d2d.cpp`：原自然码式双层提示行（上行目标整句/当前目标词、下行 `编码│候选`；整句目标不进候选行）、无候选占位、上行 KaiTi +4pt。
9. `WeaselUI/{WeaselPanel.h,WeaselPanel.cpp,WeaselUI.cpp,StandardLayout.cpp,HorizontalLayout.cpp}`、`WeaselTSF/{CandidateList.cpp,WeaselTSF.h}`：2026-12-31 缓冲行鼠标点击修改——点击上行预览文字发动作码 6（TSF 转 Ctrl+Alt+Z + 两位字符序号），编辑候选注释以 `\x01` 开头携带替换后的整句预览（提交时用整句不入候选栏），鼠标点编辑候选发动作码 7（转 Ctrl+Alt+Y + 页内序号）；TSF 本体仅更新缓冲句、最后空格/回车提交。

## 编译

只编 WeaselTSF + WeaselIPC + WeaselUI 时**不需要 librime**；编 WeaselServer 需要 `rime.lib`（由 `rime.dll` 生成）。
两者都需要 ATL 静态库 + Boost 1.84（thread/chrono/serialization 自编）。
细节见 `tsf/src/README.md` 与 `tsf/src/build/WeaselServer-build.md`。

## 本版（2027-01-03 1.5.14 正式版）

| 文件 | 字节 | FileVersion | sha256 |
|---|---|---|---|
| weaselx64.dll | 1,084,928 | 0.18.0.0 | 36850aaf1b660463efa7d5e32b68f1460c8183a70b53b7b292deba45793232f2 |
| weasel.dll | 942,592 | 0.18.0.0 | 397770d661a1d4c9332ce5648ac9eb05614679ab5faf234351d73beb59584e0f |
| WeaselServer.exe | 1,328,640 | 0.18.0.0 | 727d3554f79615935303ac73d5a036feb8cdc579cac8ee7f12b12d89497f8e1b |

`WeaselServer.exe` 内嵌 ZRM_VERSION 为 `1.5.13`（自然码包版本，与上游版本独立）；自动升级安装包文件名改为 `zrm-rime-<版本>-setup.exe`。
