## 1.5.14（2027-01-03）— 合并 Gitee PR #1：单字权重改用独立单字×读音统计（周志农）

- 合并周志农（zhou-zhinong）PR #1：旧字频把词组内字计入单字频度、多音字各读音共享全局字频；改为按输入法输入单位切词只计长度 1 的独立单字，多音字按 (字, 读音) 统计，未覆盖读音用词组 log 权重 1% 先验平滑，并叠加真实上屏校准；保留 26 个一级简码人工权重，多字词条目不动。原始数据与脚本在 `tools/single_freq/`（`official_weight_patch.tsv` 为作者原始补丁快照）。
- 词典整合：原始 `final_weight` 量级最大 6,350,891，明显高于多字词权重，直接采用会让单字压过词组并破坏整句组句/四码词优先。最终两本词典按**每个读音码内**保留原词典单字权重分布与位次，只按新独立频度重排该码下单字顺序（码内相对概率与词/句关系不变）；另人工修正 `du` 码保留“读”在“堵”前（`dudhqmxdmudewjvgbj` → 读当前项目的完整版）。最终应用表 `tools/single_freq/integrated_weight_patch.tsv`，应用脚本 `apply_integrated_weights.py`。
- 效果：`di`→第、低、达成…；`ji`→几、机、坚持、记、计…；`yt`→越、月、一天、约…（乐第 9）；`zg`→增、综、最高、赠…；`so`→所、索、所以…；`id`→窗、创、身份、程度…；`ni`→你、尼、年初、腻…；`xd` 详情单排序改为 翔、详（按新频率）；`du`→读、堵、但是…；`de` 的、得、第二…不变。
- 回归：固定 MIRA **516 PASS / 0 FAIL**（新增 full/lite `single_reading_weights` 各 4 条：di/ji/yt/du；同步 `xdyy/yijy/ni/ji/zg/zsdovu/jiy/so/id/cvuuqi` 等断言与选字命令）。
- 发布：1.5.14 正式版；版本号/安装包文件名/WeaselServer 内嵌 ZRM_VERSION 统一为 1.5.14，安装包/zip/Release 资产已重打，本版继续包含 1.5.13 全部功能。

## 1.5.13（2027-01-02）— 整句候选 1 / 直输形码 / 两码单字优先 / 错误简码清理 / 符号表回退

- 版本号升级：产品版本、安装包文件名（`zrm-rime-1.5.13-setup.exe` / `zrm-rime-1.5.13-win7-setup.exe`）、NSIS 显示名与内嵌 `ZRM_VERSION` 统一为 1.5.13；`WeaselServer.exe` 按 1.5.13 重编。
- 缓冲行与整句：解除 12 字限制，整句目标复制为候选 1；候选 1 长度>4 时显示前 2 字 + `..` + 后 2 字，底层提交/学习仍为完整整句；空格始终选首位候选上屏（行尾即完整整句），修改后任意位置回车提交完整整句；直输形码不进入真实编码/词库，形码与当前字词/下划线红色显示。
- 上行交互：缓冲行内光标默认行尾；`[` 从右向左按单/双字切分并循环、下划线标记不插空格；`]` 翻当前字词候选页；空格在词位填当前页首候选并右移；切词只保留完整双拼词；TAB 只进编码编辑态。
- 两码单字优先：输入恰为 2 码且候选 1 非单字、候选区存在汉字单字时，前 2 个汉字单字提到第 1、2 位，其余非单字顺延到第 3 位及之后（其余相对顺序不变；三/四码不变）。例：`ms`→没、吗、夫人…；`we`→我、为、我们…；`us`→是、说、美国…；`so`→所、锁、所以…；`yd`→一、有、一定…；`id`→创、窗、身份、程度…；`ok` 无汉字单字不变。
- 码表：清理 35 组原官方码表错误简码别名（完整 70 行 / 精简 56 行），`ia` 恢复 查/差/察…、`yd` 仍出“一定”，保留英文简码、多音字、拼音首字母等合法别名；符号表回退到原编码库（恢复旧符号编码、移除 `zrm_datetime.lua` 与动态日期翻译器，`dqrq/dqxq/dqsj` 恢复原词典词）。
- 其他：四码排序两态（词优先默认 / 字优先，单开关第 7 项）；五码等奇数长码黑名单截断修复；删词黑名单对后置合成候选生效；多音字 Tab 次读音码（`zrm_hint_alt.lua`）；造词整码学习与旧三字词回填。
- 回归：固定 MIRA **508 PASS / 0 FAIL**（full/lite/规则/黑名单套件）；安装包拆包校验版本 1.5.13、无用户数据、Lua/词典/文档与仓库一致。

## 1.5.12（2026-12-31）— PrintScreen 截屏保留输入条；长句全双拼组句 + 缓冲行点击修改

**同版本修订（2027-01-02 晚 3，仍为 1.5.12）— 两码单字优先（候选 1 非单字时前 2 单字提前）**

- 用户要求：输入恰为 2 码且第 1 位候选不是单字、候选区存在单字时，把前 2 个单字放第 1、2 位，所有非单字放第 3 位及之后。
- 改 `lua/zrm_single_priority.lua`：保留 2/3 码原有简拼词插入规则，并新增两码分支（仅 n==2）：若可见候选（含末尾追加的前两码单字）第 1 位不是单字，则按原顺序取前 2 个汉字单字稳定提到最前，其余候选（非单字及剩余单字）保持原相对顺序；只有 1 个或 0 个汉字单字时不强移（如 ok=确认、㏎ 不变）；三码、四码及其它码长规则不变。两码不再受两态开关影响。
- 效果：`ms`→没、吗、夫人、么…；`we`→我、为、我们、万…；`us`→是、说、美国、上…；`so`→所、锁、所以…；`km`→可、看、公里…；`id`→创、窗、身份、程度…；`yd`→一、有、一定…；`de` 仍为 的、得、第二…；`ky` 仍为 快、块、可以…。
- 回归：`zrm_single_priority_rules.test.yaml` 增 4 条纯规则（ms/yd/id/ok）；full/lite 各新增 `two_code_single_first` 组 9 条并更新 `ms` 旧断言（没/吗 提到夫人前）；固定 MIRA **508 PASS / 0 FAIL**。

**同版本修订（2027-01-02 晚 2，仍为 1.5.12）— 清理原官方码表错误简码别名（ia→一定 等）**

- 用户反馈 `ia` 首候选为“一定”。排查：原官方码表有错误条目 `一定 ia,`（自然码 2 字词简码规则应为字1码1+字2码1=yd，正确条目 `一定 yd,` 也存在），建库脚本把带逗号官方简码去逗号生成裸码别名 `一定 ia`（权重 501468，压过 查/差）。已删除 `一定 ia,` 与 `一定 ia`，`ia` 候选恢复为 查/差/察…，`yd` 仍出“一定”。
- 同类扫描并清理 35 组明显错误别名（完整 70 行、精简 56 行）：如 非洲 ao、电话 dk、查询 iy、哪儿 nf、湿度计 wdj、暂住证 vvv、机械化/机械手/机械油 jjh/jju/jjy、一会儿 yie、总认为 zew、硬盘机 ydj、输入 uu、离开 oq、菲律宾 plb、共青团 gyt 等；保留 yd 等正确简码及英文简码（id/km/ms/na/ok/on/os/sa/so/to/us/wa/we/lan/pub）、多音字/拼音首字母等有规则依据的别名。备份在 `work/backup/ia_alias_cleanup_20270102/`。
- 新增全量/精简 `dict_alias_cleanup` 各 10 条回归（ia→查且无一定、yd→一定、dk/ao/wdj/vvv/jjh/uu/jlp 等不再出错误词、ur 仍出输入）；固定 MIRA **490 PASS / 0 FAIL**。

**同版本修订（2027-01-02 晚，仍为 1.5.12）— 整句候选 1、空格首位上屏、回车提交、直输形码与变色**

- 解除“整句/记忆词最多 12 字”和“缓冲行不复制到候选首位”的限制：缓冲行整句直接复制为候选 1，空格始终选首位候选上屏（行尾即完整整句，保留 Rime 学习链）；句子有修改后任何位置按回车提交完整整句，不必空格走到行尾。
- 候选 1 显示截断：仅 TSF 显示副本在长度 >4 时显示为前 2 字 + `..` + 后 2 字（如“我原..做法”“我的..频度”“河北..公司”），服务器候选文本、提交与学习仍是完整整句。
- 直输形码：用 `[` 定位到上行字/词后，直接敲形码字母即可筛选（不必 Tab）；形码只存在 Lua 内存状态，不写入真实编码/词库；下行当前编码保持原色、插入形码显示红色（`\x08` 颜色分隔标记）。
- TSF：下划线当前字词文字与下划线改为红色 `RGB(212,56,44)`；标签量宽忽略 `\x08` 标记，候选 1 截断不影响布局。
- 回归：固定 MIRA **470 PASS / 0 FAIL**（full/lite 各新增 `buffer_sentence_shape` 组：整句候选 1、回车/空格提交、17/24 字长句、直输单/双字形码与 Backspace）。实机截图 `work/ui20270102_new_initial/zuofa/shape_r/shape_rd/long_initial/17_initial.png`（及 `_crop.png`）。重编 `weaselx64.dll` 1,084,928 B `36850aaf…`、`weasel.dll` 942,592 B `397770d6…`、`WeaselServer.exe` 1,328,640 B `ee090858…`。

