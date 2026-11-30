# Weasel 修改版源码（自然码2000）

本目录是随包三个二进制对应的**完整对应源码**（GPL-3.0）：

| 二进制 | 工程 | 说明 |
|---|---|---|
| @BT@tsf/weaselx64.dll@BT@、@BT@tsf/weasel.dll@BT@ | WeaselTSF + WeaselIPC + WeaselUI | 文本服务（x64 / x86） |
| @BT@tsf/WeaselServer.exe@BT@ | WeaselServer + RimeWithWeasel + WeaselIPC | 算法服务（含「检查更新」改造） |

另外包含对 @BT@WeaselDeployer.exe@BT@ 的资源改动工具（不是重新编译）。

- 上游：https://github.com/rime/weasel
- 基线：@BT@78ca35b@BT@（@BT@zrm2000@BT@ 分支与 @BT@master@BT@ 的分叉点；比 0.17.4 标签新）
- 许可证：GPL-3.0（见上游 @BT@LICENSE.txt@BT@）

## 约定：不改 @BT@.rc@BT@

@BT@WeaselServer.rc@BT@ / @BT@WeaselTSF.rc@BT@ 是 **UTF-16**，git 视为二进制，改一次就无法与上游合并。
所以「参加讨论」等菜单项**一律在运行期用 @BT@DeleteMenu@BT@ 隐藏**，两个 @BT@.rc@BT@ 保持与上游逐字节一致
（@BT@WeaselServer.rc@BT@ 对应托盘菜单，@BT@WeaselTSF.rc@BT@ 对应语言栏菜单，是两份资源，两边都要处理）。

## 改动清单（15 个文件）

### WeaselTSF / 公共头（3）

| 文件 | 改动 |
|---|---|
| @BT@WeaselTSF/LanguageBar.cpp@BT@ | 帮助文档改为打开随程序安装的 @BT@zrm2000-help.html@BT@（程序目录 → 用户目录 → 项目主页）；语言栏两处菜单（@BT@TrackPopupMenuEx@BT@ / @BT@InitMenu@BT@）运行期删除「参加讨论」；「检查新版本」转交 WeaselServer；@BT@open()@BT@ 增加 @BT@cmd /c start@BT@ 兜底 |
| @BT@WeaselTSF/EditSession.cpp@BT@ | 输入条编码末尾补一个空格（仅显示，避免 @BT@ShiftStart@BT@ 光标偏移） |
| @BT@include/WeaselIPCData.h@BT@ | @BT@Context@BT@ 增加 @BT@mode@BT@（进程内用，不序列化）；@BT@UIStyle@BT@ 按 0.16.x 的 69 字段布局对齐 |

### WeaselServer / RimeWithWeasel（5）

| 文件 | 改动 |
|---|---|
| @BT@WeaselServer/WeaselServerApp.h@BT@ | 移除 WinSparkle，改 WinHTTP「检查更新」：注册表值不存在时用内置 Gitee 地址；@BT@ZRM_VERSION@BT@；@BT@open_help()@BT@；@BT@execute()@BT@ 只在 @BT@/deploy@BT@ 时 @BT@SW_HIDE@BT@ |
| @BT@WeaselServer/WeaselServerApp.cpp@BT@ | 去掉 WinSparkle 初始化，挂接新的检查更新与本地帮助 |
| @BT@WeaselServer/WeaselServer.cpp@BT@ | 启动/退出流程配合上述改动 |
| @BT@WeaselServer/WeaselTrayIcon.cpp@BT@ | @BT@CustomizeMenu()@BT@ 运行期删除「参加讨论」（托盘菜单） |
| @BT@RimeWithWeasel/RimeWithWeasel.cpp@BT@ | 把 @BT@mode@BT@（字简/调简/切形…）随上下文传给 UI；@BT@_UpdateUI@BT@/@BT@_Respond@BT@ 相应调整 |

### WeaselIPC / WeaselUI（7）

| 文件 | 改动 |
|---|---|
| @BT@WeaselIPC/ContextUpdater.cpp@BT@ | 读取 @BT@mode@BT@ 字段 |
| @BT@WeaselUI/Layout.h@BT@、@BT@StandardLayout.cpp/.h@BT@、@BT@HorizontalLayout.cpp@BT@ | 新增 @BT@GetModeRect()@BT@；编码行模式提示占位、预编辑区偏移 |
| @BT@WeaselUI/WeaselPanel.cpp/.h@BT@ | 编码行行首绘制当前模式；@BT@_TextOut@BT@ 增加对齐参数 |

## 目录

- @BT@zrm2000-tsf.patch@BT@ — 相对基线 @BT@78ca35b@BT@ 的 unified diff（15 个文本文件；@BT@.rc@BT@ 不再包含）
- @BT@files/@BT@ — 15 个改动后的完整文件（按仓库内路径摆放，可直接覆盖；文本为 LF）
- @BT@build/@BT@ — 编译辅助：@BT@rcshim/afxres.h@BT@（无 MFC 时的资源 shim）、@BT@boostshim/tss_shim.cpp@BT@、@BT@weasel.props.example@BT@、@BT@WeaselServer-build.md@BT@
- @BT@tools/@BT@ — @BT@patch_deployer_dialog.py@BT@（Deployer 资源补丁）、@BT@make_quanpin.py@BT@、@BT@quanpin.schema.yaml@BT@

