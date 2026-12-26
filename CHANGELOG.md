## 1.5.8（2026-12-26）— 新增「四码单字优先 / 词语优先」开关，默认单字优先

- **新开关 `four_phrase_first`（四码排序）**：默认 `reset: 0` = **单字优先**。在 **Ctrl+Shift+F3 设置菜单第 4 项**（`四码单字/词语优先：单字优先` / `词语优先`）或 **Ctrl+Shift+F4 方案选单**最后一项切换；完整、精简（含 Win7）三套 schema 的 `switches` 都带这个开关，默认都是单字优先。
- **单字优先（2026-12-26 同版本修订）**：用户反馈 wjyy 在字优先下仍是 武警医院、外接音源、万应 排在 顽 前面。现改为：自造/置顶/高频记忆词最多 3 个保底前置 → **全部整码单字**按 Rime 原始频度顺序 → 其余普通候选（原始频度序）；不再沿用 1.5.4 的“只补至多2个单字进前5席”。实测 lite：`wjyy` → 顽、魭、武警医院、外接音源、万应…；`xdyy` → 翔、详、鱶、相应、响应、现代远程教育…；`yijy` → 镱、铱、镒、钇、帟、鉯、觺、釶、鏔、鉇、已经、一经、远程教育…（10个整码单字在前，第11是已经）；`jmbj` → 兼、贱、賎、减半、界面布局、兼办…；`jixx` → 急、机械、技协、鸡血…。
- **词语优先**：切到词语优先后，四码不提前单字，仍保留自造/置顶/高频记忆词最多 3 个的保底前置，其余完全按 Rime 原始频度顺序。实测精简词典 `yijy` → 已经、一经、远程教育、意境、一惊、易经…（`镱`、`铱` 第16/17位）；`xdyy` → 相应、响应、现代远程教育、想赢、相映、相迎、新的一页、翔、详、鱶…。3 码仍至少先出 5 个单字、2 码仍按原始频度；1.5.7 的“完整匹配后末尾追加前两码单字”照旧只在末尾追加（两种模式都不提前）；`freq_first`（调频优先）仍整体透传、不受此开关影响。
- **实现**：`lua/zrm_single_priority.lua` 的 n==4 单字优先分支增加 `not ctx:get_option("four_phrase_first")`，并把原 1.5.4 的 lead/extra 补位改为收集全部整码单字先 yield；`lua/zrm_settings_def.lua` 追加第 4 项；`zrm2000.schema.yaml`、`zrm2000_lite.schema.yaml`（及 Win7 的 `zrm2000_win7.schema.yaml`）的 switches 增加 `four_phrase_first` / `reset: 0` / `states: [ 单字优先, 词语优先 ]`。
- **] 翻页到追加单字自动切码（同版本再修订）**：`lua/zrm_no_initials.lua` 的 `init` 新连 `update_notifier`：输入/光标不变、高亮从词变为追加单字、该候选 `span` 末端还在光标前且无已选段时，自动把 `ctx.caret_pos` 设到候选 `_end`——`wjdi` 翻页到“弯/丸…”后缓冲行立即成为 `wj di`。随后输入形码 `yy` → `wjyy di` 得 万应/顽/魭，按 `2` 得 `顽di`；余下 `di` 是下一组，敲 `uw` → `1 敌` → `1` 上屏“顽敌”。普通打字（input改变）不触发；已有已选段不触发；1.5.5 的 `select_notifier` 原样保留。
- **验证**：MIRA 主测试 **284 PASS / 0 FAIL**（规则 1 + full 132 + lite 151）：纯 Lua 规则更新为整码单字全部优先的期望并新增 wjyy 回归；full / lite 的 yijy/xdyy/jmbj/jixx/wjyy 断言同步为“整码单字在前、普通词在后”的实际顺序；Ctrl+Shift+F3 第4项切换后词语优先、再切回单字优先的断言也更新。另在 lite 加 `paging_compose` 5 条：`wjdi]` 翻到追加单字时自动切成 `wj di`；`]yy` → 万应/顽/魭；`]yy2` → 顽di；`]yy2uw` → 1敌；`]yy2uw1` → 上屏“顽敌”。Win7 方案 schema 132 PASS，Win7+lite 151 PASS。
## 1.5.7（2026-12-25）— 2码及多码完整匹配后追加首字单字（逐字成词）；候选条纯简拼按码长限额

- **2 码及以上完整匹配之后追加“首字单字”**：输入 2 码及以上（含 3/4 码与 >4 多码）时，先按原有规则列出全部完全匹配的字、词（高频/置顶/自造等排序与 1.5.4 规则不变，词量仍按前面限额控制）——随后在列表末尾追加匹配**前两码**的单字候选（词库频度序；前两码没有单字时退到第一码；已出现过的同名单字不重复）。这些单字就在同一个候选列表里，可翻页查找，**不用切编码**。选中它只吃掉前两码（一码情形吃一码），Rime 自动把剩余编码作为下一组候选，继续选字成词。例（精简词典）：`xdyy` 前 10 项不变（相应、响应、现代远程教育、翔、详、想赢、相映、相迎、新的一页、鱶），之后接 想、向、像、象、相…；`uijj` → 市场经济、事出紧急、是、时…，选 3“是”后余 `jj` → 经济 → “是经济”；`xgy` → 新工艺、习惯于、下个月、小、下…，选 4“小”后余 `gy` → 乖… → “小乖”；`dfu` → 电风扇、地方税、大丰收、扽、扥、抌；**多码 `zsdovu` → 总舵主、总、宗、纵…**（总舵主后补前两码 zs 的首字单字，共 73 项；选 2“总”后余 `dovu` 继续出下一组候选）；`vhwulq` → 账务、璋、张、长…；**2 码 `ms` → 夫人、没、吗、么…**（前两码 ms 只有词没有单字 → 退单码 m）。实现：`lua/zrm_single_priority.lua` 在原有排序输出完成后 `append_prefix_singles`（仅纯字母 n>=2、光标在码尾、未选字时追加；`ctx.composition==nil` 的纯 Lua 规则测试 stub 自动跳过）。
- **纯简拼候选按码长限额（频度优先）**：候选条内纯简拼词（编码＝各字读音首码）按 Rime 原始频度顺序只保留前 N 个——**两码 4 个、三码 3 个、四码 2 个**（`zrm_abbrev.abbrev_quota`），由 `zrm_no_initials` 执行。1.5.3 的“仅低频简拼≤2个”被此统一限额取代；真实全双拼词、单字、普通词语不受影响也不占名额。实测四码 `xdyy` 的 6 个简拼只剩 2 个（现代远程教育、新的一页；现代意义/现代语言/现代英语/像刀一样不再出现），`yijy` 留远程教育、遗传基因，`jmbj` 留界面布局、居民搬家，`bhvu` 仍是帮助、帮主、绑住、不坏之身、变化之术；三码 `bjb` 4→3（去并具备），`dyh` 6→3（留多元化、多样化、多用户）；两码两种词典实测纯简拼都不足 4 个（上限已在 `zrm_abbrev.abbrev_quota` 回归覆盖）。>4 码、单引号辅助码与造词切分中间态保持原规则。
- 验证：MIRA 主测试 **265 PASS / 0 FAIL**（规则 1 + full 125 + lite 139）、Win7 方案 schema 125 PASS、其 lite 用例 139 PASS；新增 2/3/4 码与多码追加首字单字的顺序、翻页可见（候选数≥90）、选中追加单字后自动进入下一组并续选成词，以及纯简拼限额的回归。Win10 主包 `WeaselServer.exe` 为 ZRM_VERSION 1.5.7（1,395,200 B，SHA-256 `54494c57207f29582789ee59d06c05c5a15c1b551056e6078c9a715cf1c56faf`）；Win7 包仍用已简体化的官方 0.14.3 x86 + 新 Lua。安装包禁带自造词闸门、Win7 简体菜单与 PowerShell 2.0 兼容安装脚本沿用 1.5.6。