**同版本修订（2027-01-02 下午，仍为 1.5.12）— 单/双字光标切分、下划线、`]` 词内翻页与符号表回退**

- 按原版自然码截图校正：`[` 从右向左按单字/双字切分移动（我/原来/的/做法 → 做法/的/原来/我），到左端循环回右侧；当前单字/双字用下划线标记，不在上行文字中插入空格/占位符；下方编码切到当前字/词编码。
- `]` 改为当前字/词候选翻页（`-` 上一页、`=` 同下页）；空格填入当前页首个候选并右移到下一字/词。切词只允许单字/双字，并且双字词必须是完整双拼码，过滤简拼/简码词。
- 词典符号表回退：撤销 2026-12-31 由 `13-hzfh.txt` 带来的静态符号新增与旧符号码删除，移除 `zrm_datetime.lua` 动态日期翻译器，保留后续一级简码/词频/重命名等修订；符号与 `dqrq/dqxq/dqsj` 恢复原编码库候选。
- 回归：MIRA full/lite `buffer_cursor` 覆盖 我原来的做法 单/双字下划线标记、左端循环、`]` 翻页后空格取当前页首候选；符号/日期断言改为原编码库结果。固定 MIRA **444 PASS / 0 FAIL**。实机截图 `work/ui20270102_underline_initial/zuofa/de/yuanlai/page0/page1/after_space.png`。

**同版本修订（2027-01-02，仍为 1.5.12）— 上行缓冲行内光标、`[`/`]`、两阶段空格、TAB 编码编辑态**

- 用户要求按原自然码交互重做提示行：上行是目标整句/缓冲行，光标默认在行尾，空格直接上屏；`[` 向左在字词间移动并切换下方词编码，`]` 循环切换当前字词候选；空格在光标未到行尾时把下行首候选填入上行对应词位并右移，光标到行尾后空格才整句上屏。
- `lua/zrm_buffer.lua` 新增 `cursor/tokens` 词级状态机：上行注释携带 `` 光标位置与 `` 当前词编码；`[`/`]` 在组句中由 Lua 接管（不再映射 Page_Up/Page_Down，也不再用 `]` 自动切码）；`]` 切换上行当前词候选项并同步候选首项；空格按光标位置执行“替换词位/整句上屏”。
- TAB 改为只进入编码编辑态：插入的字母全部作为形码 suffix，不再进入 `ctx.input`、不再被当作双拼码继续切词或自动提交；`,`/`.` 在编辑态内移动编码光标；造词中途选字保持编辑态（只清空当前 suffix），整词最终上屏/取消才退出；再按 Tab 不切换退出。
- 自动记忆/造词：普通学习词与 <=4 字造词保留在下行候选；匹配整串编码的自动记忆整句（>4 字、<=12 字）提升到上行目标、不占候选位；>12 字整句仍被屏蔽、不成词。目标整句提交通过隐藏的真实候选走 Rime 原生 `select`，保留 userdb 自动记忆/造词学习；`weaselx64.dll` / `weasel.dll` 上行显示光标位置与当前词编码并在 UI 隐藏内部学习候选。
- 回归：full/lite 各新增 `buffer_cursor` 组（`[` 两次定位、`]` 切换、空格两阶段、Tab `,,yy` 编码编辑、`bhvu{Tab}jlde` 不变双拼等），更新旧 Tab/翻页断言；固定 MIRA **438 PASS / 0 FAIL**（full 204 + lite 217 + rules 1 + blacklist 8 + blacklist_full 8）。

**同版本修订（2027-01-01 23:35，仍为 1.5.12）— 上行缓冲行=目标整句、下行=编码候选**

- 用户澄清：缓冲行（上行）是目标（要上屏的整句/词），下面才是候选；候选只与编码有关，目标整句不应作为候选 1 出现在候选行。
- 修 `lua/zrm_buffer.lua`：长句合成/整句目标不再作为 `sentence` 候选输出，而是挂到首个编码候选的 `\x01` 预览注释上（上行显示目标、候选行隐藏）；候选行从“我的 / 握的 / 握得…”等纯编码候选开始（按 full/lite 词典各自排序）。有目标时空格/回车由 Lua 提交“已选前缀 + 剩余目标”；数字/`;`/`'` 仍选下行候选；目标被删词黑名单屏蔽时不显示/不提交。
- 修 `tsf/src/files/WeaselUI/WeaselUI.cpp`：上行优先显示首个候选 `\x01` 注释里的固定目标（候选高亮/翻页不影响）；编辑候选页（多个候选都带 `\x01`）才随高亮显示替换预览；普通短码无目标注释时仍显示当前高亮候选。重编并部署 `weaselx64.dll` / `weasel.dll`（4 个安装目标哈希一致）。
- 回归：MIRA 新增用户截图示例 `wodevegebuuivfvgdepndu`→目标“我的这个不是真正的频度”、候选 1“我的”；`vegegsngbuvgih`→目标“这个功能不正常”、候选 1“这个功能”；空格提交目标。测试改为“目标在首候选注释、候选行不含目标”，按 full/lite 词典差异更新预期。固定 MIRA **436 PASS / 0 FAIL**。实机截图 `work/ui20270101_target_wode.png` / `ui20270101_target_vege.png`。

**同版本修订（2027-01-01 21:30，仍为 1.5.12）— P0 五码截断修复 + 四码排序三态改两态**

- P0：五码等奇数长码末码简码在用户删词黑名单下只取前 8 个尾字导致全部被屏蔽时截断成前缀词（`vshwm` 只剩“中华”）。修 `zrm_no_initials.synth_odd_tail` 收集该末字母全部单字尾并顺延，实测 `vshwm`→中华门、`hlmzy`（还没一被删）→还没有。新增 full/lite 黑名单回归各 2 条（黑名单 spec 各 8 条）。
- 排序：三态（字优先/词语优先/调频优先）改两态（**词优先默认 / 字优先**），仅 4 码生效、置顶词永远最前、其余按 Rime 调频原序。方案选单同步合并为**第 7 项一个两态开关**（`word_first` 单开关，显示“词优先 → 字优先”，不再有 7/8 两项；`default.custom.yaml` 加 `switcher/fold_options: false` 让开关逐项显示）。词优先：前 2 个双字词优先（有匹配时）；字优先：前 2 个全码匹配单字（`zrm_hint` 标准全码）优先。二/三码固定规则与 >4 码不变。改全量/精简/Win7 schema、`zrm_settings_def/processor/translator`、`zrm_single_priority.lua`。
- 回归：固定 MIRA full 196 + lite 215 + rules 1 + blacklist lite 8 + blacklist full 8 = **428 PASS / 0 FAIL**（`work/mira_twostate_all.log`）；实机截图 `work/ui20270101_p0_vshwm.png`、`work/ui20270101_twostate_jmbj.png`；已同步 dist/stage/stage2/stage7/AppData（Lua/schema），Deployer /deploy 退出 0，WeaselServer 重启 pid 23508。并重新打包供测试。详见 `docs/P0五码截断与两态排序-2027-01-01.md`。

**同版本修订（2027-01-01 19:35，仍为 1.5.12）— 候选快选 ; / ' 错位修复**

- 用户截图：`wouiyigebyi` 候选条第 2、第 3 候选的快选 `;` / `'` 整体向后错一位（显示在第 3、第 4 候选后）。根因：`quick_hint` 原本排在 `zrm_buffer` 之前；`zrm_buffer` 对 8 码以上输入会在第 1 位插入合成的整句候选并去重，原第 2、第 3 候选顺延成第 3、第 4，符号随之错位。
- 修：全量/精简/Win7 schema 的过滤器顺序改为 `manual_freq → zrm_buffer → quick_hint → simplifier → uniquifier`，让 quick_hint 按插入后的最终位置编号。试验放到 uniquifier 之后会改变重复候选去重占位与后续数字选词/学习（cvuuqi2{Tab}du 回归失败），故保留在 uniquifier 之前。
- 回归：full/lite 各加 1 条 `quick_hint_final_positions`（wouiyigebyi 第 2 候选 comment 末尾 `;`、第 3 候选末尾 `'`）；固定 MIRA full 191 + lite 211 + rules 1 + blacklist 6 = **409 PASS / 0 FAIL**（`work/mira_quickhint_final_all.log`）。实机截图 `work/ui20270101_quickhint_fix.png` / `_crop.png`（; 在第 2 候选、' 在第 3 候选）；Deployer 退出 0，WeaselServer 重启 pid 7804。文档/AGENTS/tests README/version.json 已记，详见 `docs/候选快选符号错位-2027-01-01.md`。**dist 仍为未提交工作树，未重新打包、未推远端。**

