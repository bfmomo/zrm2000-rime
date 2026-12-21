-- 词语形码：按「码长分层」显示/定位（2026-12-18）。
--   两字词：4 码全双拼 + 首末主形（5 码只取首形，6 码取首末形）。
--   四字词：4 码全声母 + 首末主形（5 码只取首形，6 码取首末形）。
--   三字词：6 码全双拼，不再叠形码（7/8 码已改归四字全双拼）。
--   七码以上：全双拼，奇数长度末字为声母；不出形码。
--   打满形码且命中字典词时，精确匹配排最前、自造词沉底；
--   若没有精确匹配（含造词场景），自造词保持原位，不会被藏到末尾。
local shape = require("zrm_shape")
local char_shape = {}
-- 按码排序遍历，避免 pairs() 的随机顺序在同一个字有多个形码时选到容错码，
-- 让“首末形码”精确匹配的判定不稳定（2026-12-15：加入 grammar 后暴露）。
local shape_codes = {}
for code in pairs(shape) do shape_codes[#shape_codes + 1] = code end
table.sort(shape_codes)
for _, code in ipairs(shape_codes) do
  for _, ch in ipairs(shape[code]) do
    if char_shape[ch] == nil then char_shape[ch] = code end
  end
end

local function chars_of(s)
  local t = {}
  for _, c in utf8.codes(s) do t[#t + 1] = utf8.char(c) end
  return t
end

local function shape2(text)
  local cs = chars_of(text)
  if #cs < 2 then return nil end
  local a = char_shape[cs[1]]
  local b = char_shape[cs[#cs]]
  if not a or not b then return nil end
  return a:sub(1, 1) .. b:sub(1, 1)
end

-- 只有两字词和四字词的 4 码码位接「首末主形」；三字词不猜形码。
local function shape_base(text)
  local cnt = utf8.len(text) or 0
  if cnt == 2 or cnt == 4 then return 4 end
  return nil
end

local function emit(cand, rest)
  local cm = cand.comment or ""
  local newcm = cm
  if rest and rest ~= "" then
    newcm = (cm ~= "" and (cm .. " ") or "") .. rest
  end
  yield(ShadowCandidate(cand, cand.type, cand.text, newcm, cand.preedit))
end

local function filter(input, env)
  local ctx = env.engine.context
  local typed = ctx.input
  local n = #typed
  if n < 4 or ctx:get_option("shape_mode") then
    for cand in input:iter() do yield(cand) end
    return
  end
  local items = {}
  for cand in input:iter() do
    local text = cand.text or ""
    local base = shape_base(text)
    local sh = base and shape2(text)
    local kind = "rest"
    local rest = nil
    if sh and n == base then
      rest = sh
    elseif sh and n > base then
      local shaped = typed:sub(base + 1)
      if sh:sub(1, #shaped) == shaped then
        kind = "exact"
        rest = sh:sub(#shaped + 1)
      end
    end
    if kind == "rest" and cand.type == "user_phrase" and n >= 5 then
      kind = "user"
    end
    table.insert(items, { cand = cand, kind = kind, rest = rest })
  end
  local has_exact = false
  for _, it in ipairs(items) do
    if it.kind == "exact" then has_exact = true break end
  end
  for _, it in ipairs(items) do
    if it.kind == "exact" then emit(it.cand, it.rest) end
  end
  for _, it in ipairs(items) do
    if it.kind == "rest" then
      if it.rest then emit(it.cand, it.rest) else yield(it.cand) end
    end
  end
  for _, it in ipairs(items) do
    if it.kind == "user" then
      if has_exact then yield(it.cand) else emit(it.cand, it.rest) end
    end
  end
end
return filter
