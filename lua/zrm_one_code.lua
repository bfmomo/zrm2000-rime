-- 1 码：不再限制候选条数；单字排在最前，词/短语跟在后面。
local function filter(input, env)
  local typed = env.engine.context.input
  if #typed ~= 1 then
    for cand in input:iter() do yield(cand) end
    return
  end
  local singles, rest = {}, {}
  for cand in input:iter() do
    local t = cand.text or ""
    local len = utf8 and utf8.len(t) or #t
    if len == 1 then
      table.insert(singles, cand)
    else
      table.insert(rest, cand)
    end
  end
  for _, c in ipairs(singles) do yield(c) end
  for _, c in ipairs(rest) do yield(c) end
end
return filter
