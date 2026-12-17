-- B11.006
Fk:loadTranslationTable{
  ["b11__wangsiyuan"] = "王思远",
  ["#b11__wangsiyuan"] = "智谋绝代",
  ["designer:b11__wangsiyuan"] = "WT.camellia",
}

return function(extension)
  General:new(extension, "b11__wangsiyuan", "qun", 4, 4, General.Male):addSkills{
    "b11_fuqing", "b11_sichen",
  }
end