## 1.5.6（2026-12-24）— Win7安装器热修：兼容系统自带PowerShell 2.0；界面组件替换失败不再中断整套安装
- **现象**：1.5.4/1.5.5的Win7专用包在真实Win7上运行后仍显示原繁体托盘菜单、新排序/简拼修复均未生效，重启后不能切换中文。原因是1.5.4加入的简体界面/方案清理段位于TSF与Lua安装之前：其中使用了仅PowerShell 3.0+才支持的 `Get-ChildItem -File`，而Win7 SP1默认是PowerShell 2.0；在脚本 `$ErrorActionPreference='Stop'` 下该段一旦报错就跳到最外层catch，后面的TSF注册、28个Lua文件、配置复制和全新部署全被跳过。官方安装的旧服务/菜单仍在，故界面与功能都像没装。
- **Win7安装脚本重写兼容**：简体界面与方案清理段全部改为PowerShell 2.0可用写法（`Get-ChildItem ... | Where-Object { -not $_.PSIsContainer }`，去掉PS3+表达式赋值等），并通过Windows PowerShell解析器及`-DryRun`演练。此段成为**非致命增强**：任何界面/清理异常只记WARNING，绝不再阻断TSF、Lua、配置等主安装。
- **界面exe可靠替换**：`WeaselServer.exe` / `WeaselDeployer.exe`替换前循环停止残留进程，最多4轮重试、每轮SHA-256核对，必要时先把占用中的旧文件改名 `.zrm-old` 再写新文件，失败则还原旧文件。若连改名也被锁，自动把新exe暂存在安装目录 `zrm-ui-new` 并写入 `PendingFileRenameOperations`，由Windows下次启动时替换；状态记在 `%APPDATA%\zrm-win7-ui-status.txt`（`OK`或`SCHEDULED_REBOOT`）。
- **可诊断、不假成功**：NSIS现检查setup.ps1退出码。退出码1显示红色“安装未完成”并保留 `%TEMP%\zrm2000-win7-setup-*.log`路径；退出码2显示“主程序/TSF/Lua已处理，但简体界面或方案整理未全部完成，请先重启再运行一次安装包”，不再静默装完假象。脚本仍使用官方0.14.3 x86引擎目录与已验证的简体x86文件，1.5.5的新Lua修复一并包含。
- 主包 `WeaselServer.exe` x64 重编为 ZRM_VERSION 1.5.6（1,395,200 B，SHA-256 `3b07098a8fa4be2b02e435dbe6ca03e615065e0f381eb8f6578511462fdcae20`）；Win7包继续简体化官方0.14.3 x86。保留1.5.5造词切分态隐藏简拼/顽不残留yy，1.5.4四码单字可见、Win7简体菜单、两版安装包禁带自造词。

## 1.5.5（2026-12-24）— 修复造词/切码中间态冒出三、四声母简拼；选中“顽”不再残留 yy
- **复现**：在组字输入中把光标移到编码中间（`wjy‸di` / `wjyy‸di`，右侧 di 尚待处理），Rime 只按光标左段出候选。1.5.0–1.5.4 的 `zrm_no_initials` 遇到 `mid` 就原样透传：`wjy` 左段冒出“万金油、我建议、我就要”等三声母简拼词；`wjyy` 左段冒出“武警医院、外接音源、外教英语、外界原因、文静优雅…”等四声母简拼词。造词/切码时这些缩写会误当单字选择。
- **修复**：`lua/zrm_no_initials.lua` 只在**尚未选字的纯光标切分态**（`caret_pos>=3`、光标在中间、无 kSelected/kConfirmed）启用新规则：凡多字候选且完整编码＝各字读音首码（`zrm_abbrev.is_initial_code`），无论权重全部隐藏；真实全双拼词、正常整码单字保留。实测先读候选：`wjydi` 光标在 wjy|di → 只剩 弯、腕、顽、脘、脕、魭（full 另保留真实全拼词“尾迹云”）；`wjyydi` 光标在 wjyy|di → 只剩 万应、顽、魭（full 另有“万英”）；已无任何三/四声母简拼。已有缓冲字的正常造词仍走原逻辑，原有崔→淑→其、胎架、补形码等回归全通过。
- **“顽”选中后残留 yy 修复**：切分态 `wjyy|di` 中 Rime 把完整码 `wjyy` 的“顽/魭”只作为首音节 span2、quality 0 的临时候选返回，选中只吃 `wj`，留下 `yy`，造成“顽yy‸di”。现在若 `zrm_hint[单字]` 的完整码以当前光标左段开头（顽/魭都是 wjyy），重建为覆盖 `0..caret_pos` 的候选并同步 preedit；不匹配的临时单字丢弃。实测 `wjyydi{Left}{Left}2` 或 `wjydi{Left}{Left}3` 后：选中“顽”只余下原本的 `di`（`顽di`，不再有 yy），继续按1或空格即上屏“顽的”；普通不回退光标的 `wjyy4` 仍直接上屏“顽”。
- 因版本号变更，`WeaselServer.exe` x64 重编为 ZRM_VERSION 1.5.5（1,395,200 B，SHA-256 `42645afcac5c7954c74e531bd81c3b46c26b3bdc428d55af8da6e89f612a1ba8`）；Win7 仍用已简体化的官方 0.14.3 x86 + 新 Lua。1.5.3/1.5.4 的简拼限额、单引号辅助码续句、四码单字可见、Win7 菜单清理和禁带自造词闸门全部保留。

