local young = fk.CreateSkill{ name = "b11_nianqing", tags = { Skill.Compulsory } }
local rank = fk.CreateSkill{ name = "b11_shangfen" }
local restraint = fk.CreateSkill{ name = "b11_jiezhi" }
local quit = fk.CreateSkill{ name = "b11_jienong", tags = { Skill.Compulsory } }
local farm = "@b11_nong"
local started = "b11_play_started"
local used = "b11_rank_used-turn"
local targeted = "b11_other_target-turn"
local pending = "b11_slash_pending"
local unlimited = "b11_slash-turn"

local function rankBonus(p)
  return p:getMark(used) > 0 and p:getMark(targeted) == 0 and p:hasSkill(rank.name)
end

local function protected(self, event, target, p)
  return target == p and p:getMark(started) == 0 and p:hasSkill(young.name)
end

young:addEffect(fk.DamageInflicted, {
  can_trigger = protected,
  on_use = function(self, event, target, p, data)
    data:preventDamage()
  end,
})
young:addEffect(fk.PreHpLost, {
  can_trigger = protected,
  on_use = function(self, event, target, p, data)
    data:preventHpLost()
  end,
})
young:addEffect(fk.EventPhaseStart, {
  can_refresh = function(self, event, target, p)
    return target == p and p.phase == Player.Play and p:getMark(started) == 0 and p:hasSkill(young.name, true)
  end,
  on_refresh = function(self, event, target, p)
    p.room:setPlayerMark(p, started, 1)
  end,
})
young:addEffect("maxcards", {
  correct_func = function(self, p)
    if p:hasSkill(young.name) and not rankBonus(p) then return 1 end
  end,
})

rank:addEffect("active", {
  anim_type = "drawcard",
  card_num = 0,
  target_num = 0,
  can_use = function(self, p)
    return p.phase == Player.Play and p:getMark(farm) <= 3
  end,
  on_use = function(self, room, effect)
    local p = effect.from
    room:setPlayerMark(p, used, 1)
    room:addPlayerMark(p, farm, 1)
    p:drawCards(2, rank.name)
  end,
})

-- 从回合开始记录目标，包括首次发动上分之前使用的牌。
rank:addEffect(fk.CardUsing, {
  can_refresh = function(self, event, target, p, data)
    return target == p and p:hasSkill(rank.name, true) and p:getMark(targeted) == 0
      and table.find(data.tos, function(to) return to ~= p end) ~= nil
  end,
  on_refresh = function(self, event, target, p)
    p.room:setPlayerMark(p, targeted, 1)
  end,
})
rank:addEffect("maxcards", {
  fixed_func = function(self, p)
    if rankBonus(p) then return 7 end
  end,
})
rank:addEffect(fk.TurnEnd, {
  can_refresh = function(self, event, target, p)
    return target == p and rankBonus(p)
  end,
  on_refresh = function(self, event, target, p)
    p.room:setPlayerMark(p, pending, 1)
  end,
  late_refresh = true,
})
rank:addEffect(fk.TurnStart, {
  can_refresh = function(self, event, target, p)
    return target == p and p:getMark(pending) > 0
  end,
  on_refresh = function(self, event, target, p)
    p.room:setPlayerMark(p, pending, 0)
    p.room:setPlayerMark(p, unlimited, 1)
  end,
})
rank:addEffect("targetmod", {
  bypass_times = function(self, p, skill, scope, card)
    return p:getMark(unlimited) > 0 and scope == Player.HistoryPhase and card and card.trueName == "slash"
  end,
})

restraint:addEffect(fk.EventPhaseStart, {
  can_trigger = function(self, event, target, p)
    return target == p and p.phase == Player.Finish and p:hasSkill(restraint.name)
  end,
  on_use = function(self, event, target, p)
    local room = p.room
    local before = p.maxHp
    room:changeMaxHp(p, -1)
    if p.dead or p.maxHp >= before then return end
    room:removePlayerMark(p, farm, 2 * (before - p.maxHp))
    if p:isWounded() then
      room:recover{ who = p, num = 1, recoverBy = p, skillName = restraint.name }
    end
  end,
})

-- 在伤害最终确定时检查，年轻已防止的伤害不会进入此时机。
quit:addEffect(fk.DetermineDamageInflicted, {
  can_trigger = function(self, event, target, p, data)
    return target == p and p:hasSkill(quit.name) and not data.prevented
      and not data.isVirtualDMG and data.damage >= p.hp + p.shield
  end,
  on_use = function(self, event, target, p, data)
    data:preventDamage()
    p.room:addPlayerMark(p, farm, 1)
    if p:getMark(farm) >= 5 then p.room:killPlayer{ who = p } end
  end,
})

Fk:loadTranslationTable{
  [farm] = "农",
  [young.name] = "年轻",
  [":" .. young.name] = "锁定技，你的手牌上限+1，你的第一个出牌阶段开始前，不会受到伤害或流失体力。",
  [rank.name] = "上分",
  [":" .. rank.name] = "出牌阶段，若你的“农”标记数不大于3，你可以获得一个“农”，然后摸两张牌。若你于一回合内发动过此技能且未对其他角色使用牌，则你本回合手牌上限为7且下回合使用“杀”无次数限制。",
  [restraint.name] = "节制",
  [":" .. restraint.name] = "结束阶段，你可以失去一点体力上限，移去两倍数量的“农”并回复一点体力。",
  [quit.name] = "戒农",
  [":" .. quit.name] = "锁定技，当你即将受到令你进入濒死状态的伤害时，你防止此伤害并获得一个“农”，当你拥有5个“农”时，立即死亡。",
}

return { young, rank, restraint, quit }
