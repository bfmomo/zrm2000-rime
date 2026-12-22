-- 输入超过 4 码时，隐藏“单声母词语”（声母缩写）候选。2026-12-20。
--   单声母词语 = 每字只取一声母的词：2字双声母、3字三声母、4字全声母、
--   5字以上前三末一，以及由单声母单字拼出来的整句候选。
--   双拼词、单字候选不动。4 码及以内仍按原有按码长分层规则显示。
local pinyin = require("zrm_pinyin")

local function chars_of(s)
  local t = {}
  for _, c in utf8.codes(s) do t[#t + 1] = utf8.char(c) end
  return t
end

local function is_han(ch)
  local c = utf8.codepoint(ch)
  return c >= 0x4e00 and c <= 0x9fff
end

local function initials_of(text)
  local cs = chars_of(text)
  local out = {}
  for _, ch in ipairs(cs) do
    if not is_han(ch) then return nil end
    local py = pinyin[ch]
    if not py or #py < 2 then return nil end
    out[#out + 1] = py:sub(1, 1)
  end
  return table.concat(out), #cs
end

local function is_initial_code(text, code)
  local n = utf8.len(text)
  if not n or n < 2 then return false end
  local ini, m = initials_of(text)
  if not ini then return false end
  code = code:gsub("%s+", "")
  if code == ini then return true end
  -- 5字及以上“前三末一”的 4 码简码
  if n >= 5 and #code == 4 and code == ini:sub(1, 3) .. ini:sub(-1) then
    return true
  end
  return false
end

local mem = nil
local function fallback(typed, env)
  -- 过滤后一个候选都不剩（如删词后）：按双拼音节前缀给出“无词状态”切字候选（只取 2 码双拼单字）
  if not mem then mem = Memory(env.engine, env.engine.schema) end
  local seg = env.engine.context.composition:back()
  local st = (seg and seg._start) or 0
  local code = typed:sub(1, 2)
  if mem:dict_lookup(code, false, 200) then
    for e in mem:iter_dict() do
      if utf8.len(e.text or "") == 1 then
        yield(Phrase(mem, "table", st, st + 2, e):toCandidate())
      end
    end
  end
end

local function filter(input, env)
  local typed = env.engine.context.input or ""
  local n = #typed
  local letters = typed:match("^[a-z]+$") ~= nil
  local mid = (env.engine.context.caret_pos or n) < n
  if n <= 3 then
    for cand in input:iter() do yield(cand) end
    return
  end
  local segs0 = env.engine.context.composition:toSegmentation():get_segments()
  local has_sel0 = #segs0 > 1
  for _, sg in ipairs(segs0) do
    local st = tostring(sg.status)
    if st == "kSelected" or st == "kConfirmed" then has_sel0 = true end
  end
  local kept = {}
  for cand in input:iter() do
    local text = cand.text or ""
    local code = (cand.preedit or ""):gsub("%s+", "")
    local nchar = utf8.len(text) or 0
    local pstart = cand._start or 0
    local span = (cand._end or 0) - pstart
    if code == "" and span > 0 then
      -- Phrase 候选没有 preedit，用 span 对应的输入码补上
      code = typed:sub(pstart + 1, pstart + span):gsub("%s+", "")
    end
    if n == 6 and letters and not has_sel0 and nchar == 1 and span >= 3 and span < n then
      -- 6码造词：单字候选的形码 span 改挂 2 码双拼 span（原位保留，排名不变）
      -- 关键：候选的 preedit 必须同步改短，否则 preedit(vhw)+剩余(wulq) 拼成 "vhw wulq"（多一个 w）！
      -- 注意 cand.preedit 只读（赋值被静默忽略）。ShadowCandidate 也没有 preedit 参数
      -- （第5参是 inherit_comment bool）→ 用 Candidate() 新建 SimpleCandidate 才能设 preedit。
      local newpre = typed:sub(pstart + 1, pstart + 2)
      if (cand.preedit or "") == newpre then
        cand._end = pstart + 2
      else
        local sc = Candidate(cand.type, pstart, pstart + 2, cand.text, cand.comment)
        sc.preedit = newpre
        cand = sc
      end
      span = 2
      code = newpre
    end
    local drop = false
    if n == 4 and letters and not mid then
      -- 4 码：只留双拼双字词 + 单字（2码或完整4码单字），不要 双拼+简拼混合 的多字词（词内科/警察学校…）
      local ok4 = (nchar == 2 and span == 4) or (nchar == 1 and (span == 2 or span == n))
      if has_sel0 and nchar == 1 and span >= 3 then ok4 = true end
      if not ok4 and code ~= "" and is_initial_code(text, code) then ok4 = true end  -- 纯简拼（如 中华武术/市场经济）放行
      if tostring(cand.type) == "pinned" or tostring(cand.type) == "user_phrase" then ok4 = true end  -- 置顶词/自造词放行
      if nchar == 0 or not ok4 then drop = true end
    elseif n > 4 and letters and not mid then
      -- 四码以上：只留纯双拼候选 —— 码长必须等于 2 × 字数（全声母、形码、单声母字/句都不要）
      local oklen = (span == 2 * nchar) or (nchar >= 4 and span == 2 * nchar - 1)
      if has_sel0 and nchar == 1 and span >= 3 then oklen = true end  -- 造词中允许单字加形码
      if nchar == 0 or not oklen then
        drop = true
      end
      if not drop and code ~= "" and is_initial_code(text, code) then
        drop = true  -- 单声母词语（兜底）
      end
    end
    if not drop then kept[#kept + 1] = cand end
  end
  if #kept > 0 then
    -- 造词中（已有已选缓冲字）：把单字候选提到最前，方便直接选下一字。
    -- 2026-12-22：提前的条件从「span==2」改为「完整覆盖当前活动段的已敲编码」。
    -- 原因：选崔后接着补形码，活动段是 uud（敲了 d）或 uudu（敲了 du）。输入 uudu 时
    -- Rime 的候选表里除了 span=4 的 淑(uudu) 以外，还有一批只挂 "uu" 的 span=2 候选
    -- （淑 也在其中，是前缀码的旧候选）。按旧条件它们被提到最前；选中 span=2 的 淑
    -- 只吃掉 uu，剩下的 du 留在 qi 前面 → 崔淑du‸qi│1 都 …（造词卡住）。
    -- 用活动段长度 alen 代替 2：uu→2（和原来完全一样）、uud→3、uudu→4。
    local has_sel = false
    local segs = env.engine.context.composition:toSegmentation():get_segments()
    if #segs > 1 then has_sel = true end
    for _, sg in ipairs(segs) do
      local st = tostring(sg.status)
      if st == "kSelected" or st == "kConfirmed" then has_sel = true end
    end
    if has_sel and n > 4 and letters then
      local asg = env.engine.context.composition:back()
      local alen, astart = 0, -1
      if asg and asg._start ~= nil then
        alen = (asg._end or asg._start) - asg._start
        astart = asg._start
      end
      if alen <= 0 then alen, astart = 2, nil end
      local front, rest = {}, {}
      for _, c in ipairs(kept) do
        local tx = c.text or ""
        local nch = utf8.len(tx) or 0
        local sp = (c._end or 0) - (c._start or 0)
        local full = sp == alen and (astart == nil or (c._start or 0) == astart)
        if nch == 1 and full then front[#front + 1] = c else rest[#rest + 1] = c end
      end
      for _, c in ipairs(front) do yield(c) end
      for _, c in ipairs(rest) do yield(c) end
    else
      for _, c in ipairs(kept) do yield(c) end
    end
  elseif letters then
    fallback(typed, env)
  end
end


local select_conn = nil
local function init(env)
  select_conn = env.engine.context.select_notifier:connect(function(ctx)
    local input = ctx.input or ""
    local n = #input
    if n <= 4 then return end
    local segs = ctx.composition:toSegmentation():get_segments()
    if #segs < 2 then return end
    local last = segs[#segs]
    local st = tostring(last.status)
    if st == "kSelected" or st == "kConfirmed" then return end
    if ctx.caret_pos ~= n then return end
    local seltext = nil
    for i = #segs, 1, -1 do
      if tostring(segs[i].status) == "kSelected" then
        local c = segs[i]:get_selected_candidate()
        if c then seltext = c.text end
        break
      end
    end
    if not seltext or (utf8.len(seltext) or 0) ~= 1 then return end
    local stpos = last._start or last.start or 0
    local np = stpos + 2
    if np < n then ctx.caret_pos = np end
  end)
end

return { init = init, func = filter }
