## 1.3.0（2026-12-15）：借鉴 rime-moran 的 P0–P2（Win8.1+/Win7 同版同发）

- **P0 自动测试**：新增 `tests/`（mira 引擎层回归，`tests/run-tests.sh` + GitHub Actions `.github/workflows/mira.yml`）。
  覆盖 26 个一级简码、形码/词形码/整句、pin/万灵药加词等；`zrm2000` 与 `zrm2000_lite` 各 53 个 case（共 106 条断言）。
- **P1 八股文语法模型**：两个 schema 挂上 `grammar: {language: zh-hans-t-essay-bgw, collocation_max_length: 4, collocation_min_length: 3}`，
  同目录新增 `zh-hans-t-essay-bgw.gram`（40.9 MB，librime-octagram）。**没有开 `contextual_suggestions`**：实测它会把整句候选推到 6 码词前（lite 的 `uitibr` 由「实体」变「试题不人」），只用 grammar 参与整句解码后（另修复 `zrm_word_shape.lua` 的 char_shape 顺序不确定性，见 docs）106 PASS / 0 FAIL。
- **P2 pin / 万灵药加词**：`lua/zrm_pin.lua`（自 rime-moran `moran_pin.lua` 移植，GPLv3，作者 kuroame）
  - Ctrl+T 置顶/取消当前候选（📌；独立 `LevelDb("zrm_pin")`，同码最多 8 个，不参与普通调频）；
  - `新编码//旧编码` → 选第 2 项（旧编码候选）上屏 → 该词以新编码登记；再打新编码出它；
  - `speller/alphabet` 加 `/`（`/` 单个仍出「、」、`\` 仍出「、」，已加测试）。配置在 schema 的 `zrm.pin`。
- 安装器：`setup.ps1`（stage2/stage）与 `install.ps1` 的文件复制清单加入 `zh-hans-t-essay-bgw.gram`；stage2/stage 已同步。
- 未动版本号、未重打安装包、未提交/推送；Win7（stage7）未同步。

- **本机部署 22:12**：已复制到 `%APPDATA%\Rime`（备份 `zrmbak-p0p2-20261215`），WeaselDeployer /deploy 成功、重启 WeaselServer；`default.custom.yaml` 加 `switcher/caption: "〔方案选单〕"` 解决方案菜单繁体；**去掉遗留的「全拼」**（`luna_quanpin.schema.yaml` 等，AppData + stage2/stage + setup 清单）。`,.` 切词已加回归测试（输入中 `,` 改候选组；不输入时 `,`/`.` 仍为「，」「。」）。

## 1.2.3（2026-12-07）

- Windows 7 支持：安装器检测到 6.1 时改用内置小狼毫 0.14.3（官方 0.15+ 要求 Win8.1，
  0.17.4 安装器会直接拒绝），并跳过按 Win8.1 编译的自定义 TSF/WeaselServer。
- Win8.1/10/11 仍为 0.17.4 + 自定义组件（删词、菜单、提示）。

## 1.2.2（2026-12-07）

- **Windows 7 兼容**：安装脚本改用 PowerShell 2.0 可用的写法（自定义 SHA-256、
  去掉 Get-FileHash / [string]::IsNullOrWhiteSpace / -Tail / -File），并增加
  32 位注册表 Wow6432Node 回退；Win7 上原来会在「定位小狼毫目录」直接报错退出。
- 小狼毫静默安装返回非 0 时改为交互安装，便于看到失败原因。
- WeaselServer.exe 版本号 1.2.2。

## 1.2.1 重建 3（2026-11-30）

- **新增「词典组」**：默认精简版（词频 < 1000 的多字词剔除，单字全保留），完整版保留为另一方案。
  切换键 **Ctrl+Shift+F4**（原生方案选单）；原「设置菜单」移到 **Ctrl+Shift+F3**。
- 语言栏菜单本地化（隐藏「参加讨论」、帮助打开本地 `zrm2000-help.html`），改为运行期删项，`.rc` 保持上游。

# 更新记录

## 1.2.1 — 2026-11-27

- **修复崩溃**：AutoCAD / 百度网盘等富文本程序里输入汉字时崩溃——内联候选不再在编码末尾补空格（避免 `ShiftStart(sel_cursor)` 光标偏移错位；候选窗里仍保留空格）。
- **移除自动联网**：删除上游 WinSparkle 自动更新器（不再每天访问 rime.github.io），`WinSparkle.dll` 停用。
- **检查更新改为比对 Gitee 标签**：手动「检查更新/检查新版本」改为读取 `gitee.com/shenzewen-ts/zrm2000-rime` 的 tags，取最大版本号与本地比对；有新版才提示下载。
- 语言栏「检查新版本」统一走 WeaselServer 的版本比对逻辑，不再硬编码 GitHub 地址。
- 新增随包 `联网情况说明.md`；使用说明补充「六、联网说明」与「七、用户数据备份」。
- 发布包清理个人自造词（`custom_phrase.txt` 仅保留通用新词），不含用户词频 / 自造词。
- **修复卡死**：「检查更新」改为后台线程 + 严格超时（3~10 秒），不再阻塞输入法服务（此前网络异常时会卡住所有正在打字的程序，甚至桌面）。

## 1.2.0 — 2026-11-25

- **3 码内单字优先**：输入 ≤3 码时，单字候选排在词/句之前（「字优先」档下；「调频优先」档不干预）。
- **双字词「首末形码」6 码**：词码(4) + 首字主形 + 末字主形；**形码可只输一部分就调序**，并显示剩余形码（4 码显示 2 个；5 码把匹配词排到最前并显示剩 1 个；6 码精确）。
- **新增开关**「字优先 / 调频优先」（`freq_first`）。
- **新增开关**「字符集·简 / 简繁」（`charset_trad`）；**移除「罕用」**（词库无生僻字条目，空转）。
- **编码行行首显示当前模式**（`字简`/`字繁`/`调简`/`调繁`/`切形`），由客户端原生绘制（不再占用候选注释）。
- **只输 1 码只显示 3 个高频单字**：第 1 空格上屏、第 2 `;`、第 3 `'`，且不显示剩余编码。
- **编码内光标移动由左右箭头改为 `,` / `.`**（手不离开主键区）。
- **第 2 / 3 候选显示快选键 `;` / `'`**。
- **设置菜单（Ctrl+Shift+F4）简化为 3 项**。
- 移除候选注释里重复的模式提示（`[字简]`），模式统一到编码行行首。
- **安装包构建注意（重要）**：`setup.ps1` 必须保存为 **UTF-8 带 BOM**（首字节 `EF BB BF`）。PowerShell 5.1 会把无 BOM 的 `.ps1` 按 ANSI/GBK 读，含中文的行会吞掉引号导致整段解析失败（表现为装到一半 `ParserError / TerminatorExpectedAtEndOfString`）。**打包前务必用 `[System.Management.Automation.Language.Parser]::ParseFile` 校验一遍。**