## 1.5.4（2026-12-24）— Win7四码单字可见；Win7方案选单只留目标方案并简体中文化；安装包禁带自造词
- **修复 Win7 四码第一页没有单字候选**：1.5.2 恢复纯频度后，xdyy 的整码单字“翔/详/鱶”落到第11/13/14位，Win7 每屏5项时第一页只有相应、响应、现代远程教育、想赢、相映。1.5.4 在 `lua/zrm_single_priority.lua` 对四码改为有界补位：自造/置顶/高频记忆词最多3个仍最前；与它们合计占前3个优先位的是 Rime 原始序前若干普通候选；若其中整码单字不足2个，再把原始单字顺序最前的补到第4/5席；其余候选仍严格按原始频度。Win7/Win10、lite/full 实测一致：`xdyy` → 相应、响应、现代远程教育、**翔、详**、想赢、相映…；`yijy` → 已经、一经、远程教育、**镱、铱**、意境、一惊…；`jmbj` → 减半、界面布局、兼办、兼、贱…（原本已有单字在前，不动）；`jixx` → 机械、急、技协、鸡血…（不动）；`de` → 的、地、得、第二（两码原序不变）。不再把全部生僻单字提到高频词之前。
- **Win7 只保留目标输入方案**：参考主包对 Weasel 0.18 的清理，Win7 `setup.ps1` 在官方 0.14.3 安装完成后把安装目录 `data` 里的注音、仓颉、地球拼音、明月/朙月等官方方案与缓存移入 `data\_disabled`，并清理 `%APPDATA%\Rime` 中旧版残留的官方方案文件；只保留「自然码2000（Win7）」。包内共享 `data/default.yaml` 的 `schema_list` 也只列 `zrm2000_win7`，标题改为简体“〔方案选单〕”。实验证 MIRA `zrm2000_win7` 全套通过。
- **Win7 界面强制简体中文**：官方 Weasel 0.14.3 的 `WeaselDeployer.exe` / `WeaselServer.exe` 内嵌字串实际全是繁体。两文件用同长度简体替换并校验资源/PE完整（不改引擎、协议、版本号、Win7兼容性），安装时覆盖到 Weasel 目录并核对 SHA-256；其它界面字串含“方案选单设定”“请勾选所需的输入方案”“获取更多输入方案”“用户词典管理”“设定字体”“输入法设定/用户词典管理/用户资料同步/检查新版本/重新部署”等及提示消息均已简体化。主包 WeaselServer x64 同时重编为 ZRM_VERSION 1.5.4（1,395,200 B，SHA-256 `241aefec359e7635191f51a70720a330d7ed0d1817720e71f69b208917afb9a2`）。
- **两个安装包永久禁带自造词/用户数据**：新增打包前闸门 `work/_sanitize_payload.py`，`_mkfinal.cmd` 与 `_mkwin7.cmd` 每次先运行，清理并校验 stage2/stage7/stage 中的 `custom_phrase.txt`（人工自造/置顶词表）、`zrm_sanzi_initials.txt`（三字自造词记录）、`zrm_blacklist.txt`（删词记录）、`user.yaml`/`installation.yaml`/`user_dict.yaml`、`*.userdb*`/`*.ldb`/`*.snapshot`/日志及旧备份；NSIS 的 `File /r` 再加 `/x` 排除关键文件作双保险。setup 不再复制或覆盖 `custom_phrase.txt`，干净安装不带任何自造词；用户已有的个人词库/自造词留在本机不被删除。主包与Win7包均适用。

## 1.5.3（2026-12-24）— 低频简拼每屏最多2个；单引号改为词语首末辅助码/继续输入下一词
- **低频纯简拼候选限额**：`bhvu` 这类四码除“帮助、帮主、绑住”等正常候选外，码表还会带出“不坏之身、变化之术、百合装饰、百豪之术、背后主使、背后指使…”等低权重纯声母别名，列表过长。新增 `lua/zrm_abbrev.lua` 识别低价值简拼（权重≤2000、读音首码构成完整编码），每屏最多保留原始频度最高的2个；真实全双拼词、普通单字、高频成语/缩写、置顶/自造/自动记忆词不受影响。实测 lite `bhvu`：帮助、帮主、绑住、不坏之身、变化之术（5项）；full 另保留真实全双拼低频词“蚌珠”（6项）。2/3码也做同样限额。
- **取消单引号第三候选快选**：`zrm_quick_hint` 只给第2候选标 `;`；两套 schema 去掉 `apostrophe -> 3`。分号第二候选快选和1码固定简码不变。
- **单引号 `'` 改为词语首末辅助码标识符**（`lua/zrm_word_shape.lua` + `zrm_word_shape_processor.lua` + `zrm_word_shape_state.lua`）：词码后打 `'`，注释显示该词首字/末字主形码的首字母，如 `bhvu'` → 帮助[jl]、帮主[jd]、绑住[sr]。只输第1位按首字辅助码筛选：`bhvu'j` → 帮助(还缺l)、帮主(还缺d)；输第2位按首末精确匹配：`bhvu'jl` → 帮助，`bhvu'jd` → 帮主，`bhvu'sr` → 绑住；空格/数字正常上屏。Backspace 逐位删除辅助码，Esc 取消，无效组合不硬凑候选。
- **超过两位继续输入下一词**：辅助码满2位后再输小写字母，处理器自动提交当前已筛选出的首词，并把这一字母交回 speller 作为新词首码。实测 `bhvu'jlde`：提交“帮助”，余下 `de` 正常出 的、地、得、第二…；再空格得“帮助的”，按2得“帮助地”。`bhvu'srde `→“绑住的”。首词上屏后不残留辅助码或引号，可继续组句；单个 `'` 状态只存在内存，不写用户词库。
- **辅助码与自动记忆解耦**：辅助码字母由位于 speller 之前的 Lua processor 截获，不进入 Rime 原生编码，因此用户一旦学过某词，不会遮住同码其它词。回归验证：先提交 `bhvu;` 训练“帮主”后，`bhvu'jl` 仍正确返回并提交“帮助”；`bhvu'j` 仍同时列出帮助/帮主并分别提示剩余末字码。`speller.alphabet` 加入 `'`，`rime.lua` 注册新 processor，主包和 Win7 活动方案同步接入；版本号 1.5.3。
- `WeaselServer.exe` 随版本号重编：ZRM_VERSION 1.5.3，1,395,200 B，SHA-256 `a09946a76ef0890d5212d6e9946929466601e4dbc6d23d9a5ea4609bbed24bb1`；x64 TSF 仍为已修 Firefox 候选条的空/裁剪矩形版本；Win7 专用包仍为 0.14.3 x86，不替换其核心二进制。

