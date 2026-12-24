-- 词语首末辅助码（2026-12-24）。单引号 ' 不再快选第三候选，改为辅助码标识符。
--   打完整词语编码后按 '：显示该码下的词语，并提示首末辅助码（词语首字、末字
--   主形码的首字母，沿用旧版 zrm_word_shape 的 char_shape 口径）。
--   code'      → 全部候选词语，注释显示两位首末辅助码
--   code'X     → 只留首字辅助码为 X 的词语，注释显示尚缺的末字辅助码
--   code'XY    → 首字=X、末字=Y 的精确词语。
--   code'XY... → 前两位仍按辅助码处理；再按第三个字母时由 word_shape_processor
--               把已选定的首词上屏、清空状态，这第三个字母起作为下一个新词编码继续输入。
-- 只处理真实的词（2字及以上、非 sentence），不吃单字、标点或普通无引号输入。
local shape = require("zrm_shape")
local abbrev = require("zrm_abbrev")
local state = require("zrm_word_shape_state")
local char_shape = {}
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

local function aux2(text)
  local cs = chars_of(text)
  if #cs < 2 then return nil end
  local a = char_shape[cs[1]]
  local b = char_shape[cs[#cs]]
  if not a or not b then return nil end
  return a:sub(1, 1) .. b:sub(1, 1)
end

local function append_comment(cand, rest)
  local cm = cand.comment or ""
  if rest == "" then return cm end
  return (cm ~= "" and (cm .. " ") or "") .. rest
end

local function filter(input, env)
  local ctx = env.engine.context
  local typed = ctx.input or ""
  local base = typed:match("^([a-z][a-z]+)'$")
  if not base then
    for cand in input:iter() do yield(cand) end
    return
  end
  -- 辅助码字母不进入 ctx.input（避免 Rime 只给已学用户词），由 processor 维护。
  local suffix = ""
  if state.active and state.base == base then
    suffix = state.suffix or ""
  elseif state.active then
    state.active, state.base, state.suffix = false, "", ""
  end
  local want = suffix:lower()
  local prefix_end = #typed
  local low_kept = 0
  for cand in input:iter() do
    local ty = tostring(cand.type)
    local text = cand.text or ""
    local nchar = utf8.len(text) or 0
    local sh = (ty ~= "sentence" and ty ~= "settings" and nchar >= 2) and aux2(text) or nil
    -- 只接受覆盖“词码 + 单引号”的整词，不要把前缀 residue 或跨段整句混进来。
    if sh and (cand._end or -1) == prefix_end and (cand._start or 0) == 0
       and (want == "" or sh:sub(1, #want) == want) then
      local keep = true
      if abbrev.is_low_frequency(text, base, cand.quality) then
        if low_kept >= 2 then keep = false else low_kept = low_kept + 1 end
      end
      if keep then
        local rest = sh:sub(#want + 1)
        local cc = Candidate(ty, 0, #typed, text, append_comment(cand, rest))
        cc.quality = cand.quality or 0
        cc.preedit = typed .. suffix
        yield(cc)
      end
    end
  end
end

return filter
