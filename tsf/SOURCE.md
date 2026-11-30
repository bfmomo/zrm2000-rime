# tsf/ 里的两个二进制是什么

`weaselx64.dll` / `weasel.dll` 是用 **Rime 小狼毫源码**自行编译的 Weasel TSF（文本服务，x64 / x86）；
`WeaselServer.exe` 是同源码树编译的算法服务（自然码2000 定制：手动「检查更新」）。
Weasel 采用 **GPL-3.0**，因此本仓库同时提供对应源码：

- `tsf/src/` — 改动后的 15 个文件、unified diff、编译 shim、复现说明（README.md）
- Release 资产 `zrm2000-tsf-src-1.2.1.zip` — **完整源码树**（基于 rime/weasel 提交 `f96ed24`，含全部改动，去掉 .git）

## 上游

https://github.com/rime/weasel （基线提交 `f96ed24`，代码比 0.17.4 标签新）

## 改动摘要

1. `WeaselTSF/LanguageBar.cpp`：帮助文档改为打开随程序安装的 `zrm2000-help.html`（程序目录 → 用户目录 → 项目主页）；删除「参加讨论」；「检查新版本」交给 WeaselServer；`open()` 增加 `cmd /c start` 兜底。
2. `WeaselTSF/EditSession.cpp`：输入条编码末尾补一个空格（仅显示）。
3. `WeaselTSF/WeaselTSF.rc`：三个语言菜单删除「参加讨论」。
4. `include/WeaselIPCData.h`：`Context` 增加 `mode`（进程内，不序列化）；`UIStyle` 按 0.16.x 的 69 字段布局对齐。
5. `WeaselServer/WeaselServerApp.{h,cpp}`、`WeaselServer.cpp`、`RimeWithWeasel.cpp`：移除 WinSparkle，改为 WinHTTP 手动检查更新（内置 Gitee 地址兜底）；`mode` 传给 UI。
6. `WeaselIPC/ContextUpdater.cpp`、`WeaselUI/{Layout.h,StandardLayout.cpp,StandardLayout.h,HorizontalLayout.cpp,WeaselPanel.cpp,WeaselPanel.h}`：编码行模式提示与排版。

## 编译

只编 WeaselTSF + WeaselIPC + WeaselUI 时**不需要 librime**；编 WeaselServer 需要 `rime.lib`（由 `rime.dll` 生成）。
两者都需要 ATL 静态库 + Boost 1.84（thread/chrono/serialization 自编）。
细节见 `tsf/src/README.md` 与 `tsf/src/build/WeaselServer-build.md`。