**同版本修订（2027-01-01 19:10，仍为 1.5.12）— 删词黑名单对后置合成候选生效（修复删不掉的词）**

- 用户反馈：`zirjma` 首候选“紫冉吗”、`cvuuqi` 的“崔孰奇”按 Shift+Delete 后仍反复出现（日志显示 `DEL,...,ok=1`、黑名单已写入）。根因：`lua_filter@blacklist` 之后的生成器绕过了黑名单——`zrm_single_priority.lua` 的 6 码三字词整码回填（从 `zrm_sanzi_initials.txt` 按读音反推置顶）、末尾追加前两码单字，以及 `zrm_buffer.lua` 的全双拼整句合成，都直接新建候选。
- 修：新增 `lua/zrm_blacklist_store.lua` 共享读取/判断（精确码行 + `*` 全码行，每次 filter 入口刷新缓存）；`zrm_blacklist.lua`、`zrm_single_priority.lua`（回填/追加单字/计数）、`zrm_buffer.lua`（最终输出闸门）、`zrm_no_initials.lua`（奇数末字补齐与 fallback 单字）统一走同一黑名单判断。
- 回归：新增 `tests/zrm_blacklist.test.yaml`（6 条断言，独立夹具 + `run-tests.sh` 仅对该 spec 注入 APPDATA/sanzi）；去掉屏蔽检查的负向对照 3 项 FAIL。固定 MIRA full 190 + lite 210 + rules 1 + blacklist 6 = **407 PASS / 0 FAIL**（`work/mira_del_fix_all.log`）；本机真实数据实机截图 `work/ui20270101_del_fix_*.png`。已同步 stage/stage2/stage7/AppData（5 个 lua），`WeaselDeployer /deploy` 退出 0，WeaselServer 重启 pid 18624。文档/AGENTS/tests README/version.json 已记，详见 `docs/删词黑名单对后置合成候选失效-2027-01-01.md`。**dist 仍为未提交工作树，未重新打包、未推远端。**

**同版本修订（2027-01-01 15:10，仍为 1.5.12）— 长预览恢复鼠标点选改字词**

- 用户反馈：超过 12 字的整段预览显示后，鼠标点缓冲行改字词没反应。根因：长预览现在挂在首个词候选的 `` 注释上，当前候选文本只是首个词；`zrm_buffer.enter_edit` 仍按“候选文本=整句”和旧的 state.tokens 进入编辑，长预览未建立整段 state 时直接失败。
- 修：`zrm_buffer.lua` 在长预览过滤时，用 Rime preedit 的已选前缀 + 剩余段预览重建整段 `state.text/state.tokens`；`enter_edit` 识别以 `` 开头的预览注释并使用整段状态，不再要求当前短候选等于整段文字；`choose_alt` 后保留 `state.edited` 编辑结果，空格/回车由 processor 直接提交整段编辑后文字（>12 字仍不进候选条/不成词）。
- 实测（MIRA 按真实鼠标协议）：长预览点选字词可列同码替换候选，连续替换后空格整段上屏。新增两套方案各 2 条回归。
- 另：长预览首候选带 `` 注释，TSF 会按“编辑候选”发 Ctrl+Alt+Y；非编辑态下 zrm_buffer 现按普通候选选中（`ctx:select`），避免鼠标点首候选被吞掉。固定 MIRA rules 1 + full 190 + lite 210 = **401 PASS / 0 FAIL**（`work/mira_longsentence_click_20270101.log`）；已同步 dist/stage/stage2/stage7/AppData 并重新部署（WeaselServer 重启）。

**同版本修订（2027-01-01 14:55，仍为 1.5.12）— 超长整句不进候选但缓冲行保留整段词预览**

- 用户反馈：17 字超长串超过 12 字后，不记忆成词语不应把缓冲行整段截断，应该仍能按字词分别上缓冲行。复现确认：`zrm_buffer.lua` 把 >12 字整句从候选删除后，候选只剩首个词，缓冲行/上行预览也只显示首词。
- 修：新增 `too_long_sentence` 判定；>12 字时不再合成/产出整句候选（候选条仍只有词/单字，整句不成词），但用 `build_tokens` 合成剩余段的逐词预览，挂到首个候选中作为 `ShadowCandidate` 的 `` 注释（复用 WeaselUI 的缓冲行预览机制，注释不在候选条显示）。前缀已选词由 Rime preedit 提供，所以选中每个词后缓冲行仍显示“已选前缀 + 剩余整段预览”；同时停止对 >12 字原输入剩余码再做整句候选（避免选词中机械拼出另一条长句）。
- 结果：17 字超长串输入后候选条无整句；缓冲行按现有词频/单字兜底显示整段预览，连续选词仍逐词累积到缓冲行并最终提交整串。9 字整句规则不受影响。
- 回归：固定 MIRA rules 1 + full 187 + lite 207 = **395 PASS / 0 FAIL**（`work/mira_longsentence_preview_20270101.log`）；新增 >12 字缓冲行预览与选词累积断言。已同步 dist/stage/stage2/stage7/AppData 并重新部署（WeaselServer 重启）。

**同版本修订（2027-01-01 14:15，仍为 1.5.12）— 长句候选上限定稿 12 字（修复正常长句输入被截成首词）**

- 现象（用户截图）：在字词频度查询台搜索框输入 `dudhqmxdmudewjvgbj`（读当前项目的完整版，9 字），只出首词“读档”，整句候选消失；排查确认不是 12:45 权重调整导致，而是 12:30 把 `MAX_SENTENCE_CHARS` 设为 4 过紧，把 9 字正常整句也截断。
- 修：上限定为 **12 个汉字**（用户定稿）：`zrm_buffer.lua MAX_SENTENCE_CHARS=12`；不超过 12 字的整句/自动记忆候选恢复（9 字 `hwyilqtilixtdeboui`→华裔流体力学的博士、`dudhqmxdmudewjvgbj`→都当前项目的完整版；7 字/5 字/3 字兜底照旧）；超过 12 字的超长串（48 码 24 字、65 码 32 字）仍不合成整句、`sentence/user_table` 超过 12 字不进候选、不成词；词典表词保留。
- 回归：固定 MIRA rules 1 + full 185 + lite 205 = **391 PASS / 0 FAIL**（`work/mira_longsentence_cap12_20270101.log`）；新增 18 码长输入整句断言，恢复 9 字整句/逐词兜底/`veyhyekeyib`/Tab 长码断言，保留 24/32 字超长隐藏断言。已同步 dist/stage/stage2/stage7/AppData 并重新部署，WeaselServer 重启。

**同版本修订（2027-01-01 12:45，仍为 1.5.12）— 码表异常高频词权重恢复正常**

- 完整码表按权重排序前 10 条为词典原有的异常高值（江泽民/江泽民同志 19260817、版权 13204281、三国群英传 12345678）。按词库同类词的正常权重下调：江泽民（3 个编码）→130060；江泽民同志（3 个编码）→51800；三国群英传（3 个编码）→39790；版权（`bjqr`）→500000。
- 全量/精简词典各只改这 10 行权重（无 BOM/换行/TAB 未变），并同步 dist、stage、stage2、stage7、AppData Rime；备份在 `work/backup/highfreq_weights_20270101/`。改后两本词典均无 >9,000,000 的普通词条，前 10 条为一级简码固定权重 9,000,000。
- 回归：固定 MIRA rules 1 + full 181 + lite 201 = **383 PASS / 0 FAIL**（`work/mira_weight_normalize_20270101.log`）；已重新部署并重启 WeaselServer。详见 `docs/高频权重恢复正常-2027-01-01.md`。

**同版本修订（2027-01-01 12:30，仍为 1.5.12）— 退格误按等号失效修复；长语句不成词（整句候选最多4字）**

- 退格问题：输入中按退格误按 `=`（Page_Down）之后 Backspace 失效、必须 Esc 重输。根因：`zrm_no_initials.lua` 的 update_notifier 只要高亮候选变化（含 `=` 映射的 Page_Down）且新候选是单字，就把 caret_pos 自动切到该字 span 末端（本意只给 `]` 翻到追加单字区用）；误按 `=` 后光标跑到编码中间，Backspace 删的是中间码，看起来“退格失效”。修：新增 `lua/zrm_key_tracker.lua` 在 key_binder 前记录原始键（忽略合成的 Next/Prior），只在原始键为 `bracketright ]` 时才允许自动切码；`=` 仍正常翻页、不改光标；三套 schema/rime.lua 已接入 processor。
- 长语句问题：加规则 `zrm_buffer.lua MAX_SENTENCE_CHARS=4`——整句(sentence)/自动记忆(user_table)候选超过 4 个汉字一律不进候选、不参与学习成词（词典表词保留）；同时不再为长码合成整句兜底候选。截图 65 码输入现在首候选“目前”，不再出现“目前着急解决的是…”长句。
- 回归：固定 MIRA rules 1 + full 181 + lite 201 = **383 PASS / 0 FAIL**（`work/mira_backspace_longsentence_20270101.log`）；新增 `= + BackSpace` 删末尾码、`]` 仍自动切码、长语句隐藏断言。
**同版本修订（2027-01-01 12:05，仍为 1.5.12）— 造词整码学习与旧三字词回填（简拼能出、双拼不出）**

