-- 短码候选排布（2~4 码；1 码仍由 zrm_one_code 固定一级简码在首位）：
--   2/4 码：显式自造词/置顶词/高频记忆词（最多 3 个） → Rime 原始频度顺序。
--   3 码：显式自造词/置顶词/高频记忆词（最多 3 个） → 至少 5 个单字 → 原始顺序。
--
-- 普通候选必须保留 Rime 的原始频度顺序。table_translator 把单字、词语放在同一
-- 频度标尺上，user_dict 的学习结果也已经反映在 quality 中；再按“单字优先/词语
-- 优先”分组会把这个信号盖掉。例如四码 yijy 的“已经”权重 502755，原始首位，
-- 重新分组却会把权重 39 的“镱”等生僻整码单字全提到它前面；jmbj 的“减半”
-- （47630）也会排到“兼/贱/賎”后面。二码 de 的“第二”同样会被低频繁字压后。
-- 因此 2、4 码普通候选不再按字数分组，只保底提升显式词和高频记忆词；
-- 3 码仍保留既有的“至少先出 5 个单字”规则。
-- 自动记忆词（user_table）count<=5 不强制前置，让它按 Rime 学到的频度自然参与；
-- count>5 才进入最多 3 个的前置位。调频优先(freq_first)仍完全透传。
local function single_char(t)
  local n = utf8.len(t)
  if n then return n == 1 end
  return #t <= 3
end

local learned_frequency = 5

local function learn_count(cand)
  -- rime-lua 的 Candidate 没有直接暴露 commit_count；真正的 Phrase.entry 才有。
  if type(cand.to_phrase) ~= "function" then return nil end
  local ok, phrase = pcall(cand.to_phrase, cand)
  if not ok or phrase == nil then return nil end
  local ok2, entry = pcall(function() return phrase.entry end)
  if not ok2 or entry == nil then return nil end
  local ok3, count = pcall(function() return entry.commit_count end)
  if ok3 and type(count) == "number" then return count end
  return nil
end

local function selfmade(cand)
  -- Candidate.type 在 rime-lua 里可能是表对象；除了比较类型名，还按注释标记和
  -- zrm_sanzi 的 math.huge quality 识别。置顶词注释带 📌，自动记忆词注释带 ☯。
  local ty = cand.type
  if ty == "pinned" then return true end
  local cm = cand.comment or ""
  if cm:find("\240\159\147\140", 1, true) ~= nil then return true end -- 📌
  if cand.quality == math.huge then return true end
  -- user_phrase 是自造三字词等显式词；user_table 才是 Rime 自动记忆的历史词。
  if ty == "user_phrase" then return true end
  if ty == "user_table" then
    local count = learn_count(cand)
    if count ~= nil then return count > learned_frequency end
    -- 极旧 rime-lua 未暴露 entry 时保留原判断。
    return cm:find("\226\152\175", 1, true) ~= nil
  end
  return false
end

local function filter(input, env)
  local ctx = env.engine.context
  local typed = ctx.input or ""
  local n = #typed
  if ctx:get_option("freq_first") or n < 2 or n > 4 then
    for cand in input:iter() do yield(cand) end
    return
  end

  local all = {}
  for cand in input:iter() do all[#all + 1] = cand end

  -- 显式自造词、置顶词、高频记忆词最多提升 3 个；其余完全沿用 Rime 的频度顺序。
  local top, taken = {}, {}
  for _, c in ipairs(all) do
    if #top >= 3 then break end
    if selfmade(c) then
      top[#top + 1] = c
      taken[c] = true
    end
  end
  for _, c in ipairs(top) do yield(c) end

  if n == 3 then
    local singles = {}
    for _, c in ipairs(all) do
      if not taken[c] and single_char(c.text or "") then singles[#singles + 1] = c end
    end
    for i = 1, math.min(5, #singles) do
      yield(singles[i])
      taken[singles[i]] = true
    end
  end

  -- 其余候选保持 Rime 原始频度顺序。
  for _, c in ipairs(all) do
    if not taken[c] then yield(c) end
  end
end

return filter
