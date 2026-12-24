-- 仅第 2 候选显示快选 ;（semicolon->2）。单引号已改为词语辅助码标识符，不再快选第3候选。
local function filter(input, env)
  local i = 0
  for cand in input:iter() do
    i = i + 1
    if i == 2 and cand.type ~= "settings" then
      local key = ";"
      local cm = cand.comment or ""
      local newcm = (cm ~= "" and (cm .. " ") or "") .. key
      yield(ShadowCandidate(cand, cand.type, cand.text, newcm, cand.preedit))
    else
      yield(cand)
    end
  end
end
return filter