- 现象：造了“崔淑奇”后 `cuq` 简拼能出，整串双拼 `cvuuqi` 不出（候选停在“催熟”）。
- 根因（切词/学习链）：`zrm_no_initials.lua`（6 码单字 span 改写）和 `zrm_word_shape.lua`（Tab 辅助码筛选）用 `Candidate()` 新建了 SimpleCandidate，丢掉 Rime 原始 Phrase；`Memory::ProcessSegmentOnCommit` 的 `Language::intelligible` 认不到词条，造词只剩单字条目/encoder 尾段，整词没进 userdb 的 `cvuuqi` 码；只有 `zrm_sanzi` 的 commit 钩子记了简拼 `cuq`。
- 修：两处改为就地修改 `cand:get_genuine()` 原始词条的 comment/preedit/span（产出原 Phrase），保留 Rime 学习链；MIRA 用户库实测写入 `enccvuuqi<TAB>崔淑奇<TAB>c=1 d=1 t=4`，重打 `cvuuqi` 第 1 候选即“崔淑奇”。`zrm_sanzi.lua` 另建完整双拼码索引（按每字 zrm_hint/zrm_hint_alt 读音组合）并导出 lookup_full，`zrm_single_priority.lua` 在 6 字母输入时把旧 sanzi 记录生成的整码候选置顶，自动回填旧数据（如已有 `cuq 崔淑奇` 立即能在 `cvuuqi` 出，无需重建 userdb）。
- 回归：固定 MIRA rules 1 + full 185 + lite 205 = **391 PASS / 0 FAIL**（`work/mira_fullcode_learn_fix_20270101.log`）；新增造词后 `cvuuqi`/`cuq` 均含整词断言。学习修好后先选过的词会按 Rime 词频升到前面（`bhvu{Tab}j2` 在上一行提交过“帮主”后改选到第 2 的“帮助”），回归断言已按新行为调整。

**同版本修订（2027-01-01 11:00，仍为 1.5.12）— 多音字按次读音补 Tab 辅助码（修复造词筛不出“奇”）**

- 现象：造词输入 `cvuuqi`，选“崔”“淑”后剩 `qi`，按 Tab 敲形码 `dk` 筛不出“奇”（只剩异体“竒”）；单字直接打 `qidk` 正常。
- 根因：`zrm_word_shape.lua` 的单字辅助码筛选只查 `zrm_hint`（每字一个主码）；“奇”主码 `jidk`（ji 读），词库另有 `qidk`（qi 读），剩余 `qi` 前缀匹配失败被整字过滤。
- 修：新增 `lua/zrm_hint_alt.lua`（`tools/gen_hint_alt.py` 从 full/lite 两本词典生成，3448 个多音字、5370 条次读音整码）；`zrm_word_shape.lua` 主码前缀不匹配时回退查次读音整码。单字 `qi{Tab}dk` 与造词剩 `qi` 的 `{Tab}dk` 都出“奇”（1 上屏）；同类“熟”（主码 `ubdu`、词库 `uudu`）恢复与“淑”同码列出，`cvuuqi2{Tab}du` 同时出熟/淑（顺序随词频/用户词库变化），选淑后 `{Tab}dk1` 上屏“崔淑奇”。
- 回归：固定 MIRA rules 1 + full 183 + lite 203 = **387 PASS / 0 FAIL**（新增 `aux_polyphone` 部署组各 6 条；`work/mira_polyphone_fix_20270101.log`）。文档：README、使用说明、帮助 HTML 同步。

**同版本修订（2027-01-01 上午，仍为 1.5.12）— 文件与代码标识统一为 zrm-rime；工作目录迁至 zrm-rime**

- 产品文件统一改名：`zrm-rime.schema.yaml`、`zrm-rime_lite.schema.yaml`、`zrm-rime_code.schema.yaml`、`zrm-rime_win7.schema.yaml`、`zrm-rime.dict.yaml`、`zrm-rime_lite.dict.yaml`、`zrm-rime-help.html`、`tests/zrm-rime.test.yaml`、`tests/zrm-rime_lite.test.yaml`、`tsf/src/zrm-rime-tsf.patch`；NSIS 脚本、staging、安装临时目录/日志名也同步改为 zrm-rime*。
- schema 标识改为 `zrm-rime` / `zrm-rime_lite` / `zrm-rime_code` / `zrm-rime_win7`，用户词库名为 `zrm-rime*.userdb`；默认方案、测试夹具、安装脚本、源码帮助文件名、WinHTTP UA 标识与源码注释同步更新。
- 工作目录迁至 `D:\workspace\zrm-rime`，发布仓目录为 `dist\zrm-rime`；构建/打包/校验脚本和文档路径同步更新。历史备份、旧发布包与外部上游仓库名 `vitszeng/rime-zrm2000` 保留原名。
- 重新编译：WeaselServer.exe 1,324,032 B `1abb0527…`；weaselx64.dll 1,080,832 B `7d1ec811…`；weasel.dll 935,936 B `257f6d3c…`。功能不改。
- 用户原有旧方案的用户词库文件不会被删除；新方案使用新的 `zrm-rime*.userdb`，历史调频不自动迁移。
- 回归：固定 MIRA 完整 178 项、精简 199 项、规则套件全部通过；主包/Win7 包重打并拆包核对版本 1.5.12、无用户数据、新文件名/ID 生效；两平台发布资产与 Pages 更新。

**同版本修订（2027-01-01 命名统一，仍为 1.5.12）— 自然码Rime版 / zrm-rime**

- 统一命名：产品名统一为“自然码Rime版”；项目/仓库名与链接统一为 `zrm-rime`（GitHub、Gitee、GitHub Pages、帮助页/README/使用说明/安装说明/联网说明、version.json、方案显示名、更新检查地址与程序窗口标题）。
- 仓库已改名：GitHub `bfmomo/zrm-rime`、Gitee `shenzewen-ts/zrm-rime`，GitHub Pages `https://bfmomo.github.io/zrm-rime/`；旧 GitHub 仓库链接 301 跳转新地址，Gitee 旧 API 仍可访问同一 release。
- 方案显示名改为“自然码Rime版（完整词典）/（精简词典）/·官方编码”；Win7 包为“自然码Rime版（Win7）”。schema 标识与文件名已在 2027-01-01 上午随文件和代码统一改名为 zrm-rime 系列（见下）。
- 同步更新安装脚本/更新源地址与 WeaselServer/TSF 内置窗口标题并重新编译（仅命名与地址变更，无功能改动）；当前发布不再提供旧名兼容别名安装包，新安装包文件名统一为 `zrm-rime-1.5.12-setup.exe`。

**同版本修订（2027-01-01 凌晨，仍为 1.5.12）— 取消万灵药加词；恢复 / 顿号；精简词典缺词长句兜底**

- **取消万灵药加词**：从完整/精简/Win7 schema 移除 `lua_translator@panacea_translator` 及 `zrm.pin.panacea` 配置，`rime.lua` 不再注册 panacea；置顶（Ctrl+T / Shift+点选）保留。`zzzz//jisrji` 不再加词/置顶。
- **恢复 `/` 的顿号**：speller `alphabet` 去掉 `/`（保留 `'`），`/` 重新交给 punctuator：`/`→“、”、`de/`→“的、”、`de,`→“的，”、`de.`→“的。”；输入中 ，。、 三个标点均可直接生效（Tab 下 , . 仍移动编码光标）。
- **精简词典缺词卡住修复**：`zrm_buffer.lua` 全双拼逐词+单字兜底扩展——≥8 码始终给出整句兜底优先候选（精简词典缺“万灵药/加词”时不再停在错误前缀）；5~7 码只在全部候选都是单字、没有任何多字词时才兜底（保持 cvuuqi 等造词/逐字选词不变）；已有选中前缀时用候选 span 取剩余码继续合成。例：精简词典 `quxcwjlyykjwci` 首候选“取小碗灵药架次”（可鼠标点改）；`wjlyyk` 首候选“玩灵药”（可点改“万”）；先选“取消”后剩余 `wjlyykjwci` 仍有整段候选“玩灵药架次”，不再卡在 wj 的单字。完整词典仍按“取消万灵药架次/万灵药”等原候选。
- 回归：完整 **178 项**、精简 **199 项**、规则套件全部通过（新增 `/`、`de/`、`de,`、`de.` 与精简缺词/选中前缀兜底断言；日志 `work/mira_pan_full.log`、`mira_pan_lite.log`、`mira_pan_rules.log`）；主包/Win7 包重打并拆包核对 1.5.12、新 Lua/schema、无用户数据。

**同版本修订（2026-12-31 晚，仍为 1.5.12）— 长句全双拼组句 + 缓冲行鼠标点击修改**

