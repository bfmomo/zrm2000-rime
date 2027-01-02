# zrm-rime mira 自动测试

用 [rimeinn/mira](https://github.com/rimeinn/mira) 在 Rime 引擎层（schema / Lua / 词表）跑回归。

## 运行（WSL / Linux）

1. 下载 mira（wsl 或 Linux 上，选 librime 1.13.1 + Lua 5.4 版）：

```bash
curl -fsSL -o ~/bin/mira-rime1.13.1-lua5.4 \
  https://github.com/rimeinn/mira/releases/download/latest/mira-rime1.13.1-lua5.4
chmod +x ~/bin/mira-rime1.13.1-lua5.4
```

2. 在仓库根目录：

```bash
MIRA=~/bin/mira-rime1.13.1-lua5.4 bash tests/run-tests.sh
```

也可用 `MIRA_CACHE=...` 指定缓存目录（默认 `tests/.cache`）。

## 文件

- `zrm-rime.test.yaml` —— 完整词典方案的回归（26 个一级简码 + 形码/整句冒烟）
- `zrm-rime_lite.test.yaml` —— 精简词典方案的同款回归
- 2026-12-31 起两套方案还覆盖一级简码新值（`e/q/s`）、静态符号（`odh/osx/osesx/odz/otg/ooy`）与动态日期时间（`dqrq/dqxq/dqsj`）；二级简码维持原有范围回归。
- 长句全双拼与缓冲行点改（2026-12-31 晚）：48 码 `woviuibuxigryigerfuabisidedvveubjihodmnkjdhwluru` 首候选“我只是不习惯一个人傻逼似的对着手机和电脑讲话录入”；`hwyilqtilixtdeboui`→“华裔流体力学的博士”；`keyiuiuiuvujuurufa`→“可以事实水杉输入法”。用 MIRA 模拟 TSF 点击协议（`{Control+Alt+z}`+两位字符序号；`{Control+Alt+y}`+页内序号）覆盖：点“和”列 和/或…、点“似的”列 似的/死的…、按数字/鼠标点只改缓冲不上屏、空格提交修改后的整句（完整/精简均有断言）。奇数长末码简码见 `hlmzy/vshwm/veyhyekeyib`。
- `tests/run-tests.sh` 固定优先使用仓库内 `.github/mira/mira-rime1.13.1-lua5.4`（SHA-256 `ff5ec014d031475a8bd7f83250c3c408dfd07ea294f3133caa3c2ed4617439af`）并校验哈希；上游 `latest` 为可变构建，2026-12-31 更新后候选顺序与旧断言不同，不再用于 CI。
- 2027-01-01 同版本修订：新增 `/`→“、”、`de/`→“的、”、`de,`→“的，”、`de.`→“的。” 断言（取代已取消的万灵药加词测试）；新增精简词典缺词/选中前缀后剩余码整句兜底断言（`quxcwjlyykjwci`、`quxcwjlyykjwci3`、`wjlyyk`）。
- `fixture/default.yaml` —— 测试夹具用最小 `default.yaml`（schema_list + recognizer）。发布 dist 里没有 default.yaml（只有 default.custom.yaml）；mira 需要它在 source_dir 里，所以 runner 会把夹具拼进临时目录。

## 注意

- mira 测试只覆盖 Rime 引擎层。TSF 菜单、自动更新、安装器等仍要手工/其他脚本验证。
- 一批 tests 共享一个 userdb，可能有顺序副作用；需要调频记忆的用例请单独 deploy 或用 patch 隔离。
- 不要提交 `tests/.cache`。
- 2027-01-01：新增 deploy 组 `aux_polyphone`（full/lite 各 6 条）：多音字“奇”主码 jidk（ji）、词库次码 qidk（qi），单字 `qi{Tab}dk` 与造词选完崔淑剩 `qi` 的 `{Tab}dk` 都应出“奇”；`cvuuqi2{Page_Down}{Page_Down}1{Tab}dk1` 上屏“崔淑奇”；同类“熟”（ubdu/uudu）与“淑”同码都出现（只断言在场，顺序随词频/用户词库变化）。固定 MIRA 合计 **387 PASS / 0 FAIL**（rules 1 + full 183 + lite 203）。
- 2027-01-01（造词整码学习）：新增造词后重打 `cvuuqi`/`cuq` 都含“崔淑奇”的断言；因学习修好后候选会按词频变化，调整 `bhvu{Tab}j2`（前面提交过“帮主”后 2 选中“帮助”）与 lite cvuuqi 分页提交块顺序。固定 MIRA 合计 **383 PASS / 0 FAIL**（rules 1 + full 181 + lite 201）。
- 2027-01-01（退格/长语句规则）：新增误按 `=` 后 Backspace 仍删末尾编码、`]` 仍自动切码断言；长语句规则定稿为 sentence/user_table 不超过 12 个汉字进候选，超过 12 字不显示/不成词；9 字整句 `dudhqmxdmudewjvgbj` 恢复为“都当前项目的完整版”，24/32 字超长仍隐藏。新增 17 字超长串 `hebzjmuejitrybxmzerfgssigkyhffgssi` 断言：超长整句不进候选条、首候选注释为  开头缓冲行整段预览，选中首词后同步累积；新增鼠标点选改字词回归（点选字词替换后，空格提交整段）。固定 MIRA **401 PASS / 0 FAIL**（rules 1 + full 190 + lite 210）；另加带预览注释的首候选鼠标点击测试（非编辑态仍按普通候选选中）。
- 2027-01-01（删词黑名单对后置合成生效）：新增 `tests/zrm_blacklist.test.yaml`（6 条，lite 独立 spec；夹具 `tests/fixture/blacklist/Rime/zrm_blacklist.txt` + `tests/fixture/blacklist/zrm_sanzi_initials.txt`，`run-tests.sh` 仅对该 spec 注入 `APPDATA` 与临时 sanzi 文件）。覆盖三字词整码回填（紫冉吗/崔孰奇不得重现，未删的自然码/崔梳奇仍在）、三声母 sanzi、追加单字（紫）、整句合成（可以事实水杉输入法/华裔流体力学的博士）被删后不再出现。固定 MIRA 合计 **407 PASS / 0 FAIL**（rules 1 + full 190 + lite 210 + blacklist 6，日志 `work/mira_del_fix_all.log`）。
- 2027-01-01（候选快选符号错位）：full/lite 各新增 deploy 组 `quick_hint_final_positions`，输入 `wouiyigebyi` 断言第 2 候选 comment 末尾为 `;`、第 3 候选末尾为 `'`、第 1 候选不带快选符号；对应 schema 过滤器顺序改为 `zrm_buffer → quick_hint → simplifier → uniquifier`（quick_hint 必须在 zrm_buffer 之后，但不能放到 uniquifier 之后，否则会改变重复候选去重/数字选词学习行为）。固定 MIRA 合计 **409 PASS / 0 FAIL**（rules 1 + full 191 + lite 211 + blacklist 6，日志 `work/mira_quickhint_final_all.log`）；实机截图 `work/ui20270101_quickhint_fix_crop.png`。
- 2027-01-01（P0五码截断+两态排序）：`zrm_blacklist.test.yaml` 与新增 `zrm_blacklist_full.test.yaml` 各 8 条（新增 vshwm 前8尾全屏蔽→中华门、hlmzy→还没有）；full/lite 各新增 word_priority 6、char_priority 5、default_word_priority 4、two_state_menu 3，纯 Lua 规则重写为两态（词优先顶2双字词/字优先顶2全码单字/置顶最高/2-3码不变/>4码透传）。两态合并为单个 `word_first` 开关：两个主 spec 的 `two_state_menu` 断言 F3 菜单“排序：词优先/字优先”单项切换；纯规则断言 settings_def 为 off/on 单开关；`default.custom.yaml` 加 `switcher/fold_options: false` 保持 F4 第7项单开关。固定 MIRA 合计 **428 PASS / 0 FAIL**（rules 1 + full 196 + lite 215 + blacklist 8 + blacklist_full 8，日志 `work/mira_twostate_all.log`）。
- 2027-01-01（目标/候选用例分离）：整句目标改为上行缓冲行内容（首个编码候选的 `\x01` 注释），不再作为候选 1；候选行只列编码候选（如 `wodevegebuuivfvgdepndu` 候选 1“我的”、目标“我的这个不是真正的频度”；`vegegsngbuvgih` 候选 1“这个功能”、目标“这个功能不正常”）；有目标时空格/回车提交目标整句，数字/`;`/`'` 选下行候选。新增两条用户截图回归（full/lite 各 4 条），旧整句断言改为检查首候选注释与“候选行不含目标”；黑名单 spec 补目标预览不泄露被删整句。固定 MIRA 合计 **436 PASS / 0 FAIL**（rules 1 + full 200 + lite 219 + blacklist 8 + blacklist_full 8）；实机截图 `work/ui20270101_target_wode.png` / `ui20270101_target_vege.png`。
- 2027-01-02（上行光标与TAB编码编辑）：full/lite 各新增 `buffer_cursor` 组，覆盖 `[` 左移定位与下行词编码切换（注释携带 `\x02` 光标/`\x03` 词码）、`]` 循环当前词候选、空格词位填入候选与行尾整句上屏；Tab 改为单次进入编码编辑态（形码字母不进入编码串、不转双拼，`,`/`.` 移光标，`wjdi{Tab},,yy` 筛 顽/魭；`bhvu{Tab}jlde` 不提交、Backspace 可恢复）；造词中途保持编辑态（`cvuuqi2{Tab}du2{Tab}dk`）。隐藏真实候选 `\x05` 只供 Rime 原生提交/学习，测试 `has()` 忽略它。固定 MIRA 合计 **438 PASS / 0 FAIL**（rules 1 + full 204 + lite 217 + blacklist 8 + blacklist_full 8）。
- 2027-01-02 下午（单双字光标切分与符号回退）：`buffer_cursor` 改为 `woyrlldezofa` 的我/原来/的/做法 单双字切分下划线与左端循环、`]` 对当前字词候选翻页后空格取当前页首候选；`odh/osx/osesx/odz/otg/ooy/dqrq/dqxq/dqsj` 断言改为回退后原编码库结果；固定 MIRA **444 PASS / 0 FAIL**。
- 2027-01-02 晚（整句候选 1/直输形码/变色）：full/lite 各新增 `buffer_sentence_shape` 组，覆盖候选 1 为完整整句（`woyrlldezofa`→我原来的做法、17 字/24 字长句）、行尾空格整句上屏、语句中段/形码态回车提交整句、直输单/双字形码（`woyrlldezofa[[[[pd`、`woyrlldezofa[rd`）不改 preedit 并在注释带 `\x03` 编码/`\x08` 形码分隔；旧长句断言由“候选 1 是首词、目标藏注释、12 字内”改为“候选 1 即整句，去掉 12 字上限”；固定 MIRA **470 PASS / 0 FAIL**。
- 2027-01-02 晚 2（清理错误简码别名）：full/lite 各新增 `dict_alias_cleanup` 10 条：`ia` 首候选查且无一定；`yd` 仍出一定；`dk` 无电话、`ao` 无非洲、`wdj` 无湿度计但仍出温度计、`vvv` 无暂住证、`jjh` 无机械化、`uu` 无输入、`ur` 仍出输入、`jlp` 无吉隆波但出吉隆坡。词典删除 full 70 行 / lite 56 行（35 组明显错误别名）；固定 MIRA **490 PASS / 0 FAIL**。
- 2027-01-02 晚 3（两码单字优先）：`zrm_single_priority_rules.test.yaml` 增 4 条纯规则（ms/yd/id/ok）；full/lite 各新增 `two_code_single_first` 9 条（ms/we/us/so/km/id/yd/ok/de），并更新 `ms` 断言为 没、吗、夫人；固定 MIRA **508 PASS / 0 FAIL**。
- 2027-01-03（合并周老师单字频度优化）：full/lite 各新增 `single_reading_weights` 4 条（di→第/低、ji→几/机/坚持、yt→越且乐靠后、du→读/堵/但是）；按新权重同步 `xdyy`（翔/详）、`yijy`（铱/镒）、`ni`（尼/腻）、`ji`（几/机/坚持/记）、`zg`（增/综/最高/赠）、`zsdovu`（宗）、lite `jiy`（第5鸡）、`so`（所/索/所以）、`id`（窗/创/身份/程度）及造词分页命令（`cvuuqi2{Page_Down}2{Page_Down}1`→崔舒七；`cvuuqi2{Page_Down}2{Tab}dk1`→崔舒奇）断言；固定 MIRA **516 PASS / 0 FAIL**。
