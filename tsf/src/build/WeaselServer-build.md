# 编译 WeaselServer.exe（自然码2000 定制版）

实测环境：VS 18 BuildTools（MSVC 14.50，**未装 ATL/MFC 组件**）、Boost 1.84 源码、librime 头 + 已安装 `rime.dll`。

## 1. 准备

1. `weasel.props`（见 `weasel.props.example`）放到源码根目录，设置：
   - `BOOST_ROOT`；
   - `ZRM_ATL_INCLUDE` = ATL 头目录（`.../atlmfc/include`）；
   - `ZRM_RCSHIM` = 本目录 `rcshim`（提供 `afxres.h`）。
2. `librime`：把 librime 的 `rime_api.h` 放到 `librime/include/`；
   用已安装的 `rime.dll` 生成导入库（只取 `rime_` 开头的 C 接口）：
   `dumpbin /exports rime.dll > exports.txt` → 写 `rime.def` →
   `lib /def:rime.def /machine:x64 /out:librime/build/lib/Release/rime.lib`
3. Boost 静态库（b2 不认 VS18，手工编）：
   - thread：`libs/thread/src/{future.cpp, win32/thread.cpp, win32/thread_primitives.cpp, win32/tss_pe.cpp}`
   - chrono：`libs/chrono/src/{chrono.cpp, process_cpu_clocks.cpp, thread_clock.cpp}`
   - serialization：`libs/serialization/src/*.cpp`（全量，含宽字符归档）
   编法 `cl /c /O2 /MT /EHsc /std:c++17 /DBOOST_ALL_NO_LIB -I<boost>` + `lib`，
   输出名必须带 `-vc143-mt-s-x64-1_84`（MSVC 的 auto-link 仍请求 vc143 名），放到 `lib64/`。

## 2. 编译

`call vcvars64.bat` 后：

    set SolutionDir=<源码根>\
    set BOOST_ROOT=<boost>
    msbuild WeaselServer\WeaselServer.vcxproj /p:Configuration=Release /p:Platform=x64 ^
            /p:PlatformToolset=v145 /p:BuildProjectReferences=false ^
            /p:IntDir=<中间目录>\ /p:OutDir=<输出目录>\

- 必须 `BuildProjectReferences=false`：否则会去找 v100 工具集的兄弟工程。
- 链接器先在 `OutDir` 找 `WeaselUI.lib` / `WeaselIPC.lib` —— 先把这两个既有 lib 复制过去。

## 3. 直接手链

`link /SUBSYSTEM:WINDOWS /MACHINE:X64` + 本工程 obj（含 `WeaselServerApp.obj`）+
`RimeWithWeasel.obj`、`WeaselServerImpl.obj`、`WeaselUtility.obj`、`SecurityAttribute.obj` +
`WeaselServer.res` + `rime.lib WeaselUI.lib WeaselIPC.lib libboost_{serialization,thread,chrono}-vc143-mt-s-x64-1_84.lib atls.lib`
+ `imm32 usp10 d2d1 dwrite d3d11 dxgi dcomp shcore comctl32 shlwapi gdiplus msimg32 winmm` + 系统库。

## 4. 验证

- `dumpbin /dependents` 应含 `rime.dll` … `WINHTTP.dll`；
- 字符串里应有内置的 Gitee 更新地址，且**不含**“未配置更新地址”；
- 用 /MT 静态 CRT，导入表与发行版一致。
