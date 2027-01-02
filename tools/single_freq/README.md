# 单字独立频度 × 读音权重工具（合并自 Gitee PR #1，作者 zhou-zhinong / 周志农）

本目录记录“单字权重改用独立单字频度 × 读音统计”的数据、脚本与整合结果。

## 数据与脚本

- `zrm_gen_corpus.py`：用 LLM 生成 7,930 句合成语料（场景/风格提示词）。
- `zrm_single_freq.py`：切词后只统计长度为 1 的独立单字 token；多音字按 `(字, 读音)` 统计并映射双拼码；未覆盖读音用词组 log 权重做 1% 先验平滑。
- `zrm_calibrate.py` / `zrm_v3_calibrated_reading_freq.tsv`：叠加真实上屏校准（`real_count × boost`），保留 26 个一级简码人工权重。`zrm_v3_calibrated_userdb_freq.tsv` 为校准用的 userdb 统计。
- `official_weight_patch.tsv`：作者原始补丁（仅列出相对旧词典有变化的基础 `(char, code2)`，8,204 行，列为 `char code2 official_weight new_weight`），是原始模型的审计快照。
- `zrm_apply_weights.py`：作者原始应用脚本（pilot 版本，可读取带 `final_weight` 列的 calibrated TSV）。

## 最终词典的整合方式（2027-01-03，合并时）

作者原始 `final_weight` 最大约 6,350,891，而词典中多字词权重通常在几十万以内（最高约 574 万），直接替换会让单字压过词组与整句组句，并改变四码原序。最终**没有直接把 raw `final_weight` 写进词典**，而是：

1. 对每本词典的单字条目（字长 1、编码长度 ≥ 2、权重非 26 个 9,000,000 一级简码）按 `(char, code2=编码前 2 位)` 分组；
2. 对每个 `code2`，保留旧词典该码下全部单字权重的**多重集合与位次分布**，只按新 `final_weight` 从高到低重排该码下的单字，依次赋予旧权重；
3. 人工修正：新数据中 `du` 码“堵”超过“读”，会把 `dudhqmxdmudewjvgbj` 的组句从“读当前项目的完整版”变成“堵当前项目的完整版”，因此整合时把“读”保持在该码首位，其余按新排名顺延（`du` 结果：读、堵、但是、度…）。

这样既保留了周老师要修的“码内单字按独立频度排序”（如 `ji` 几/机/记/计/急、`di` 第/低/地、`yt` 越/月/约、`ni` 你/尼/腻、`so` 所/索/锁、`id` 窗/创/床），又不改变单char与词条之间的权重关系、不破坏整句组句与四码词优先。

## 最终结果与复现

- `integrated_weight_patch.tsv`：最终应用表（26,109 个 `(char, code2)`，列 `char code2 old_weight raw_new_weight applied_weight`）。
- `apply_integrated_weights.py`：把最终应用表写入 `zrm-rime.dict.yaml` / `zrm-rime_lite.dict.yaml`（保留 BOM/行序，只改权重列，跳过 9,000,000 人工权重）。
- 校验：两本词典整合后单字阅读权重完全一致；相对 PR 前多字词零改动；26 个一级简码权重不变；固定 MIRA **516 PASS / 0 FAIL**（full/lite 各新增 `single_reading_weights` 4 条：di/ji/yt/du）。
