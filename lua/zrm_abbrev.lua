-- 低频纯简拼候选识别（2026-12-24）。
-- Rime 词典里的低权重纯声母别名（如 bhvu → 不坏之身/变化之术…，权重1000）
-- 和正常双拼词一起返回；type 都是 table，只能按“读音首码构成完整编码 + 低频”识别。
-- quality = initial_quality + weight × 1e-8。这里把 weight≤2000（约 quality≤1.00002）
-- 视作低价值简拼，交给过滤器限制为每屏最多2个；高频纯声母词/成语不受影响。
local pinyin = require("zrm_pinyin")
local M = {}
local LOW_QUALITY = 1.00002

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

function M.is_initial_code(text, code)
  local n = utf8.len(text)
  if not n or n < 2 then return false end
  local ini, m = initials_of(text)
  if not ini then return false end
  code = code:gsub("%s+", "")
  if code == ini then return true end
  -- 5字及以上“前三末一”的4码简拼
  if n >= 5 and #code == 4 and code == ini:sub(1, 3) .. ini:sub(-1) then
    return true
  end
  return false
end

function M.is_low_frequency(text, code, quality)
  if type(quality) ~= "number" then return false end
  return quality <= LOW_QUALITY and M.is_initial_code(text or "", code or "")
end

-- 2026-12-25 1.5.7：候选条内纯简拼候选的数量上限（按输入码长）。
-- 2 码最多 4 个、3 码最多 3 个、4 码最多 2 个；其它形态返回 nil（沿用旧规则）。
local QUOTA = { [2] = 4, [3] = 3, [4] = 2 }
function M.abbrev_quota(n)
  return QUOTA[n]
end

return M