- 用户反馈 48 码全双拼长句卡在“我只是”/“可以实施”。根因：Rime 原始 `sentence` 混入单码简码被全双拼规则筛掉，而 `speller.max_code_length: 40` 会在超过 40 码时截断/自动上屏。修复：`max_code_length` 40→80；新增 `lua/zrm_buffer.lua`（`rime.lua` 注册 processor+filter，完整/精简/Win7 schema 接入）对 8 码以上纯字母输入，若过滤后没有覆盖整串的全双拼候选，则用词典按全双拼逐词组合（取权重和最大的分词），没有词的位置按 2 码（奇数长末码 1 码）匹配单字兜底。48 码 `woviuibuxigryigerfuabisidedvveubjihodmnkjdhwluru` → 首候选“我只是不习惯一个人傻逼似的对着手机和电脑讲话录入”；`hwyilqtilixtdeboui` → “华裔流体力学的博士”；`keyiuiuiuvujuurufa` → “可以事实水杉输入法”（均为全双拼 9 字，混入单字简码的 11 字整句仍不出现）。
- **缓冲行鼠标点击修改字词**：TSF 点上行缓冲/预览文字（`WeaselPanel` 动作码 6 → `Ctrl+Alt+Z` + 两位字符序号）进入该字/词修改候选；点候选或按数字/`;`/`'` 只更新缓冲句不上屏（鼠标点编辑候选动作码 7 → `Ctrl+Alt+Y` + 页内序号）；点词列同码整词 + 该字单音候选，点单字列同音字；`[`/`-`、`]`/`=` 翻页，Esc 取消本次修改，可继续点其它字词，空格/回车提交整句。例：点“和”按 2 改成“或”；点“似的”见 似的/死的/死得…。Win10/11 主包生效；Win7 官方 0.14.3 只更新 Lua/规则，不含缓冲行鼠标点击。
- 修正缓冲行编辑候选宽度：`\x01` 整句预览注释只用于上行缓冲行预览与鼠标点候选识别，不参与 `StandardLayout` / `HorizontalLayout` 候选宽度测量，下行候选按短替换词占位，不再被整句预览拉宽。
- 保留上一轮修订：一级简码 `e=而、q=去、s=四`、静态汉字符号与动态日期时间；**二级简码恢复原有范围**（改动前两本原词典为底，只重施一级简码权重与符号表变更；原两字词 2 码别名完整 641/629 组与原词典一致，原普通多字词全部保留）。5 码以上仍只保留整串全双拼候选（偶数长=2×字数；奇数长=2×字数−1，仅末码简码）；PrintScreen 截屏保留输入条修复保留。
- 回归：完整 **175 项**、精简 **196 项**、规则套件全部通过（MIRA 1.13.1/lua5.4 全新缓存，日志 `work/mira_bufrule_full3.log`、`work/mira_bufrule_lite3.log`、`work/mira_bufrule_rules3.log`）。主包/Win7 包重新打包，拆包核对新 Lua/TSF、版本 1.5.12、无用户数据。

- **PrintScreen 系统截屏不再清空候选条/缓冲**：Windows 11 按 PrintScreen 时系统启动 `ScreenClippingHost.exe` 截屏浮层并抢前台；旧 TSF 未消费按键仍无条件 `_UpdateComposition()`，读回空响应把候选窗缩成 61×48 空窗，同时失焦路径 `FocusOut + _AbortComposition()` 清掉组句。修复 `WeaselTSF/KeyEventSink.cpp`（仅 `*pfEaten` 为真时更新组合）、`WeaselTSF.cpp`/`ThreadMgrEventSink.cpp`（前台为 ScreenClippingHost/SnippingTool 或短暂无前台时保留组句与候选窗，不隐藏/不 Abort；正常切换窗口仍清屏）。实测真实 PrintScreen 框选截图包含“可以_”与完整候选条（`work/printscreen_fix_test_20261231.png`）。
- 初版回归（本次同版本修订前）：完整 171 项、精简 192 项、规则套件全部通过（日志 `work/mira_final_1512_full.log`、`mira_final_1512_lite.log`、`mira_final_1512_rules.log`）。TSF x64/x86 重编并通过临时 HKCU COM 覆盖在真实 Notepad 中用 PrintScreen 实际框选验证；主包/Win7 包重新打包。

## 1.5.11（2026-12-31）— 原自然码码表校正：一级/二级简码、汉字符号、动态日期时间

**2026-12-31 正式发布**

- 依据原自然码资料的三份文件（`10-1jm.txt`、`cycz06-3w.txt`、`13-hzfh.txt`，GB18030）：
  - 一级简码 26 字按 `10-1jm.txt` 校正：`e` 二→**而**、`q` 七→**去**、`s` 三→**四**；两本词典对应权重置顶，lua `zrm_one_code.lua` 同步，旧目标权重恢复原全码权重。
  - 二级简码：`cycz06-3w.txt` 去重 32,008 对、31,994 个字词、506 个代码（普通拼音首字母，zh/ch/sh 记作 z/c/s）；两本词典删除 159/157 条冲突旧 2 码别名，补入 31,551/31,555 组二级简码；精简词典额外补入 2,991 个原先缺失的低权重表内词。`zrm_abbrev.lua` 对 2 字词 + 2 码统一按二级简码处理。
  - 汉字符号：`13-hzfh.txt` 去重 2,922 对，其中 10 对为日期时间模板、2,912 对为静态符号；两本词典清理 1,803/1,786 条旧误码、补入 1,556/1,587 条静态符号；日期时间由新增 `lua/zrm_datetime.lua` 动态展开（`dqrq`/`dqxq`/`dqsj`），并在完整/精简/编码方案和 Win7 方案注册。`zrm_no_initials.lua` 放行非汉字/生肖/动态日期符号候选。
- 回归：完整 `tests/zrm-rime.test.yaml` 168 项、精简 `tests/zrm-rime_lite.test.yaml` 189 项、`tests/zrm_single_priority_rules.test.yaml` 全部通过（MIRA 1.13.1/lua5.4，全新缓存；日志 `work/mira_codetable_full6.log`、`work/mira_codetable_lite6.log`、`work/mira_codetable_rules5.log`）。
- 两码纯简拼仍保留频度前 4 个的既有候选限额（否则同码词过多会把“曾/增”等单字挤出候选条）；完整表内词均在两本词典中，常用前 4 个以二级简码直达；三码 3 个、四码 2 个限额不变。

## 1.5.10（2026-12-30）— 木纹纸提示行、新图标、鼠标造词/调频、Tab 形码、奇数末码简码
**安装器隐藏 PowerShell 控制台（2026-12-31 修订，仍为 1.5.10）**

- 用户反馈新 Win11 笔记本安装时误点 PowerShell 窗口后卡住、部署未完成、无法输入。根因是 Windows 控制台“快速编辑/选择”被鼠标点中后会暂停脚本执行；此前 NSIS 用 `ExecWait` 启动可见 PowerShell。
- `work/nsis/zrm-rime.nsi` 与 `zrm-rime-win7.nsi` 改用 `nsExec::ExecToLog` 隐藏执行 `setup.ps1` 并用 `Pop $0` 取退出码，输出进入安装器详情区；不再显示会被误点的 PowerShell 窗口。脚本 transcript 仍写入 `%TEMP%\zrm-rime-setup-*.log` / `zrm-rime-win7-setup-*.log`。两套 `.nsi` 保持 UTF-8 BOM，重新打主包与 Win7 包。

**Rime 时间戳修复（2026-12-31 凌晨修订，仍为 1.5.10）**

- 测试机日志确认安装流程本身成功（部署 exit=0、prism 已生成），但其系统日期/时间比实际慢约 21 小时。NSIS 默认 `SetDateSave on` 会保留包内文件时间，`Copy-Item` 也保留文件时间，导致安装到 `%APPDATA%\Rime` 的 `.yaml` 文件修改时间晚于本机当前时间；Rime 的 `DetectModifications` 持续判定工作区有改动，每次启动都进入维护（托盘“小狼毫维护中”、提示“部署完成”）并拒绝输入，重启也无效。
- 修 `stage2`/`stage`/`stage7` 的 `setup.ps1`：在所有配置复制完成、执行 `/deploy` 之前，把 `%APPDATA%\Rime` 与 `<小狼毫目录>\data` 顶层的 `*.yaml` 修改时间及目录修改时间统一改为本机当前时间，避免系统时钟偏慢造成“未来文件时间”；仍建议用户把系统日期时间校准。
- 当前系统日期不对时日志文件名会显示旧日期；判断是否为新安装应看日志内容与文件哈希，不要只看文件名日期。

**Win7 安装修复（2026-12-30 修订，仍为 1.5.10）**

- 修 Win7 安装时首次弹出「方案选单设定」并列出注音、仓颉、嘸蝦米等全部官方方案的问题：0.14.3 官方安装器会执行 `WeaselDeployer.exe /install`，首次运行缺少 `customization` 字段时会弹出方案选单并阻塞安装。现在官方安装器启动前先写入带 `customization` 的最小用户配置，跳过该弹窗；随后清理官方方案并只保留自然码 Win7 方案。
- 清理逻辑按 program data 中实际发现的官方方案名，一并把用户目录 `%APPDATA%\Rime` 里的官方残留移到 `_disabled`（保留 zrm-rime*）。

