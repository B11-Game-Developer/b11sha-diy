local fuqing = fk.CreateSkill{ name = "b11_fuqing" }
local sichen = fk.CreateSkill{ name = "b11_sichen", tags = { Skill.Compulsory } }
local growth = "@b11_fuqing"

fuqing:addEffect(fk.Damaged, {
  anim_type = "drawcard",
  trigger_times = function(self, event, target, player, data)
    return data.damage
  end,
  can_trigger = function(self, event, target, player)
    return target == player and player:hasSkill(fuqing.name)
      and player:usedSkillTimes(fuqing.name, Player.HistoryTurn) < 3
  end,
  on_cost = function(self, event, target, player)
    local n = player:getMark(growth) + 2
    local choice = player.room:askToChoice(player, {
      skill_name = fuqing.name,
      choices = { "b11_fuqing_draw" .. n, "b11_fuqing_grow" },
      cancelable = true,
    })
    if not choice or choice == "Cancel" then return false end
    event:setCostData(self, { num = choice == "b11_fuqing_grow" and 1 or n })
    return true
  end,
  on_use = function(self, event, target, player)
    local n = event:getCostData(self).num
    if n == 1 and player:getMark(growth) < 3 then
      player.room:addPlayerMark(player, growth, 1)
    end
    player:drawCards(n, fuqing.name)
  end,
})

-- 只有替代摸牌阶段是可选的。判定摸牌和雷电减伤均为锁定效果。
sichen:addEffect(fk.EventPhaseStart, {
  can_trigger = function(self, event, target, player, data)
    return target == player and player:hasSkill(sichen.name)
      and player.phase == Player.Draw and not data.phase_end
  end,
  on_cost = function(self, event, target, player)
    return player.room:askToSkillInvoke(player, { skill_name = sichen.name, prompt = "#b11_sichen-start" })
  end,
  on_use = function(self, event, target, player, data)
    data.phase_end = true
    local room = player.room
    for i = 1, 4 do
      -- 与标准闪电共用判定原因，不向判定区放置或传递实体牌。
      local judge = { who = player, reason = "lightning", pattern = ".|2~9|spade" }
      room:judge(judge)
      if player.dead then break end
      if judge:matchPattern() then
        local hurt = room:damage{
          to = player, damage = 3, damageType = fk.ThunderDamage, skillName = sichen.name,
        }
        if hurt or player.dead then break end
      end
      if i == 4 or not player:hasSkill(sichen.name) or not room:askToSkillInvoke(player, {
        skill_name = sichen.name, prompt = "#b11_sichen-again",
      }) then break end
    end
  end,
})

sichen:addEffect(fk.FinishJudge, {
  can_trigger = function(self, event, target, player, data)
    return target == player and player:hasSkill(sichen.name) and data.reason == "lightning"
  end,
  on_cost = Util.TrueFunc,
  on_use = function(self, event, target, player)
    player:drawCards(1, sichen.name)
  end,
})

sichen:addEffect(fk.DamageInflicted, {
  can_trigger = function(self, event, target, player, data)
    return target == player and player:hasSkill(sichen.name) and data.damageType == fk.ThunderDamage
  end,
  on_cost = Util.TrueFunc,
  on_use = function(self, event, target, player, data)
    data:changeDamage(-1)
  end,
})

Fk:loadTranslationTable{
  [fuqing.name] = "浮倾",
  [":" .. fuqing.name] = "每回合限3次，你受到一点伤害时可以选择一项：1.摸x+2张牌。2.摸1张牌。（x为你本局游戏选择2的次数且最多为3）",
  [growth] = "浮倾",
  ["b11_fuqing_draw2"] = "1. 摸2张牌",
  ["b11_fuqing_draw3"] = "1. 摸3张牌",
  ["b11_fuqing_draw4"] = "1. 摸4张牌",
  ["b11_fuqing_draw5"] = "1. 摸5张牌",
  ["b11_fuqing_grow"] = "2. 摸1张牌",
  [sichen.name] = "司辰",
  [":" .. sichen.name] = "你可以放弃摸牌阶段并进行一次“闪电”判定。若未因此受到伤害，你可重复此流程。（至多进行四次判定）。锁定技，你受到的雷电伤害-1。锁定技，每次判定“闪电”后均能摸1张牌。",
  ["#b11_sichen-start"] = "司辰：是否放弃摸牌阶段并进行一次“闪电”判定？",
  ["#b11_sichen-again"] = "司辰：是否再进行一次“闪电”判定？",
}

return { fuqing, sichen }
