-- 一级简码（26 个高频字，取自《自然码输入练习》一、简码字练习）
-- a啊 b不 c次 d的 e二 f非 g个 h和 i出 j及 k可 l了 m没 n你 o哦
-- p片 q七 r人 s三 t他 u是 v着 w我 x小 y一 z在
-- 字典已把这 26 行的权重置为 9000000；这里再做一次兜底排序，
-- 防止用户词典调频/其他候选插队把简码字挤下去。
local JIANMA = {
  a = "啊", b = "不", c = "次", d = "的", e = "二", f = "非", g = "个",
  h = "和", i = "出", j = "及", k = "可", l = "了", m = "没", n = "你",
  o = "哦", p = "片", q = "七", r = "人", s = "三", t = "他", u = "是",
  v = "着", w = "我", x = "小", y = "一", z = "在",
}

-- 1 码：简码字固定第一；其余单字、词/短语按原顺序跟随。
local function filter(input, env)
  local typed = env.engine.context.input
  if #typed ~= 1 then
    for cand in input:iter() do yield(cand) end
    return
  end
  local top = JIANMA[typed]
  local singles, rest, first = {}, {}, nil
  for cand in input:iter() do
    local t = cand.text or ""
    local len = utf8 and utf8.len(t) or #t
    if len == 1 then
      if top and t == top and not first then
        first = cand
      else
        table.insert(singles, cand)
      end
    else
      table.insert(rest, cand)
    end
  end
  if first then yield(first) end
  for _, c in ipairs(singles) do yield(c) end
  for _, c in ipairs(rest) do yield(c) end
end
return filter
