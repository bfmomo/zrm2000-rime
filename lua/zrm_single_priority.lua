-- 短码候选排布（2~4 码；1 码仍由 zrm_one_code 固定一级简码在首位）：
--   自造词/置顶词/记忆词（最多 3 个） → 单字 → 普通词语。
-- 2 码：前两位按“单字与两声母高频简码词的频度”比较（Rime 原始 quality 顺序，
--       最多两个词语进入前两位）；其后仍是其余单字 → 其余词语。
-- 3 码：至少先出 5 个单字；若不足 5 个，排完可用单字后，剩余位置按原频度顺序
--        （Rime 给出的原始顺序）排列，其他单字和普通词语一起按频度竞争。
-- 4 码：只保留与完整四码匹配的单字（已从翻译器去掉只吃前两码/后两码的 append_single）；
--       全部整码单字之后才是词语。
-- 调频优先(freq_first)时保持原有顺序，不改用户的调频习惯。
local function single_char(t)
  local n = utf8.len(t)
  if n then return n == 1 end
  return #t <= 3
end

local function selfmade(cand)
  -- Candidate.type 在 rime-lua 里可能是表对象；除了比较类型名，还按注释标记和
  -- zrm_sanzi 的 math.huge quality 识别。置顶词注释带 📌，自动记忆词注释带 ☯。
  local ty = cand.type
  if ty == "user_phrase" or ty == "pinned" then return true end
  local cm = cand.comment or ""
  if cm:find("\240\159\147\140", 1, true) ~= nil then return true end -- 📌
  if cm:find("\226\152\175", 1, true) ~= nil then return true end -- ☯
  if cand.quality == math.huge then return true end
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

  -- 2 码：Rime 原始顺序已按频度排好。只取最前 2 个（最多两个两声母简码词）
  -- 与单字比较频度、排在前两位；其余仍按单字 → 词语。
  if n == 2 then
    local front_n = math.min(2, #all)
    local used = {}
    for i = 1, front_n do
      used[all[i]] = true
      yield(all[i])
    end
    for _, c in ipairs(all) do
      if not used[c] and single_char(c.text or "") then yield(c) end
    end
    for _, c in ipairs(all) do
      if not used[c] and not single_char(c.text or "") then yield(c) end
    end
    return
  end

  -- 最前面的自造词/置顶词/记忆词，最多 3 个（单字类型的置顶词也算）。
  local top, taken = {}, {}
  for _, c in ipairs(all) do
    if #top >= 3 then break end
    if selfmade(c) then
      top[#top + 1] = c
      taken[c] = true
    end
  end

  -- 后面的单字：2 码全部；3 码先取至少 5 个（按照原候选顺序）；4 码全部整码单字。
  local singles = {}
  for _, c in ipairs(all) do
    if not taken[c] and single_char(c.text or "") then singles[#singles + 1] = c end
  end
  local limit = (n == 3) and math.min(5, #singles) or #singles
  local front_singles = {}
  for i = 1, limit do
    front_singles[#front_singles + 1] = singles[i]
    taken[singles[i]] = true
  end

  for _, c in ipairs(top) do yield(c) end
  for _, c in ipairs(front_singles) do yield(c) end
  -- 剩余位置保持 Rime 原始顺序/频度：3 码第 6 个起的单字与普通词语按频度排，
  -- 4 码这里是全部词语（第 4 个起的自造词也在其中）。
  for _, c in ipairs(all) do
    if not taken[c] then yield(c) end
  end
end

return filter
