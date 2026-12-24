-- 单引号辅助码的临时状态（不写入用户词库，也不进入 Rime 原生 ctx.input 后缀）。
-- Rime 对“词码'j”这种输入只返回已学过的用户词，会遮住同码其它词典词；
-- 因此辅助码字母由 word_shape_processor 在 speller 之前截获，ctx.input 始终保持
-- “词码'”，候选过滤读取这里的 suffix，底表/用户词都完整。
return { active = false, base = "", suffix = "" }
