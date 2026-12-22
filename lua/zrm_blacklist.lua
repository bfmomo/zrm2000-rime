-- 动态删词：屏蔽表 %APPDATA%\Rime\zrm_blacklist.txt
-- 每行「输入码<TAB>候选词」，由 WeaselServer 在 Shift+Delete 时写入（用户词典删不掉时）
local cache = { size = -1, set = {} }

local function blacklist_path()
  local appdata = os.getenv("APPDATA")
  if not appdata or appdata == "" then return nil end
  return appdata .. "\\Rime\\zrm_blacklist.txt"
end

local function load_set(p)
  local set = {}
  local f = io.open(p, "r")
  if f then
    for line in f:lines() do
      local code, word = line:match("^([^\t]+)\t(.+)$")
      if code and word then set[code .. "\t" .. word] = true end
    end
    f:close()
  end
  return set
end

local function filter(input, env)
  local ctx = env.engine.context
  local p = blacklist_path()
  if p then
    local f = io.open(p, "r")
    if f then
      local size = f:seek("end") or 0
      f:close()
      if size ~= cache.size then
        cache.size = size
        cache.set = load_set(p)
      end
    end
  end
  local code = ctx.input or ""
  for cand in input:iter() do
    local text = cand.text or ""
    -- 精确行只屏蔽“该码下的该词”；* 行是删词时写的“全码屏蔽”：同一个词
    -- 不管从双拼全码、三声母 sanzi 还是别码出来都过滤（删一个词删全）。
    if not cache.set[code .. "\t" .. text] and not cache.set["*\t" .. text] then
      yield(cand)
    end
  end
end
return filter
