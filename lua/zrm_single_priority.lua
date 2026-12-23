-- 短码候选排布（2~4 码；1 码仍由 zrm_one_code 固定一级简码在首位）：
--   前 3 个词候选（自造词优先，名额不足用匹配的词典词补足） → 全部单字 → 其余词语。
-- 这样 3、4 码仍然先显示整码匹配的词语，不会只剩单字；词语最多占前 3 个名额，
-- 之后一定能看到单字，单字以后继续显示其余词语。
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

  -- 前 3 个词候选：先取自造词（user_phrase / 置顶 / 记忆词），不够 3 个用普通词补足。
  local top, taken = {}, {}
  for pass = 1, 2 do
    for _, c in ipairs(words) do
      if #top >= 3 then break end
      local is_made = selfmade(c)
      if not taken[c] and ((pass == 1 and is_made) or (pass == 2 and not is_made)) then
        top[#top + 1] = c
        taken[c] = true
      end
    end
    if #top >= 3 then break end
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