## 1.5.2（2026-12-23，2026-12-24 修订）— 高频词按 Rime 频度居首；显式词/高频记忆词保底前置；TSF 候选条修复
- **Firefox/贴吧回帖时候选条消失（TSF 修复）**：Firefox 在较长/可滚动的 `contenteditable` 回帖框中编辑、删除或换行时，会对当前组字的 `GetTextExt` 返回 `S_OK`、零矩形且 `fClipped=TRUE`；旧 TSF 把刷新押在得到有效光标矩形后，导致已显示的候选窗停在旧内容，或者上屏后下一段输入完全不显示候选条（Rime 仍在吃掉按键组字，退格/滚回可见区又恢复）。现保留“同一输入上下文”的最后一次有效锚点：空/裁剪 extent 不再丢弃待发布 UI，候选条照常刷新/重新出现；焦点或文档切换时清掉缓存，拿到新 extent 后立即回到新光标位置。修复 `WeaselTSF/Composition.cpp`、`EditSession.cpp`、`ThreadMgrEventSink.cpp`、`WeaselTSF.cpp/.h`（`weasel` 仓库 commit `863ecbf`），重编 x64/x86 TSF 并随主包与 zip 更新。

- **Win7 活动方案同步修复（双拼打不出简拼词）**：Win7 默认使用的是独立 `zrm2000_win7.schema.yaml`（不是 `zrm2000_lite.schema.yaml`），之前它没同步新版过滤器顺序，仍挂着旧 `append_single`：四码 `keyi` 只显示“可、课、克…”等追加单字，真正的词“可以”被挤后面。现已把 `work/sfx/stage7/zrm2000_win7.schema.yaml` 同步到新版：移除 `append_single`，过滤链改为 pin/blacklist/no_initials → single_priority → quick_hint（保留 Win7 专属删除词处理器和 userdb）。Mira 实测 Win7 方案：`keyi` → 可以、刻意、可疑、科一、可伊；`ky` → 可以、会、快…。
- **Win7 输入条黑底修复**：Win7 专用包内置 Weasel 0.14.3，它不认新版 `color_format: argb`，`0xFFxxxxxx` 超过 int 范围导致颜色读取失败回退为 0（黑底）。`work/sfx/stage7/weasel.custom.yaml` 改为旧版支持的 24 位 COLORREF（`0x00BBGGRR`）：「自然码·清」浅绿底 `0xE4F1EA`、深色候选文字、深绿高亮恢复。主安装包（Weasel 0.18.0）仍用 ARGB 主题不受影响。
- **2~4码自动记忆词按词频降级**：Rime 自动记忆词（`user_table`）的 `commit_count`（词频/提交次数）不大于 5 时，不再占自造词/置顶词/记忆词的前置位置，按普通词语的原始频度顺序处理；大于 5 的仍作为记忆词参与前置（最多3个）。显式自造三字词、置顶词不受影响。过滤链同步调整：仅 `user_table` 自动记忆词读取其 `Phrase.entry.commit_count`，`☯` 句子候选不再被误当记忆词前置。
- **2/4码恢复 Rime 原始频度排序（2026-12-24 修订，解决贴吧反馈“低频字占首位”）**：此前按“单字优先”二次分组，把 Rime 已经算好的词频信号盖掉了。实测四码 `yijy`：Rime 原始首位是“已经”（权重 502755），旧过滤却把权重仅 39 的“镱”等生僻整码单字全搬到前面，导致“已经”排到第 11；`jmbj`：原始首位“减半”（47630），旧过滤后变成“兼、贱、賎、减半”。现在 2/4 码普通候选不再按字数分组，保留 Rime 原始频度顺序：新包 `yijy` 首位“已经”，`jmbj` 首位“减半”，`de` 第 4 位恢复“第二”，`xdyy` 首位“相应”，`jixx` 首位“机械”、第 2 位“急”。词条权重、分词、整句和 user_dict 学习效果都由 Rime 同一把尺子处理，不再靠手工训练才能让常见词排前。
- **保底前置仍保留**：2~4 码的显式自造词（`user_phrase` / sanzi）、置顶词（`pinned` / 📌）、高频自动记忆词（`user_table` 且 commit_count>5）最多提升 3 个到最前；低记忆词 count<=5 不强制前置，按 Rime 学到的频度自然参与。调频优先、>4码、1码固定简码不变。
- **三码**：本次只调整 2/4 码，3 码仍保留既有的“先自造词/置顶词/高频记忆词（最多3）→至少 5 个单字→其余按 Rime 原始频度顺序”规则，不动原来的三字词候选体验。
- **四码**：仍只认完整整码单字（`append_single` 保持移除，不追加只吃前两码/后两码的假单字）；只是整码单字和词语按 Rime 真实频度混排，不再让生僻字一律排在常见词前。新增独立纯 Lua 回归覆盖反馈词例与阈值边界，Mira full、lite 全套回归及纯 Lua 规则测试全过。
- `WeaselServer.exe` 重编：1,395,200 B，ZRM_VERSION 1.5.2，sha256 `1b414ff4a696de717e1fb7d8aef553ba3c3279f219d8f4b77576eca137a61993`；主包/Win7包/zip 均更新到 1.5.2。


## 1.5.1（2026-12-23）— 安装器修复 / 版本说明清理

- **修复安装/升级 IPC exception（1.5.1 重打）**：已有 `weasel-0.18.0` 时跳过官方安装器，停旧服务后原地替换组件并部署，不再在重启前启动新服务；`WeaselServer.exe` 仍为 ZRM_VERSION 1.5.1。旧 0.17.4 需官方安装器时先检查旧 `weasel*.dll` 是否被程序占用，若占用则提示先重启、不要弹 boost IPC 异常；无占用才运行官方安装器。
- `WeaselServer.exe` 重编：1,395,200 B，ZRM_VERSION 1.5.1，sha256 `1d07450de6922126687b1f023d3f0ffa5dbb88ca377a829003f5d934b0a5e65b`；主包/Win7 包/源码 zip 均更新到 1.5.1。
- 版本说明、更新日志等删除测试用姓名，改用“示例词”等泛称。
- **使用说明同步更新**：清理重复的旧章节，恢复「八、一级简码」；`使用说明.md`、`使用说明.html`、`zrm2000-help.html`（含程序目录/用户目录帮助）同步，补充删词全码删全、造词/全双拼与 1.5.1 安装后必须重启的说明，末尾新增「十、1.5.x 近期变更」。「五、相关链接」保留百度贴吧·自然码吧、永硕空间地址并全部改为可点击链接（6 个 `<a>`）。

## 1.5.0 重打包（2026-12-23）— 修 Shift+Delete 删词模式 + 全码删全