**Win7 图标更新（2026-12-30 再次修订，仍为 1.5.10）**

- Win7 的 `weasel.dll` / `weaselx64.dll`（TSF 语言栏 `IDI_EN`/`IDI_ZH` 图标组）和 `WeaselServer.exe`（托盘图标）替换为新的满版木纹纸图标（自/英/中/重），保留原资源 ID、语言与尺寸；只改图标资源，其他资源与导入表不变。
- Win7 安装包内嵌 `setup.ps1` 保持 UTF-8 BOM（Win7 默认 Windows PowerShell 2.0 直接按 UTF-8 解析）。

**Win11 主包安装修复（2026-12-30 最终修订，仍为 1.5.10）**

- 修 Win11 上安装主包时，若 `System32`/`SysWOW64` 的旧 `weasel.dll` 正被 TSF 宿主机占用，`setup.ps1` 抛终止错误并 `exit=1`、NSIS 弹「安装脚本返回代码 1」的问题：TSF 替换改为先复制程序目录，系统目录替换用 try/catch 吞掉占用错误；重试 3 次仍失败则保留原文件并注册开机替换（开机脚本源指向持久的 Program Files 新文件，不再引用会被 NSIS 删除的临时解包目录）。Win7 安装包不受此问题影响，哈希不变。
- 若仍出现其他原因导致的 `exit=1`，请把 `%TEMP%` 下最新的 `zrm-rime-setup-*.log` 发回定位。

**Win7 WinSparkle 修复（2026-12-30 最终修订，仍为 1.5.10）**

- 修 Win7 安装卡在「安装小狼毫 0.14.3」并弹「WeaselServer.exe - 系统错误：无法启动此程序，因为计算机中丢失 WinSparkle.dll」的问题。
- 原因：0.14.3 官方安装器升级时会先执行 `ExecWait "$INSTDIR\WeaselServer.exe /quit"`；若旧安装目录缺 `WinSparkle.dll`，这一步就会弹错并阻塞官方安装器。此前 Win7 包未自带 `WinSparkle.dll`，依赖官方安装器复制；官方 `SetOverwrite try` 在旧文件被占用时可能跳过复制，卸载器 `/REBOOTOK` 又可能在重启后删除旧文件，造成后续缺失。
- 修 `work/sfx/stage7`：payload 增加官方 0.14.3 的 `WinSparkle.dll`；运行官方安装器前先停旧 `WeaselServer`/`WeaselDeployer`，并把缺失或哈希不符的 `WinSparkle.dll` 补回旧安装目录（避免 `WeaselServer.exe /quit` 弹错阻塞）；官方安装完成后再校验补齐一次；最终启动算法服务前再次检查，缺失则警告并跳过启动，不弹系统错误。脚本保持 UTF-8 BOM。

**界面与图标**

- 候选窗提示行改为暖浅黄木纹纸背景（约 85% 不透明度，圆角裁剪、纸纤维/木纹随 DPI 缩放），主题名「自然码·木纹纸」。
- 新一套满版木纹纸图标（自/中/英/全/半/重，微软雅黑粗体大字），Windows 输入法列表显示名改为「小狼毫（自然）」。
- 编码行不再显示「调简 / 字简 / 词简」，仅切形时显示「切形」；缓冲行只显示当前高亮候选 + `_`。

**鼠标操作（主包 Weasel 0.18.0 TSF/Server）**

- Shift+左键候选：置顶（📌）；Shift+右键：撤销置顶；Ctrl+T 置顶/取消照旧。
- 普通右键候选：按当前输入编码写入 `%APPDATA%\Rime\custom_phrase.txt` 造词（权重 1000000，去重；`zrm_sanzi.lua` 实时读取，立即生效，无需重新部署）。
- Shift+滚轮停在候选上：上滚升频前移、下滚降频后移（每次一格，±30），记录在 `%APPDATA%\Rime\zrm_freq.txt`，由新增 `zrm_manual_freq.lua` 稳定重排，置顶候选仍固定最前。

**原自然码规则**

- `'` 恢复选第 3 候选；`;` 选第 2 候选。
- 词语首末辅助码改按 Tab；单字/造词/切码补形码也统一 Tab；单字 3/4 码整码仍可直接形码（deb/debu→的、uiop→是）。整句/多码不再自动把后续字母当形码。
- `,` `.` 平时是中文标点，带缓冲一起上屏（`de,`→「的，」）；按 Tab 后才是移动编码光标。
- 二码/三码简拼词固定位次：第 1 条纯简拼词放到 `1 + min(2, 单字候选总数)` 位（≥2 单字→第 3，恰 1→第 2，0→第 1）；二/三码取消三态开关，四码仍由「字优先/词语优先/调频优先」控制（默认调频优先）。
- 四码标准全码单字优先只认 `zrm_hint` 标准全码；第 2 位保留一个高频/置顶词。
- 长码刚按 Tab 无可筛候选时保留原候选、不清空缓冲。
- 超过 4 码的奇数长度编码末尾一码按简码识别（如 hlmzy、vshwm、veyhyekeyib）；用户词库不生成整句时按「前 n−1 码最佳词 + 末字母简码单字」通用组合，每前缀取未删黑名单的首个末字（一→有→也…顺延；hlmzy 删掉还没一后首候选为还没有）。
- 取消 Shift 单击切换中英，避免干扰 AutoCAD 框选/Shift 置顶等；中英切换保持小狼毫/系统原有 Ctrl+空格。
- Shift+Delete 删词、Shift+左键置顶、Shift+右键撤销等均不与中英切换冲突；删词写入 `zrm_blacklist.txt` 并按词屏蔽所有编码。

**安装与升级**

- 安装包正式更名为 `zrm-rime-<版本>-setup.exe`（Win7 为 `zrm-rime-<版本>-win7-setup.exe`），后续沿用该系列；WeaselServer 自动升级同步改用新文件名。
- 修安装时 `WeaselServer.exe` 被提前改名导致「Windows 找不到文件」的问题：全程保留原 exe（备份+临时文件原子替换，失败/中断可从 `.zrmbak` 恢复）。
- 修 32 位安装器写 `System32\weasel.dll` 被 WOW64 重定向到 SysWOW64 的问题：用 `Sysnative` 写真实 64 位 System32，并同步更新输入法显示名注册表。
- 测试包系列 1.5.10-test1…test13 → 正式版 1.5.10；主回归 **338 PASS / 0 FAIL**（rules 1 + full 158 + lite 179），Win7 main 158 / lite 179。

## 1.5.9（2026-12-27）— 三态排序开关（默认调频优先）；四码标准全码单字优先

- **三项排序开关合并**：原开关1「字优先/调频优先」与开关4「单字/词语优先」合并为三态单选组（schema 用 librime `options` radio group：`word_first` / `four_phrase_first` / `freq_first`，`reset:2`，states 依次 字优先 / 词语优先 / 调频优先）。**默认改为调频优先**（Rime 原频度直通）。Ctrl+Shift+F3 设置菜单改为3项，第1项「排序：当前 → 下一」，按1循环；Ctrl+Shift+F4 方案选单的三态单选组也来自同一 schema。状态提示默认「调简」，字优先「字简」，词语优先「词简」。
- **标准全码**：四码「字优先」只把 `zrm_hint` 标准主码与输入完全相等的单字提前。如 `jmbj` 只认 贱（不是 兼）；`兼` 的标准全码为 `jmbd`。词库里的容错/多形码单字（如 `兼 jmbj`、`賎 jmbj`）不再参加单字优先，留在原候选序列里按 Rime 原频度（与词同权）。`jixx` 没有标准全码单字时回原序。2/3 码沿用之前用户确认的字优先规则。
- **第2位保留一个高频/置顶词**：字优先排序 = 第1位首个标准整码单字 → 第2位从自造/置顶/高频记忆词（user_table count>5）中取一个非单字词 → 其余标准整码单字 → 其余候选按 Rime 原序。`vihv` → 稚、指挥、炽、植…；`ky` → 会、可以、快…；没有整码单字时才回原 top 保底。
- **] 翻页自动切码**：`wjdi]` 翻到追加单字时 `update_notifier` 自动切到 `wj di`，再打 `yy`→万应/顽/魭→2顽→`uw`→1敌→上屏顽敌。
- **版本**：沿用1.5.8期间的自动切码、2~4码统一、ky高频记忆词、第2位高频词和本轮三态/标准全码，整体由 **1.5.9** 起版。主回归 299 PASS / 0 FAIL（rules1 + full139 + lite159）。

## 1.5.8（2026-12-26）— 新增「单字优先 / 词语优先」短码开关（2~4 码），默认单字优先