## 编译

公共依赖：ATL 静态库（@BT@atls.lib@BT@）、Boost 1.84 头文件；@BT@thread@BT@/@BT@chrono@BT@/@BT@serialization@BT@ 需自编静态库（b2 不认 VS18）。

实测环境：VS 18 BuildTools（MSVC 14.50.35717），从 @BT@78ca35b@BT@ 起、覆盖 @BT@files/@BT@ 后，三条 msbuild 命令即可产出全部三个二进制。

### 三个必须知道的坑

1. **@BT@afxres.h@BT@ 要放进 @BT@include\@BT@**：@BT@WeaselTSF.vcxproj@BT@ 把资源编译器的包含目录写成 @BT@$(SolutionDir)\include@BT@（不带 @BT@%(AdditionalIncludeDirectories)@BT@），
   @BT@weasel.props@BT@ 里配的 rcshim 目录会被覆盖，所以要把 @BT@build/rcshim/afxres.h@BT@ 复制到 @BT@include\@BT@。
2. **Boost 自动链接要的是 @BT@wserialization@BT@**，且库名带平台后缀（x64：@BT@-x64-@BT@，x86：@BT@-x32-@BT@）。
   同一个 serialization 库可以复制成 @BT@libboost_wserialization-…@BT@，但**必须剔除 @BT@tss_shim.obj@BT@**，
   否则与 @BT@libboost_thread@BT@ 里的 @BT@tss_pe.obj@BT@ 重复定义 @BT@boost::tss_cleanup_implemented@BT@（LNK2005）。
3. **WeaselServer 的 @BT@lib64\@BT@ 要备齐** @BT@atls.lib@BT@、@BT@rime.lib@BT@、@BT@weasel.lib@BT@ 与 boost 三个库；
   x64 Release 的库搜索路径是 @BT@$(SolutionDir)\lib64@BT@，x86 是 @BT@$(SolutionDir)\lib@BT@。

### WeaselTSF（weaselx64.dll / weasel.dll）

    msbuild WeaselTSF\WeaselTSF.vcxproj /p:Configuration=Release /p:Platform=x64 ^
            /p:PlatformToolset=v145 /p:BuildProjectReferences=false ^
            "/p:OutDir=<输出>\" "/p:IntDir=<中间>\" "/p:SolutionDir=<源码根>\"

- 先把 @BT@WeaselUI.lib@BT@/@BT@WeaselIPC.lib@BT@ 放进 @BT@OutDir@BT@（链接器先在 OutDir 找）；
  两个工程各自 @BT@msbuild …BuildProjectReferences=false@BT@ 先编一遍即可。
- x86 用 @BT@/p:Platform=Win32@BT@，产物名是 @BT@weasel.dll@BT@。

### WeaselServer（WeaselServer.exe）

见 @BT@build/WeaselServer-build.md@BT@；同样 @BT@BuildProjectReferences=false@BT@，并先编 @BT@RimeWithWeasel@BT@、@BT@WeaselIPCServer@BT@。

## 本版产物（1.2.1 重建）

| 文件 | 大小 | sha256 |
|---|---|---|
| @BT@weaselx64.dll@BT@ | 1,120,256 | @BT@60da8ba3be0a378d…@BT@ |
| @BT@weasel.dll@BT@ | 974,336 | @BT@9eec90a1be7306fd…@BT@ |
| @BT@WeaselServer.exe@BT@ | 2,563,584 | @BT@d03833f9a825c504…@BT@ |

（WeaselServer.exe 比上一版 1,287,168 B 大，是 msbuild 默认链接未做 @BT@/OPT:REF,ICF@BT@ 的静态 boost；
导入表与上一版一致：@BT@rime.dll@BT@ / @BT@WINHTTP.dll@BT@ / @BT@IMM32@BT@ / D2D / DWrite / D3D11 / DXGI。）

## 日常构建（轻量包装）

工程的权威构建仍是 msbuild（与上游一致）。日常只重编服务端时，用：

    D:\workspace\rea\zrm2000-intel\work\bld\build_server.cmd   # IPC + UI + IPCServer + RimeWithWeasel + WeaselServer

改 TSF 时用：

    D:\workspace\rea\zrm2000-intel\work\bld\build_tsf.cmd      # IPC/UI/TSF 的 x64 + x86

两者都是 vcvars64 + 若干条 msbuild /p:BuildProjectReferences=false 的包装，产物统一落在 input\weasel\output\。

链接选项：weasel.props 里加了 /OPT:REF /OPT:ICF，WeaselServer.exe 从 2.60 MB 压到约 1.37 MB（旧手链产物是 1.29 MB）。