- 现象：`vhwulq` 出 `1 示例词` 后按 Shift+Delete，出现“删词”提示但候选从 `示例词` 变成 `张 长 涨…`；回车只写 `vhwulq<TAB>张`，删不掉；再输入出现 `vhwulqvhwulq`。
- 根因：进入删词模式后，Shift/Delete 的**抬起**事件漏进 `rime_api->process_key`；本机 librime 的 `ascii_composer` 自定义了“Shift 释放单独切模式”逻辑（Shift 按下已登记，中间 Delete 被 WeaselServer 拦截），误判 Shift 单击，切了模式/重算候选。另外黑名单写入后当前菜单缓存不会自动重跑 filter。
- 修（`RimeWithWeasel/RimeWithWeasel.cpp`，commit `7d84d9f`）：① 删词模式内所有 RELEASE_MASK 事件用 `_Respond` 吃掉后 `return TRUE`（不再漏给 ascii_composer）；② `_ZrmDeleteCandidate` 写黑名单后 toggle 会话选项 `_zrm_blacklist_refresh`，触发 `Engine::OnOptionUpdate → RefreshNonConfirmedComposition`，立即重跑 `zrm_blacklist.lua`。
- **补（23:xx，commit `aaf7257`）：删词要全码删全**。原来只写 `当前码<TAB>词`，删了 `vhwulq→示例词` 后三声母 `vwl`（sanzi）还出示例词。`_ZrmDeleteCandidate` 现在多写一行 `*<TAB>词`（全码屏蔽）；`lua/zrm_blacklist.lua` 的 filter 同时检查精确行和 `*` 行（`cache.set["*\t" . text]`），同一文本不论从双拼全码、三声母 sanzi、pin 或同词其它码出来都屏蔽。旧有精确行语义不变。
- 重建 `WeaselServer.exe`（含以上两修）：**1,395,200 B**，FileVersion 0.18.0.0，ZRM_VERSION 1.5.0，sha256 `630f1a875e81ab1f36e79da33a32786c7d9471079b65e0fc90c1b87c42cdfb0d`（dist `tsf/WeaselServer.exe`、stage2 已同步；随 1.5.0 重打包发布）。`zrm_blacklist.lua` sha256 `2d8dcb0df912e346…`（dist/lua、AppData/lua、stage2/stage7 已同步）。
- 全码删除实机验证：先恢复示例词可见（从用户黑名单暂删 `vhwulq`/`vwl` 两条 示例词 行）→ `vhwulq` 出 `1示例词` → Shift+Delete→Enter → trace `PICK,-2,0 / DEL,示例词,ok=1`，黑名单变为 `vhwulq<TAB>示例词` + `*<TAB>示例词`（当前实际 27 行，含这两行）；**紧接着打 `vwl` 的候选已是 `1 掌握了 2 只为了`，示例词不见**（`work\ui20261223_006_03_vwl_after_delete.png`），重打 `vhwulq` 也只剩 张/长/涨…（`..._04_vhwulq_retype.png`）。当前服务 PID 16140（00:36:41 起），exe hash 630f1a87…。
- 实机验证：`vhwulq` → Shift+Delete 仍显示 `1 示例词`+提示；回车后 zrm_keys `PICK,-2,0 / DEL,示例词,ok=1`，黑名单追加 `vhwulq<TAB>示例词`，界面立即只剩 `1张 2长…`；Esc/重输入已无示例词。`cuq` 按 2 删第 2 候选：`PICK,1,1 / DEL,示例词,ok=1`，变 `1 猝`。Esc 取消不写黑名单。测试辅助的 `cuq→示例词` 黑名单行已删除还原；`vhwulq→示例词` 保留（用户要删的词）。

## 1.5.0（2026-12-22）— 适配小狼毫 Weasel 0.18.0 / 造词形码残留修复 / 安装器清 0.17.4

- 上游：`rime/weasel` 0.18.0（tag `4a21139`，之后 master 至 `e019e31`）。`zrm2000` 定制分支 6 个提交 rebase 到新基线，`git range-diff` 全部 `=`，无冲突。
- 重编 `weaselx64.dll` / `weasel.dll` / `WeaselServer.exe`：FileVersion 0.18.0.0；1,127,424 / 980,992 / 1,394,688 B，sha256 `5324dc02…` / `d2754f5a…` / `b1920788…`（WeaselServer 重编后 ZRM_VERSION 1.5.0）。
- **修造词补完整形码后残留编码（示例词 cvuuqi）**：复现 `cvuuqi` → `2`（崔，光标自动到 uu 后）→ 打完 `du`（uudu）→ 选 淑。旧版 `zrm_no_initials` 在造词态把 `span==2` 的单字候选一律提到最前；而 `uudu` 的候选表里既有 `span=4` 的 淑(uudu)，也有只挂 `uu` 的 `span=2` 淑。旧逻辑把 span2 的 淑提到最前，选中它只吃掉 `uu`，剩下的 `du` 留在 `qi` 前 → 上行「示例词_」、下行 `du‸qi│1 都 2 读 …`，造词卡住。
  修：提前条件由 `span==2` 改为「完整覆盖当前活动段已敲编码」（活动段长度 alen：`uu`→2、`uud`→3、`uudu`→4）。修后 `cvuuqi2d` → 1 熟 2 淑；`cvuuqi2du` → preedit `崔uudu qi`、1 熟 2 淑；选 2(淑) 后剩下 `qi`；再 `d` → `示例qid` 1 奇 → 上屏「示例词」。
  新增回归（lite+full）：`cvuuqi2du2d1`、`cvuuqi2d2d1` → commit「示例词」；mira **154 PASS / 0 FAIL**。
- 安装器 `setup.ps1`（stage/stage2）：升级前检查原小狼毫 0.17.4（注册表卸载项/`WeaselRoot`/`Rime` 安装根下的 `weasel-0.17.*` 目录），官方 0.18.0 静默升级并确认新目录后，清除残留的 `C:\Program Files\Rime\weasel-0.17.4`（含 data）。
- stage/stage2 删除早已弃用且未在 rime.lua 注册的 `lua/zrm_bufmove.lua`（AppData 里遗留的同名文件也随 lua 目录重建清掉）。stage7 同步 `zrm_no_initials.lua`。
- `WeaselDeployer.exe` 换成 0.18.0 官方 x64 并重新打 4 处「中→确定」资源补丁（1,200,128 B，sha256 `a9dc2ca4…`）。
- 安装包 payload：官方安装器换为 `weasel-0.18.0.0-installer.exe`（sha256 `f2eebdc0…`）；`setup.ps1` 默认目录、NSIS 开机替换任务路径改 `C:\Program Files\Rime\weasel-0.18.0`；精简方案列表补 `detenele.schema.yaml`、`terra_pinyin_12345.schema.yaml`、`luna_quanpin.schema.yaml`。
- `version.json` → `weasel_tsf: 0.18.0.0`；`tsf/src` 快照与补丁重新按 `e019e31` 生成（21 文件，含 `WeaselServer.rc`）。
- 回归：mira（librime 1.13.1 + Lua 5.4）146 PASS / 0 FAIL。

## 1.4.0（2026-12-21）— 双层提示行 / 单字逐编码形码 / 纯双拼与纯简拼 / 造词修复