- **新开关 `four_phrase_first`（2~4 码排序）**：默认 `reset: 0` = **单字优先**。在 **Ctrl+Shift+F3 设置菜单第 4 项**（`单字/词语优先：单字优先` / `词语优先`）或 **Ctrl+Shift+F4 方案选单**最后一项切换；完整、精简（含 Win7）三套 schema 的 `switches` 都带这个开关，默认都是单字优先。
- **单字优先（2026-12-26 同版本修订）**：用户反馈 wjyy 在字优先下仍是 武警医院、外接音源、万应 排在 顽 前面。现改为：自造/置顶等显式词最多 3 个保底前置（自动记忆的高频 user_table 不占 top）→ **全部整码单字**按 Rime 原始频度顺序 → 其余普通候选（原始频度序）；不再沿用 1.5.4 的“只补至多2个单字进前5席”。实测 lite：`wjyy` → 顽、魭、武警医院、外接音源、万应…；`xdyy` → 翔、详、鱶、相应、响应、现代远程教育…；`yijy` → 镱、铱、镒、钇、帟、鉯、觺、釶、鏔、鉇、已经、一经、远程教育…（10个整码单字在前，第11是已经）；`jmbj` → 兼、贱、賎、减半、界面布局、兼办…；`jixx` → 急、机械、技协、鸡血…。
- **词语优先**：切到词语优先后，2~4 码均不提前单字，仍保留自造/置顶/高频记忆词最多 3 个的保底前置，其余完全按 Rime 原始频度顺序。实测精简词典 `yijy` → 已经、一经、远程教育、意境、一惊、易经…（`镱`、`铱` 第16/17位）；`xdyy` → 相应、响应、现代远程教育、想赢、相映、相迎、新的一页、翔、详、鱶…。**2026-12-27 同版本再修订：2、3、4 码统一受这个开关控制**：单字优先=2~4 码均“保底前置→全部整码单字→其余原序”；词语优先=2~4 码均按 Rime 原频度（`de`→的、地、得、第二、德、底； `yijy`→已经、一经、远程教育…）；取消 3 码“至多5个单字先行”和 2 码“始终原序”的旧特例。1.5.7 的“完整匹配后末尾追加前两码单字”照旧只在末尾追加（两种模式都不提前）；`freq_first`（调频优先）仍整体透传、不受此开关影响。
- **实现**：`lua/zrm_single_priority.lua` 把原先只作用于 n==4 的 `not ctx:get_option("four_phrase_first")` 分支改为 n==2~4 通用；单字优先一次收集全部整码单字先 yield，词语优先跳过；删除原 n==3 的“至多5单字”和 n==2 原序特例。`lua/zrm_settings_def.lua` 第4项标签由“四码单字/词语优先”改为“单字/词语优先”（开关名仍 `four_phrase_first` 以兼容已保存设置）；三套 schema 的 switches 不变。
- **] 翻页到追加单字自动切码（同版本再修订）**：`lua/zrm_no_initials.lua` 的 `init` 新连 `update_notifier`：输入/光标不变、高亮从词变为追加单字、该候选 `span` 末端还在光标前且无已选段时，自动把 `ctx.caret_pos` 设到候选 `_end`——`wjdi` 翻页到“弯/丸…”后缓冲行立即成为 `wj di`。随后输入形码 `yy` → `wjyy di` 得 万应/顽/魭，按 `2` 得 `顽di`；余下 `di` 是下一组，敲 `uw` → `1 敌` → `1` 上屏“顽敌”。普通打字（input改变）不触发；已有已选段不触发；1.5.5 的 `select_notifier` 原样保留。
- **ky 高频记忆词修正（2026-12-27）**：用户截图 `ky` 的“可以”仍第一——它是 `zrm-rime_lite` 用户词库中 commit_count=185 的 user_table 高频自动记忆词，被单字优先的 top 保底提前。现单字优先时 user_table 不再进 top（显式自造/置顶词仍最多3个保底；词语优先仍保留旧 top）。纯规则加 ky 回归：单字优先 → 会、快、可以；词语优先 → 可以、会、快。
- **单字优先第2位保留一个高频/置顶词（2026-12-27 再调）**：用户反馈 vihv 全单字在前很好，但第2候选希望保留一个高频/置顶词。现在单字优先：第1候选是首个整码单字 → 第2候选从 top（自造/置顶/高频 user_table count>5）取第一个非单字词 → 其余整码单字 ← 其余候选原序；没有整码单字时仍按旧 top 最多3个保底。实测 ky → 会、可以、快；vihv → 稚、指挥、炽、植…（用户库 指挥 c=7；只会 c=2 不算）。置顶词测试也改为 #1 贼、#2 计算机📌，Ctrl+T 取消置顶先下移到第2候选。词语优先保持不变（原 top 最多3个）。
- **验证**：MIRA 主测试 **293 PASS / 0 FAIL**（规则 1 + full 136 + lite 156）：纯 Lua 规则更新为整码单字全部优先的期望并新增 wjyy 回归；full / lite 的 yijy/xdyy/jmbj/jixx/wjyy 断言同步为“整码单字在前、普通词在后”的实际顺序；Ctrl+Shift+F3 第4项切换后词语优先、再切回单字优先的断言也更新。另在 lite 加 `paging_compose` 5 条：`wjdi]` 翻到追加单字时自动切成 `wj di`；`]yy` → 万应/顽/魭；`]yy2` → 顽di；`]yy2uw` → 1敌；`]yy2uw1` → 上屏“顽敌”。Win7 方案 schema 136 PASS，Win7+lite 156 PASS。
## 1.5.7（2026-12-25）— 2码及多码完整匹配后追加首字单字（逐字成词）；候选条纯简拼按码长限额

- **2 码及以上完整匹配之后追加“首字单字”**：输入 2 码及以上（含 3/4 码与 >4 多码）时，先按原有规则列出全部完全匹配的字、词（高频/置顶/自造等排序与 1.5.4 规则不变，词量仍按前面限额控制）——随后在列表末尾追加匹配**前两码**的单字候选（词库频度序；前两码没有单字时退到第一码；已出现过的同名单字不重复）。这些单字就在同一个候选列表里，可翻页查找，**不用切编码**。选中它只吃掉前两码（一码情形吃一码），Rime 自动把剩余编码作为下一组候选，继续选字成词。例（精简词典）：`xdyy` 前 10 项不变（相应、响应、现代远程教育、翔、详、想赢、相映、相迎、新的一页、鱶），之后接 想、向、像、象、相…；`uijj` → 市场经济、事出紧急、是、时…，选 3“是”后余 `jj` → 经济 → “是经济”；`xgy` → 新工艺、习惯于、下个月、小、下…，选 4“小”后余 `gy` → 乖… → “小乖”；`dfu` → 电风扇、地方税、大丰收、扽、扥、抌；**多码 `zsdovu` → 总舵主、总、宗、纵…**（总舵主后补前两码 zs 的首字单字，共 73 项；选 2“总”后余 `dovu` 继续出下一组候选）；`vhwulq` → 账务、璋、张、长…；**2 码 `ms` → 夫人、没、吗、么…**（前两码 ms 只有词没有单字 → 退单码 m）。实现：`lua/zrm_single_priority.lua` 在原有排序输出完成后 `append_prefix_singles`（仅纯字母 n>=2、光标在码尾、未选字时追加；`ctx.composition==nil` 的纯 Lua 规则测试 stub 自动跳过）。
- **纯简拼候选按码长限额（频度优先）**：候选条内纯简拼词（编码＝各字读音首码）按 Rime 原始频度顺序只保留前 N 个——**两码 4 个、三码 3 个、四码 2 个**（`zrm_abbrev.abbrev_quota`），由 `zrm_no_initials` 执行。1.5.3 的“仅低频简拼≤2个”被此统一限额取代；真实全双拼词、单字、普通词语不受影响也不占名额。实测四码 `xdyy` 的 6 个简拼只剩 2 个（现代远程教育、新的一页；现代意义/现代语言/现代英语/像刀一样不再出现），`yijy` 留远程教育、遗传基因，`jmbj` 留界面布局、居民搬家，`bhvu` 仍是帮助、帮主、绑住、不坏之身、变化之术；三码 `bjb` 4→3（去并具备），`dyh` 6→3（留多元化、多样化、多用户）；两码两种词典实测纯简拼都不足 4 个（上限已在 `zrm_abbrev.abbrev_quota` 回归覆盖）。>4 码、单引号辅助码与造词切分中间态保持原规则。
- 验证：MIRA 主测试 **265 PASS / 0 FAIL**（规则 1 + full 125 + lite 139）、Win7 方案 schema 125 PASS、其 lite 用例 139 PASS；新增 2/3/4 码与多码追加首字单字的顺序、翻页可见（候选数≥90）、选中追加单字后自动进入下一组并续选成词，以及纯简拼限额的回归。Win10 主包 `WeaselServer.exe` 为 ZRM_VERSION 1.5.7（1,395,200 B，SHA-256 `54494c57207f29582789ee59d06c05c5a15c1b551056e6078c9a715cf1c56faf`）；Win7 包仍用已简体化的官方 0.14.3 x86 + 新 Lua。安装包禁带自造词闸门、Win7 简体菜单与 PowerShell 2.0 兼容安装脚本沿用 1.5.6。

