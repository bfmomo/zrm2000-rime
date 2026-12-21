-- 三字自造词 → 三声母简码（2026-12-20）
-- 用户在 6 码（三字全双拼）下选的 3 字词，记下它的三声母；之后打
-- 三个声母（如 cuq → 崔淑其）就能出候选。数据存 user_data_dir/zrm_sanzi_initials.txt。
local pinyin = require("zrm_pinyin")

local store = {}          -- code -> { [text] = true }
local path = nil
local commit_conn = nil

local function chars3(text)
  local t = {}
  for _, c in utf8.codes(text) do t[#t + 1] = utf8.char(c) end
  if #t ~= 3 then return nil end
  for _, ch in ipairs(t) do
    local cp = utf8.codepoint(ch)
    if cp < 0x4e00 or cp > 0x9fff then return nil end
  end
  return t
end

local function initials_of(text)
  local cs = chars3(text)
  if not cs then return nil end
  local out = {}
  for _, ch in ipairs(cs) do
    local py = pinyin[ch]
    if not py or #py < 2 then return nil end
    out[#out + 1] = py:sub(1, 1)
  end
  return table.concat(out)
end

local function add(code, text)
  if not code or not text then return end
  store[code] = store[code] or {}
  store[code][text] = true
end

local function load()
  local f = io.open(path, "r")
  if not f then return end
  for line in f:lines() do
    local code, text = line:match("^(%l+)\t(.+)$")
    if code and text then add(code, text) end
  end
  f:close()
end

local function save()
  local keys = {}
  for code in pairs(store) do keys[#keys + 1] = code end
  table.sort(keys)
  local f = io.open(path, "w")
  if not f then return end
  for _, code in ipairs(keys) do
    local texts = {}
    for text in pairs(store[code]) do texts[#texts + 1] = text end
    table.sort(texts)
    for _, text in ipairs(texts) do
      f:write(code .. "\t" .. text .. "\n")
    end
  end
  f:close()
end

local function init(env)
  path = rime_api.get_user_data_dir() .. "/zrm_sanzi_initials.txt"
  load()
  commit_conn = env.engine.context.commit_notifier:connect(function(ctx)
    local text = ctx:get_commit_text() or ""
    if chars3(text) then
      local code = initials_of(text)
      if code then add(code, text); save() end
    end
  end)
end

local function fini(env)
  if commit_conn then commit_conn:disconnect(); commit_conn = nil end
end

local function func(input, seg, env)
  if #input ~= 3 then return end
  local bag = store[input]
  if not bag then return end
  for text in pairs(bag) do
    local cc = Candidate("user_phrase", seg.start, seg._end, text, "")
    cc.quality = math.huge
    yield(cc)
  end
end

return { init = init, fini = fini, func = func }