> 本版汇总 2026-12-18~21 的全部未发布改动（以下各小节保留当时记录）。

### 未发布（2026-12-21 22:40）：修 造词中 n==6 时形码 span 被误改成2码（胎架→多出“太”）

- 复现：tljw,,o→选胎 → jw + m→架 → 空格 → 剩 “m” → 出 太/台/泰。
- 根因：选胎后 ctx.input 仍为 tlojw，+m 后 n==6 → no_initials 的 n==6 单字 span≥3→2 重写把 架(span3 jwm) 改成 span2(jw)，选架后留下 m。
- 修：该重写条件加 `not has_sel0`（只在还没选过字的纯 6 码时生效）。修复后：tljw,,o1m + 空格 → commit 胎架。
- 新增回归测试（lite+full）；mira 通过。

### 未发布（2026-12-21 20:00）：无候选时不再显示（无候选）——上行留空、下行留编码，回车原样上屏

- WeaselUI.cpp ApplyZrmBufferDisplay: candies 为空时在客户端 UI 副本塞一个空占位候选（candies/comments/labels 各 push 空 Text），使 labels[0] 的 `code│` 仍能画出来；preview 不再加「（无候选）」→ 上行只有 `_`。
- 回车原样上屏：express_editor 的 XK_Return → CommitRawInput（已验证 hello/xyz/vvvv/zzzzzzzz 回车 commit 原文）。
- 重编 TSF → weasel-aed9654966.dll，HKCU InprocServer32 指向它。

### 未发布（2026-12-21 14:25）：纠正 4 码过滤——允许纯简拼，只去“混合”

- 上一版误把纯简拼（中华武术/市场经济/警察学校/具创新性）也删了。
- n==4：保留 (nchar==2 && span==4 双拼双字词)、(nchar==1 && span 2 或 4 单字)、或 is_initial_code(text,code) 的纯简拼（全声母/前三末一）；三者都不是的混合候选（同时双拼+简拼）才 drop；pinned/user_phrase 放行。
- 恢复 uijj/jixx PgDn/vhwu 的旧断言；mira 144 PASS；deploy + server 重启。

### 未发布（2026-12-21 11:05）：4 码不再出「双拼+简拼混合」的多字词

- 用户截图 cink → 词内科 这类混合候选。
- no_initials: n==4 时只留 (nchar==2 && span==4 双拼双字词) 或 (nchar==1 && (span==2 || span==4 完整四码单字))；pinned/user_phrase 放行。多字混合简拼（词内科/警察学校/具创新性/中华武术/市场经济）drop。
- n>4 规则不变。pinned/自造词仍放行（zzzz→计算机 测试通过）。
- mira 144 PASS；deploy，server 重启。

### 未发布（2026-12-21 09:20）：删词不再调用 rime delete API（它会把 userdb 条目 commits 打成负数）

- 现象：造词示例词 → 删词 → 再造词；vwl 有 示例词，vhwulq 没有。
- 查：zrm_keys.log `DEL,示例词,ok=1` 正确；blacklist 已无 示例词 行（_ZrmBlacklistRestore 已删）。残留问题在 userdb：librime Memory::OnDeleteEntry 调 `user_dict_->UpdateEntry(entry, -1)` → v.commits<0（看到 c=-17）。再 commit 时 encoder 用 commits=0 更新 dee，不触发 revive（user_dictionary.cc:832-835 要 commits>0 才 `v.commits=-v.commits`）→ 该码下永远回不来。
- 改：_ZrmDeleteCandidate 不再调用 rime_api->delete_candidate_on_current_page，只 `zrm_blacklist.txt` 写一行（按 输入码+文字 屏蔽）。重新造词 commit 同文本 → _ZrmBlacklistRestore 删黑名单行 → 原 userdb 词条还在 → 回来。重编 WeaselServer 已重启 (PID 15680, 9:12:52)。
- 老数据：已存在负 commits 的示例词还需被 revive（+1 update）；本轮未自动清理。

### 未发布（2026-12-21 09:00）：修 vhwulq 编码多出 w（cand.preedit 只读，赋值无效）

- 根因：6码造词 n==6 重写时，璋 span 3→2 但 preedit 仍是 vhw（`cand.preedit = ...` 对该候选是只读、静默无效）→ Rime 拼 preedit = vhw + wulq = `vhw wulq`（多 w）。
- 修：若 cand.preedit ≠ 前2码，改用 `Candidate(cand.type, pstart, pstart+2, text, comment)` 新建 SimpleCandidate 并 `sc.preedit = newpre`（SimpleCandidate 的 set_preedit 有效）；否则只改 `_end`。
- 注：ShadowCandidate 第5参是 inherit_comment(bool) 不是 preedit，试过无效。
- 实拍 vhwulq：`vhwulq│1 璋 w 2 张 g`（不再有空格/多 w）；mira 全量 PASS；deploy，server PID 7584 8:58:33。

### 未发布（2026-12-21 08:48）：恢复上一轮误撤的 caret hook / mid / 形码放行（只去掉缓冲行移动）

- 上一轮回退过度：把 select_notifier caret 自动定位（选单字后 caret → 下一音节末，修“编码插字符/多 w”）、mid 时跳过长码过滤、has_sel0 时单字形码 span≥3 放行也撤了 → 已全部恢复。
- 仍保持：comma→Left, period→Right；bracketleft→Page_Up, bracketright→Page_Down；bufmove_processor 已从 schema/rime.lua 去掉（不再有缓冲行游走）。
- 造词单字候选前置、单字逐编码单码提示、无候选 fallback、>4码纯双拼过滤、preedit 修复等都在。
- mira 144 PASS；deploy，WeaselServer 8:47:06 重启 (PID 2412)。

### 未发布（2026-12-21 08:25）：回退造词游走键位，出「候选版」（,.=←→；[]=翻页）

- key_binder: comma→Left, period→Right（`when: composing`，替 ←→ 在编码间移光标）；bracketleft→Page_Up, bracketright→Page_Down（翻页）。
- 撤掉 `lua_processor@bufmove_processor`（schema processors 与 rime.lua 绑定都删），撤 `zrm_no_initials` 的 select_notifier caret hook / mid 跳过 / has_sel0 形码 span 允许。
- 保留『造词中’显示调整：有已选缓冲字时，下一字的纯双拼单字候选（span==2）仍提前显示；单字逐编码提示（单码）、造词单字也带形码提示、词语不挂形码、>4码纯双拼筛选、preedit 去多余u、删词记录 bug 修复、行高竖线/高亮背景等全保留。
- mira 全量 PASS。已 deploy，WeaselServer 8:22:30 重启 (PID 23416)。

### 未发布（2026-12-21 08:15）：[ 在无已选段时也能动候选高亮（循环上移）