## 1.5.6（2026-12-24）— Win7安装器热修：兼容系统自带PowerShell 2.0；界面组件替换失败不再中断整套安装
- **现象**：1.5.4/1.5.5的Win7专用包在真实Win7上运行后仍显示原繁体托盘菜单、新排序/简拼修复均未生效，重启后不能切换中文。原因是1.5.4加入的简体界面/方案清理段位于TSF与Lua安装之前：其中使用了仅PowerShell 3.0+才支持的 `Get-ChildItem -File`，而Win7 SP1默认是PowerShell 2.0；在脚本 `$ErrorActionPreference='Stop'` 下该段一旦报错就跳到最外层catch，后面的TSF注册、28个Lua文件、配置复制和全新部署全被跳过。官方安装的旧服务/菜单仍在，故界面与功能都像没装。
- **Win7安装脚本重写兼容**：简体界面与方案清理段全部改为PowerShell 2.0可用写法（`Get-ChildItem ... | Where-Object { -not $_.PSIsContainer }`，去掉PS3+表达式赋值等），并通过Windows PowerShell解析器及`-DryRun`演练。此段成为**非致命增强**：任何界面/清理异常只记WARNING，绝不再阻断TSF、Lua、配置等主安装。
- **界面exe可靠替换**：`WeaselServer.exe` / `WeaselDeployer.exe`替换前循环停止残留进程，最多4轮重试、每轮SHA-256核对，必要时先把占用中的旧文件改名 `.zrm-old` 再写新文件，失败则还原旧文件。若连改名也被锁，自动把新exe暂存在安装目录 `zrm-ui-new` 并写入 `PendingFileRenameOperations`，由Windows下次启动时替换；状态记在 `%APPDATA%\zrm-win7-ui-status.txt`（`OK`或`SCHEDULED_REBOOT`）。
- **可诊断、不假成功**：NSIS现检查setup.ps1退出码。退出码1显示红色“安装未完成”并保留 `%TEMP%\zrm-rime-win7-setup-*.log`路径；退出码2显示“主程序/TSF/Lua已处理，但简体界面或方案整理未全部完成，请先重启再运行一次安装包”，不再静默装完假象。脚本仍使用官方0.14.3 x86引擎目录与已验证的简体x86文件，1.5.5的新Lua修复一并包含。
- 主包 `WeaselServer.exe` x64 重编为 ZRM_VERSION 1.5.6（1,395,200 B，SHA-256 `3b07098a8fa4be2b02e435dbe6ca03e615065e0f381eb8f6578511462fdcae20`）；Win7包继续简体化官方0.14.3 x86。保留1.5.5造词切分态隐藏简拼/顽不残留yy，1.5.4四码单字可见、Win7简体菜单、两版安装包禁带自造词。

## 1.5.5（2026-12-24）— 修复造词/切码中间态冒出三、四声母简拼；选中“顽”不再残留 yy
- **复现**：在组字输入中把光标移到编码中间（`wjy‸di` / `wjyy‸di`，右侧 di 尚待处理），Rime 只按光标左段出候选。1.5.0–1.5.4 的 `zrm_no_initials` 遇到 `mid` 就原样透传：`wjy` 左段冒出“万金油、我建议、我就要”等三声母简拼词；`wjyy` 左段冒出“武警医院、外接音源、外教英语、外界原因、文静优雅…”等四声母简拼词。造词/切码时这些缩写会误当单字选择。
- **修复**：`lua/zrm_no_initials.lua` 只在**尚未选字的纯光标切分态**（`caret_pos>=3`、光标在中间、无 kSelected/kConfirmed）启用新规则：凡多字候选且完整编码＝各字读音首码（`zrm_abbrev.is_initial_code`），无论权重全部隐藏；真实全双拼词、正常整码单字保留。实测先读候选：`wjydi` 光标在 wjy|di → 只剩 弯、腕、顽、脘、脕、魭（full 另保留真实全拼词“尾迹云”）；`wjyydi` 光标在 wjyy|di → 只剩 万应、顽、魭（full 另有“万英”）；已无任何三/四声母简拼。已有缓冲字的正常造词仍走原逻辑，原有崔→淑→其、胎架、补形码等回归全通过。
- **“顽”选中后残留 yy 修复**：切分态 `wjyy|di` 中 Rime 把完整码 `wjyy` 的“顽/魭”只作为首音节 span2、quality 0 的临时候选返回，选中只吃 `wj`，留下 `yy`，造成“顽yy‸di”。现在若 `zrm_hint[单字]` 的完整码以当前光标左段开头（顽/魭都是 wjyy），重建为覆盖 `0..caret_pos` 的候选并同步 preedit；不匹配的临时单字丢弃。实测 `wjyydi{Left}{Left}2` 或 `wjydi{Left}{Left}3` 后：选中“顽”只余下原本的 `di`（`顽di`，不再有 yy），继续按1或空格即上屏“顽的”；普通不回退光标的 `wjyy4` 仍直接上屏“顽”。
- 因版本号变更，`WeaselServer.exe` x64 重编为 ZRM_VERSION 1.5.5（1,395,200 B，SHA-256 `42645afcac5c7954c74e531bd81c3b46c26b3bdc428d55af8da6e89f612a1ba8`）；Win7 仍用已简体化的官方 0.14.3 x86 + 新 Lua。1.5.3/1.5.4 的简拼限额、单引号辅助码续句、四码单字可见、Win7 菜单清理和禁带自造词闸门全部保留。

## 1.5.4（2026-12-24）— Win7四码单字可见；Win7方案选单只留目标方案并简体中文化；安装包禁带自造词
- **修复 Win7 四码第一页没有单字候选**：1.5.2 恢复纯频度后，xdyy 的整码单字“翔/详/鱶”落到第11/13/14位，Win7 每屏5项时第一页只有相应、响应、现代远程教育、想赢、相映。1.5.4 在 `lua/zrm_single_priority.lua` 对四码改为有界补位：自造/置顶/高频记忆词最多3个仍最前；与它们合计占前3个优先位的是 Rime 原始序前若干普通候选；若其中整码单字不足2个，再把原始单字顺序最前的补到第4/5席；其余候选仍严格按原始频度。Win7/Win10、lite/full 实测一致：`xdyy` → 相应、响应、现代远程教育、**翔、详**、想赢、相映…；`yijy` → 已经、一经、远程教育、**镱、铱**、意境、一惊…；`jmbj` → 减半、界面布局、兼办、兼、贱…（原本已有单字在前，不动）；`jixx` → 机械、急、技协、鸡血…（不动）；`de` → 的、地、得、第二（两码原序不变）。不再把全部生僻单字提到高频词之前。
- **Win7 只保留目标输入方案**：参考主包对 Weasel 0.18 的清理，Win7 `setup.ps1` 在官方 0.14.3 安装完成后把安装目录 `data` 里的注音、仓颉、地球拼音、明月/朙月等官方方案与缓存移入 `data\_disabled`，并清理 `%APPDATA%\Rime` 中旧版残留的官方方案文件；只保留「自然码Rime版（Win7）」。包内共享 `data/default.yaml` 的 `schema_list` 也只列 `zrm-rime_win7`，标题改为简体“〔方案选单〕”。实验证 MIRA `zrm-rime_win7` 全套通过。
- **Win7 界面强制简体中文**：官方 Weasel 0.14.3 的 `WeaselDeployer.exe` / `WeaselServer.exe` 内嵌字串实际全是繁体。两文件用同长度简体替换并校验资源/PE完整（不改引擎、协议、版本号、Win7兼容性），安装时覆盖到 Weasel 目录并核对 SHA-256；其它界面字串含“方案选单设定”“请勾选所需的输入方案”“获取更多输入方案”“用户词典管理”“设定字体”“输入法设定/用户词典管理/用户资料同步/检查新版本/重新部署”等及提示消息均已简体化。主包 WeaselServer x64 同时重编为 ZRM_VERSION 1.5.4（1,395,200 B，SHA-256 `241aefec359e7635191f51a70720a330d7ed0d1817720e71f69b208917afb9a2`）。
- **两个安装包永久禁带自造词/用户数据**：新增打包前闸门 `work/_sanitize_payload.py`，`_mkfinal.cmd` 与 `_mkwin7.cmd` 每次先运行，清理并校验 stage2/stage7/stage 中的 `custom_phrase.txt`（人工自造/置顶词表）、`zrm_sanzi_initials.txt`（三字自造词记录）、`zrm_blacklist.txt`（删词记录）、`user.yaml`/`installation.yaml`/`user_dict.yaml`、`*.userdb*`/`*.ldb`/`*.snapshot`/日志及旧备份；NSIS 的 `File /r` 再加 `/x` 排除关键文件作双保险。setup 不再复制或覆盖 `custom_phrase.txt`，干净安装不带任何自造词；用户已有的个人词库/自造词留在本机不被删除。主包与Win7包均适用。

## 1.5.3（2026-12-24）— 低频简拼每屏最多2个；单引号改为词语首末辅助码/继续输入下一词
