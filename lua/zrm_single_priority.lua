-- 短码候选排布（2~4 码；1 码仍由 zrm_one_code 固定一级简码在首位）：
--   自造词（最多前 3 个） → 全部单字 → 普通词语（以及第 4 个起的自造词）。
-- 3、4 码尤其如此：普通词典词不能再挤在单字前面；自造词优先展示。
-- 调频优先(freq_first)时保持原有顺序，不改用户的调频习惯。
local function single_char(t)
  local n = utf8.len(t)
  if n then return n == 1 end
  return #t <= 3
end

local function selfmade(cand)
  local ty = tostring(cand.type or "")
  if ty == "user_phrase" or ty == "pinned" then return true end
  local cm = cand.comment or ""
  -- 用户词典自动记忆的词候选注释含“☯”。
  return cm:find("\226\152\175", 1, true) ~= nil
end

local function filter(input, env)
  local ctx = env.engine.context
  local typed = ctx.input or ""
  local n = #typed
  if ctx:get_option("freq_first") or n < 2 or n > 4 then
    for cand in input:iter() do yield(cand) end
    return
  end

  local singles, words = {}, {}
  for cand in input:iter() do
    if single_char(cand.text or "") then
      singles[#singles + 1] = cand
    else
      words[#words + 1] = cand
    end
  end

  -- 单字之前只放自造词（user_phrase / 置顶 / 记忆词），最多 3 个。
  -- 普通词典词、以及第 4 个起的自造词，都排到所有单字之后。
  local top, taken = {}, {}
  for _, c in ipairs(words) do
    if #top >= 3 then break end
    if selfmade(c) then
      top[#top + 1] = c
      taken[c] = true
    end
  end
  local rest_words = {}
  for _, c in ipairs(words) do
    if not taken[c] then rest_words[#rest_words + 1] = c end
  end

  for _, c in ipairs(top) do yield(c) end
  for _, c in ipairs(singles) do yield(c) end
  for _, c in ipairs(rest_words) do yield(c) end
end

return filter
