-- B11.001
Fk:loadTranslationTable{
  ["b11__yutianyu"] = "于天雨",
  ["#b11__yutianyu"] = "身先士卒",
  ["designer:b11__yutianyu"] = "WT.camellia",
}

return function(extension)
  General:new(extension, "b11__yutianyu", "god", 1, 6, General.Female):addSkills{
    "b11_nianqing", "b11_shangfen", "b11_jiezhi", "b11_jienong",
  }
end