- 根因：hrishh 这种还没选字的状态 segs=1 kGuess → bufmove 早退 → key_binder `send: Up` 并不改变候选高亮（此环境下没效果）。
- 改 zrm_bufmove：无 kSelected 段（found=false）时直接 `seg.selected_index = (cur-1) % cnt` 循环上移；cnt 用 get_candidate_at 枚举。已实拍验证 hris hh：1 缓冲行 → 4 輾 → 3 鬣。
- 去掉了 bufmove 里 #segs<2 的早退；有 kSelected 段时仍走 reopen+高亮原字逻辑。
- 实拍截图：work/ui20261221h_03_after_bracket.png

### 未发布（2026-12-20 23:42）：修复 [ 缓冲移动后高亮没动（candidate_count 不存在）

- 根因：zrm_bufmove 在 [ 之后用 `seg.menu:candidate_count()` 取候选数（pcall 失败被吞）→ 永不进入遍历 → `selected_index` 从来没设到 prevtext 的“崔”。[ 只是把 state 切到 cv uuqi、高亮仍在候选1财政。
- 修：改成 `for i=0,200 do seg:get_candidate_at(i) …` 逐个找 `text==prevtext` → 设 `seg.selected_index=i`（mira 日志确认 set idx 2=崔）。同时删了调试日志行。
- 已部署（AppData lua + deploy + server 重启）。mira 144 PASS。

### 未发布（2026-12-20 23:35）：单字形码提示补齐 + [ 回候选移动 + 间距收紧

- code_hint：n>=3 的单字候选一律 `comment = code:sub(3,3)`（不再要求 code 前2码==head/tail/active）→ whfgts 下 `4 抂 f 5 网 k 6 王 a 7 往 r…` 都显示了。
- key_binder：bracketleft `when: has_menu → send: Up`（候选中上移）；树 buffer 状态时仍由 zrm_bufmove processor 先拦截。bracketright 仍 Page_Down。
- weasel.custom `hilite_spacing: 6 → 3`（形码变单码后候选与注释的间隙收紧）。
- 仍未做：翻页后 [ 变向回翻/到头候选间移动。

### 未发布（2026-12-20 23:16）：造词单字形码提示（单码依次）+ 去掉 ,. 键位 + [ 改缓冲游走

- code_hint: 造词态（kSelected 段/#segs>1）也给单字加形码提示，用当前 active 段的码判断；所有形码提示只显示**下一个**单码（`书 a`、`数 w`、`淑 d` …），输入该码后再提示下一个。
- 去掉 comma/period 的候选导航绑定（用户说可以不用了）；zrm_bufmove 改受理 bracketleft（0x5b）：有缓冲段时 → reopen previous selection + caret=上一已选字 end。无缓冲时仍由 key_binder 送 Page_Up；bracketright 仍 Page_Down。
- 未做：翻页后 [ 变向回翻/到头变候选间移动（循环）；缓冲字之间完整循环游走。
- mira 144 PASS（删了 wode ,. 与旧 [ 相关测试）。

### 未发布（2026-12-20 22:40）：修删词记错词 + []翻页/, .缓冲字游走

- 修 WeaselServer `_ZrmDeleteCandidate`: 删前先取候选文字+输入 → 再删 → 写黑名单。原来删除后同 index 是下一个候选，黑名单记错词（把 崔/催熟 误删了）。重编 WeaselServer。清理 AppData 里 4 条误写黑名单（cvuuqi催熟/崔, ifyuvi示例词/衬）。
- 新 `zrm_bufmove.lua` (lua_processor@bufmove_processor, 在 key_binder 之前)：造词态按 , 或 . → `reopen_previous_selection` + caret=上一已选字 end → 回到该字码候补（如选崔后 , → preedit `cv uuqi`，候补含崔）并可追加形码。
- `[` → Page_Up, `]` → Page_Down（翻页选字）；bracketleft 不再 Backspace。
- mira 156 PASS（删了旧 [ 测试 6 条）。

### 未发布（2026-12-20 22:10）：造词光标自动到音节后 + 行高竖线

- `zrm_no_initials.lua` 加 `init` 的 `select_notifier`：选中单字后若还有剩余码且 caret 在末尾，自动把 `ctx.caret_pos` 设到下一音节末（选崔 → `uu‸qi`），随后打形码直接插在该音节后（`d` → `uud` → 淑；选淑后再 `d` → `qid` → 奇）。造词中（has_sel）允许单字形码 span≥3 的候选。
- `WeaselUI.cpp ApplyZrmBufferDisplay`：caret 在中间（有 U+2038）不再 early return；仍做上行预览，下行代码里插入 `‸` 光标 → `uu‸qi│1 淑…`。
- `WeaselPanel.cpp`：`│` 不再用字符画，改为 `FillRectangle` 行高竖线（zcode 去掉 │ 后量宽，线画在空隙），分隔明显。
- 重编 TSF → weasel-ad3981e1ba.dll（HKCU 指向）。已 deploy lua，server 18876 (22:06:27)。mira 162 PASS。

### 未发布（2026-12-20 21:35）：高亮背景不盖编码 + 造词时第二字单字前置

- `WeaselPanel.cpp::_DrawCandidates`：labels[0] 含 `编码│序号` 时，高亮背景左缩 `zrmCodeWidth(i)`（= code 宽度），只盖 `1 崔`；编码段用 `m_style.text_color` 单独画（无高亮背景）。重编 TSF → 新 DLL `weasel-2b0049e2dd.dll`（sha 2B0049E2…），HKCU InprocServer32 指向它。
- `zrm_no_initials.lua`：造词中（segments>1）且剩余>4码时，把 `nchar==1 且 span==2` 的单字候选提到候选最前——选崔后立刻是 书 数 树 输 属 熟 术 舒 鼠 叔 淑…；选够三字仍自动上屏并存三声母。
- 测试 162 PASS（lite 83 + full 79）。

### 未发布（2026-12-20 20:30）：编码色/多余u/[ 退回 三小修

- `weasel.custom.yaml` 预案 zrm2000 加 `hilited_label_color: 0xFFA8C8F0`（Weasel 真正读这个 key；`hilited_candidate_label_color` 它不认）。高亮时编码/序号浅蓝、候选字白，不再同色一片。
- `zrm_no_initials.lua` 6码单字重写 span 时同时 `cand.preedit = 前2码`：preedit 不再重复 u（cvuuqi → `cvuu qi`，点 . 高亮 崔 时也只显示 cv uuqi）。
- `key_binder` bracketleft 改发 BackSpace（原 Left）：选崔进缓冲后按 [ 退回上一步的候选（cvuuqi 列表 1催熟 2崔…），不再把光标移进编码把编码顶到缓冲行。lite/full 两份 schema 同步；`jixx[` 变 preedit `jix`。
- 测试 lite 83 + full 79 = **162 PASS / 0 FAIL**；AppData deploy + 重启 server PID 12652。截图 ui20261220e_*.png

### 未发布（2026-12-20 20:10）：>4 码一律纯双拼 + 无候选时按双拼切字

- `zrm_no_initials.lua`：n>4 纯字母输入时，只保留 `span == 2×字数`（全双拼）或 `字数≥4 且 span == 2×字数−1`（2n−1 双拼长码）的候选；单声母字/词、形码单字（3/4码）全被丢掉。特例：6码纯字母时单字候选的形码 span 原位改挂 2 码双拼（崔仍第 2）。
- `zrm_code_hint.lua`：n>4 不再给单字加形码提示（`申 aa` 之类消失，n≤4 不变）。
- 过滤后一个候选都不剩时（如删词后），不再显示「（无候选）」；fallback 用首音节双拼码从词典取单字候选（`zirjma` → 子 字 自 紫 仔 资 兹 姿 梓 …），这就是无词状态的双拼切字候选。
- 测试：旧断言按新行为更新（如 jixxmm 现在可切出 机械；tuuugrku→图书馆；lqfhdf→流放 等），新增 ufziliys / yubkuide 两条纯双拼断言。lite 81 + full 77 = **158 PASS / 0 FAIL**。

### 未发布（2026-12-20 19:45）：去三声母标注 + 无候选状态显示

- `zrm_sanzi.lua` 的 Candidate comment 从「三声母」改成空（只剩第2候选快选键 `;`，与其它候选一致）。
- WeaselUI.cpp `ApplyZrmBufferDisplay`：当 `ctx.cinfo.candies` 为空时上行显示 `字简 （无候选）_`（原来只有 `字简 _`）。修掉删词（屏蔽表把唯一候选滤掉）后候选窗空白无状态的问题。重编 TSF，HKCU 覆盖换新文件名 weasel-b8b91face3.dll（旧 weasel.dll 被进程占用），新进程加载新 DLL 实测。
- 实测截图：`work/ui20261220c_01_cuq.png`（示例词 ; 无三声母标注）、`ui20261220c_02_vklmjp_nocand.png`（字简 （无候选）_）。

### 未发布（2026-12-20 19:00）：6 码三字造词修 span + 三字自造词三声母简码

- **造词不再吃码**：`zrm_no_initials` 在 6 码纯字母输入时，把单字候选的 `双拼+形码` span（3/4码）改挂到 `双拼 2 码`（原位置，排名不变）。`cvuuqi` → 崔 #3；选崔后 preedit 是 `崔uuqi`（不再 `崔uqi` 吃掉第二个 u）。4 码输入不动。
- **三字自造词三声母简码**：新增 `lua/zrm_sanzi.lua`（`lua_translator@sanzi_translator`）。commit_notifier 记录任何 3 个汉字的 commit（如 6码选的 示例词 → cuq），存到 user_data_dir/`zrm_sanzi_initials.txt`；打 3 个字母（cuq）时 yield 候选，注释「三声母」。
- mira：lite 79 + full 77 = **156 PASS / 0 FAIL**。

### 未发布（2026-12-20 17:20）：按试用反馈——选候选直接上屏 + >4 码过滤单声母词语

- **直接上屏**：撤回 fluid_editor → `express_editor`。空格=第1候选直接上屏；数字 / `;` / `'` 选候选也直接上屏；`.` / `,` 仍切候选高亮，`[` 仍向左切码（双层提示行外观不变，上行只是当前候选预览，不再有已确认缓冲段）。
- **>4 码不出单声母词语**：新增 `lua/zrm_no_initials.lua`（`lua_filter@no_initials`）。输入长度>4 时隐藏每字一声母的词语：2字双声母、3字三声母、4字全声母、多字前三末一、以及由单声母单字拼出的整句。4码及以内照旧；双拼词、单字候选保留。`vhwulq` → 转化为/转换为/中华网/中华武术/之后 全部消失。
- mira：两方案各 76 case，共 152 PASS / 0 FAIL。

### 未发布（2026-12-20 凌晨）：原自然码式双层提示行 + 取消词语形码 + 新切码键位

- **双层提示行**：WeaselUI 改成原自然码式——上行缓冲/预览（已确认字+高亮候选+`_`，楷体加大），下行 `当前编码│1 候选 2 候选 …`；label_format 去掉编号点。
- **取消词语形码**：full 删 813,368 条（2字5码 189,726 / 2字6码 189,726 / 4字6码 433,916）；lite 删 438,870 条（2字5码 107,413 / 4字6码 331,457）。词语只认 2字4码双拼 / 3字3声母或6码全双拼 / 4字4声母、7码、8码全双拼 / 多字4码前三末一或全双拼；单字 1~4 码（含形码）不变。去掉 lua_filter@word_shape。
- **fluid_editor 缓冲**：空格把候选确认进缓冲（不立即上屏），继续打接上；回车/标点上屏，Esc 取消。
- **键位**：`[`=向左切码（Left）；`,`/`.`=上一/下一候选（原自然码 ←→）；`]`/`-`/`=` 翻页（PageUp/Down 也行）。
- mira：两方案各 74 case，共 148 PASS / 0 FAIL。
- 说明：`docs/原自然码式双层提示行与去词形码-2026-12-20.md`；词表脚本 `tools/build_no_word_shape_dict.py`。
- 未 bump、未重打包、未 commit/push。本机 AppData 已 deploy；TSF 通过 HKCU CLSID 覆盖指向 `%LOCALAPPDATA%\ZrmWeaselUI\weasel.dll`；管理员回写脚本 `work\build\apply-ui-20261220-admin.ps1`。

### 未发布（2026-12-18）：按码长分层 + 去掉二字三码

- **码长分层（词）**：1 单字；2 单字/双字；3 单字（双拼+1形）或三字（三声母）——**去掉全部二字三码（全量 185,612 条）**；
  4 单字/双字全双拼/四字全声母/多字前三末一；5 两字=双拼+首主形；6 两字=双拼+首末主形 / 三字全双拼 / 四字全声母+首末主形；
  7 码以上全双拼，奇数长末字声母（4字 7/8、5字 9/10……），不再出形码。
- 新生成 4字 6/7/8 码、5字以上 2n-1/2n 码、2字 5 码；撤销三字 8 码形码（三字只到 6 码全双拼）。字库 47.8→77.3 MB（lite 26.5→46.7 MB）；
  `max_code_length` 10→40，`max_phrase_length` 10→20。`zrm_word_shape.lua`：两字/四字共用 4 码码位叠首末主形，三字不再猜形码。
- Mira 回归：两方案各 62 case（124 条）全过；新增 4字 6/7/8、5字 9/10、lqf 不再出流放、jisrjiy→计算机业（旧 3字 7 码形码已改归四字）。
- 未 bump 版本、未重打安装包、未提交/推送；本轮只做码长分层，词库行业分组未动。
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