## 1.1.0 — 2026-11-21

- 菜单「帮助文档」改为打开随程序安装的 `zrm2000-help.html`：先找程序目录（WeaselRoot），再找 `%APPDATA%\Rime`，都没有才打开项目主页（不再使用 `%PUBLIC%\z.htm`）。
- 移除菜单「参加讨论」：原页面无内容，帮助文档内已有入口。
- 菜单「检查新版本」改指向本项目的 Releases 页面（不再走小狼毫上游的更新源）。
- 安装包新增 `version.json`、`zrm2000-help.html`、`tsf/`（自编译的 Weasel TSF），安装脚本一并处理帮助文件与 TSF（TSF 部分需要管理员）。
- 修正 UIStyle 反序列化：本机 WeaselServer 的 UIStyle 是 0.16.x 的 69 字段版（无 vertical_right_to_left），此前按 0.17.4 字段表解析导致布局值整体错位（间距/边距/阴影全读错），现已逐字段对齐；这也是之前"改间距没反应"的根因。
- 修正 `weasel.custom.yaml`：布局项必须放在 `style/layout/` 下，原来直接写在 `style:` 下被全部忽略。
- 候选间距 `candidate_spacing` 定为 12（配合 `hilite_spacing` 6），候选词与下一个序号之间留白。
- 单字候选后面显示**辅助形码**（输入 `zi` 显示 `aa/bz/pa…`；输入 `zirj` 显示各字自己的形码），由 `lua/zrm_code_hint.lua` 计算。
- 输入条编码末尾补一个空格（仅显示，不进入上屏文本）。
- 另附**集成安装包**（Release 资产名 `zrm2000-rime-1.1.0-setup.exe`，本地文件名 `小狼毫-自然码-1.1.0.exe`）：一次装好小狼毫 0.17.4 + 自然码2000 + 改过的输入法组件，自动精简方案列表（只留 自然码2000 与 全拼），适合贴吧/网盘分发。
- 安装脚本：lua 模块改为「先删目录再逐个复制」，避免重复安装变成 lua\\lua 导致 rime.lua 找不到模块（表现为只有编码、没有候选）。
- 新增 `install.cmd` 启动器：用 `-ExecutionPolicy Bypass` 调 PowerShell 并解除下载阻止标记，双击即可安装（解决默认策略下 ".ps1 被禁"）。
- 安装说明补充常见问题（脚本被禁、文件被阻止、UAC 取消、装完没变化）与 install.ps1 → install-tsf.ps1 的两步流程（UAC、备份位置、跳过与回退）。
- 依 GPL-3.0 随包提供 TSF 的**对应源码**：`tsf/src/`（补丁 + 4 个改动文件 + 编译说明），Release 另附完整源码包 `zrm2000-tsf-src-1.1.0.zip`。
- 帮助文档「网盘安装包」改为「网络空间下载地址」（https://bfmomo.ysepan.com/#/ml/1556397）。
