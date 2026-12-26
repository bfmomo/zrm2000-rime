-- 短码候选排布（2~4 码；1 码仍由 zrm_one_code 固定一级简码在首位）：
--   2 码：Rime 原始频度顺序（单字/高频双声母词本就在前列）。
--   3 码：自造词/置顶词/高频记忆词（最多 3 个） → 至少 5 个单字 → 原始顺序。
--   4 码（单字优先，默认）：自造词/置顶词/高频记忆词（最多 3 个） → 全部整码单字
--         （保持 Rime 原始频度顺序）→ 其余普通候选（保持 Rime 原始频度顺序）。
--   4 码（词语优先，four_phrase_first=true）：自造词/置顶词/高频记忆词（最多 3 个）
--         → 其余严格保持 Rime 原始频度顺序。
--   1.5.7 的“末尾追加前两码单字”单独仍排在所有原始候选之后（单字优先/词语优先都不改它）。
--
-- 2026-12-24 1.5.4：1.5.2 恢复纯频度后，高频词首位问题解决，但 Win7 每屏只有5项，
-- xdyy 的整码单字“翔/详/鱶”排到第11/13/14，第一页全是词语，用户报“四码不显示
-- 单字”。当时做过“原始单字顺序最前的至多2个补进前5席”的有界补位；示例：
-- xdyy → 相应、响应、现代远程教育、翔、详…；yijy → 已经、一经、远程教育、镱、铱…。
-- 2 码 de 的“的、地、得、第二”自然顺序不变。调频优先仍完全透传。
-- 2026-12-26 1.5.8：新增 four_phrase_first 开关（reset=0 默认 = 单字优先；true = 词语优先）。
-- 同一版本修订：用户反馈“单字优先”下 wjyy 仍是 武警医院、外接音源、万应 排在 顽 前面。
-- 现在单字优先改为真正的“保底前置后，全部整码单字按原频度排在所有普通词之前”，
-- 不再只把 2 个单字补进前5席；词语优先仍为自造/置顶/高频记忆词 → Rime 原频度顺序。
-- 3 码、2 码规则不受影响。开关见 lua/zrm_settings_def.lua 第4项及 schema 的 switches。
-- 自动记忆词（user_table）count<=5 不强制前置，让它按 Rime 学到的频度自然参与；
-- count>5 才进入最多 3 个的前置位。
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

-- 2026-12-25 1.5.7（第三轮）：2/3/4 码及 >4 码完整匹配候选之后，追加“首字单字”：
--   取前两码（前两码没有单字时退到第一码）在词库里的单字候选（频度序），
--   让用户不改编码就能接着按字选成词。只在未选字、光标在码尾、纯字母时追加；
--   已有同名单字不重复；追加发生在原有排序输出完成之后，不改变前面任何候选的顺序。
local mem = nil

local function has_selection(ctx)
  local comp = ctx.composition
  if comp == nil then return true end -- 纯 Lua 规则测试没有 composition：不追加
  local segs = comp:toSegmentation():get_segments()
  if #segs > 1 then return true end
  for _, sg in ipairs(segs) do
    local st = tostring(sg.status)
    if st == "kSelected" or st == "kConfirmed" then return true end
  end
  return false
end

local function should_append(ctx, typed, n)
  -- 2026-12-25 第三轮：3/4 码之外，多码（>4）也同样在词后追加首字单字；
  -- 2 码也适用（两码配不上单字时退到单码，见 append_prefix_singles）。
  if n < 2 then return false end
  if typed:match("^[a-z]+$") == nil then return false end
  local caret = ctx.caret_pos or n
  if caret ~= n then return false end
  if has_selection(ctx) then return false end
  return true
end

local function append_prefix_singles(typed, env, seen)
  if not mem then mem = Memory(env.engine, env.engine.schema) end
  local function add_for(code)
    if code == "" or not mem:dict_lookup(code, false, 200) then return false end
    local found = false
    for e in mem:iter_dict() do
      local tx = e.text or ""
      if utf8.len(tx) == 1 then
        found = true
        if not seen[tx] then
          seen[tx] = true
          yield(Phrase(mem, "table", 0, #code, e):toCandidate())
        end
      end
    end
    return found
  end
  if add_for(typed:sub(1, 2)) then return end
  add_for(typed:sub(1, 1))
end
local function filter(input, env)
  local ctx = env.engine.context
  local typed = ctx.input or ""
  local n = #typed
  local do_append = should_append(ctx, typed, n)
  -- 1.5.8：四码“单字优先/词语优先”开关，只影响 n==4 的补单字分支。
  local four_phrase_first = ctx:get_option("four_phrase_first")
  if ctx:get_option("freq_first") or n < 2 or n > 4 then
    local seen = {}
    for cand in input:iter() do
      local tx = cand.text or ""
      if single_char(tx) then seen[tx] = true end
      yield(cand)
    end
    if do_append then append_prefix_singles(typed, env, seen) end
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

  if n == 4 and not four_phrase_first then
    -- 2026-12-26 1.5.8 修订：四码单字优先 = 保底前置之后，先把全部整码单字
    -- 按 Rime 原始频度顺序输出，再输出其余普通候选（也保持原始频度）。
    -- 不再保留“前3个位置只让原序普通候选占”的旧有界补位（会让 wjyy 的顽排第4）。
    local singles = {}
    for _, c in ipairs(all) do
      if not taken[c] and single_char(c.text or "") then
        singles[#singles + 1] = c
        taken[c] = true
      end
    end
    for _, c in ipairs(singles) do yield(c) end
  elseif n == 3 then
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
  -- 1.5.7：完整匹配的原有排序全部输出后，再追加前两码（无单字再前一码）的首字单字。
  if do_append then
    local seen = {}
    for _, c in ipairs(all) do
      if single_char(c.text or "") then seen[c.text] = true end
    end
    append_prefix_singles(typed, env, seen)
  end
end

return filter