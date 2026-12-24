-- 单引号后的首/末辅助码截获器（位于 speller 之前）。
--   普通输入/无引号不干预；先让 Rime 原生把 ' 放进 ctx.input（speller alphabet 已含 '）。
--   随后第1、2个字母只更新 aux_suffix 并刷新候选，不进入 ctx.input；
--   BackSpace 逐位删除辅助码；输满两位后再按第三个字母，就提交当前筛选出的首词，
--   清空辅助码状态并把这一字母交回 speller，成为后续新词的第一个编码。
local state = require("zrm_word_shape_state")
local kAccepted, kNoop = 1, 2

local function reset()
  state.active, state.base, state.suffix = false, "", ""
end

local function processor(key_event, env)
  if key_event:release() or key_event:ctrl() or key_event:alt() then return kNoop end
  local ctx = env.engine.context
  local input = ctx.input or ""
  local repr = key_event:repr()
  if not state.active then
    -- 首次在“词码'”后输入辅助码：接管这一个字母。
    if string.match(input, "^[a-z][a-z]+'$") and #repr == 1 and repr >= "a" and repr <= "z" then
      state.active, state.base, state.suffix = true, input:sub(1, -2), repr
      ctx:refresh_non_confirmed_composition()
      return kAccepted
    end
    return kNoop
  end
  -- 状态只属于仍处于“同一词码'”的组字；提交/Esc/焦点变化后自动失效。
  if input ~= state.base .. "'" then
    reset()
    return kNoop
  end
  if repr == "Escape" then
    reset()
    return kNoop
  end
  if repr == "BackSpace" then
    if #state.suffix > 0 then
      state.suffix = state.suffix:sub(1, -2)
      ctx:refresh_non_confirmed_composition()
      return kAccepted
    end
    reset()
    return kNoop
  end
  if #repr == 1 and repr >= "a" and repr <= "z" then
    if #state.suffix < 2 then
      state.suffix = state.suffix .. repr
      ctx:refresh_non_confirmed_composition()
      return kAccepted
    end
    -- 已输满两个辅助码；第三字母表示下一词编码。先提交已选首词，再放行本键。
    local cand = ctx:get_selected_candidate()
    if cand then
      env.engine:commit_text(cand.text)
      ctx:clear()
      reset()
      return kNoop
    end
    reset()
  end
  return kNoop
end

return { func = processor }
