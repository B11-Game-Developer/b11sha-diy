local extension = Package:new("b11sha-diy")
local root = "packages.b11sha-diy.pkg."
extension:loadSkillSkels(require(root .. "skills.yutianyu"))
require(root .. "generals.yutianyu")(extension)
extension:loadSkillSkels(require(root .. "skills.wangsiyuan"))
require(root .. "generals.wangsiyuan")(extension)
return extension
