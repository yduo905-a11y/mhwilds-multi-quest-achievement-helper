--[[
=====================================================================
 Monster Hunter Wilds — 多人任务成就助手 (Multi-Quest Achievement Helper)
 目标成就：「Hunters United Forever」（通过多人游戏完成 100 个任务）
 版本：1.0    日期：2026-12-19
 依赖：REFramework（Nexus mods 683）

 原理：
   不修改存档文件、不校验和、不碰字节。
   直接调用游戏自己的接口：
     app.savedata.cHunterProfileParam :: getCount(app.HunterProfileDef.COUNT_TYPE) -> Int32
     app.savedata.cHunterProfileParam :: addCount(app.HunterProfileDef.COUNT_TYPE) -> Void (+1)
   COUNT_TYPE 下标：
     0 VETERAN_HUNT                老练猎人
     1 GUEST_SOS_QUEST_CLEAR       参加救援次数   ← 会被补到 99
     2 MULTI_QUEST_CLEAR           多人任务完成   ← 会被补到 99
     3 FOLLOW / 4 OTOMO_ACCOMPANY / 5 CIRCLE / 6 FISHING / 7 GRILL / 8 CAMPFIRE_COOKING
     9 RIDE / 10 STEALTH / 11 WEAK_ATTACK / 12 TENT_CUSTOMIZE / 13 LOOK_GOLD_CROWN
     14 SEIKRET_CUSTOMIZE / 15 SUPPORT_CAT_LEADER / 16 MORIVER_GRILL / 17 ACTIVITY_BOARD
     18 ONLINE_LOBBY / 19 BOWLING_CLEAR / 20 BOWLING_S_CLEAR / 21 MAX

 用法：
   1. 装好 REFramework，把本文件丢进 reframework\autorun\
   2. 进游戏读档，打开 REFramework 菜单 → Script Generated UI → 「多人与救援计数助手」
   3. 点「② 一键补到 99」→ 去打一场联机任务 → 成就弹出 → 记得在游戏里存档

 注意：
   * 该接口只有 +1，没有减法：补过头只能靠存档备份回滚（请先自己备份 win64_save）
   * 成就不是计数器一到就弹，而是在任务结算/回标题/存档等事件里判定，所以补完必须再打一场
=====================================================================
]]

local VERSION = "1.0"

local NAMES = {
    [0]  = "VETERAN_HUNT 老练猎人",
    [1]  = "GUEST_SOS_QUEST_CLEAR 参加救援 ★",
    [2]  = "MULTI_QUEST_CLEAR 多人任务完成 ★",
    [3]  = "FOLLOW 关注",
    [4]  = "OTOMO_ACCOMPANY_QUEST_CLEAR 随从同行",
    [5]  = "CIRCLE 连结",
    [6]  = "FISHING 钓鱼",
    [7]  = "GRILL 烤肉",
    [8]  = "CAMPFIRE_COOKING 营地料理",
    [9]  = "RIDE 骑乘",
    [10] = "STEALTH 潜行",
    [11] = "WEAK_ATTACK 弱点攻击",
    [12] = "TENT_CUSTOMIZE 帐篷自定义",
    [13] = "LOOK_GOLD_CROWN 大小金外观",
    [14] = "SEIKRET_CUSTOMIZE 疾影驯化",
    [15] = "SUPPORT_CAT_LEADER 支援队队长",
    [16] = "MORIVER_GRILL 火炉烤肉",
    [17] = "ACTIVITY_BOARD 活动板",
    [18] = "ONLINE_LOBBY 在线集会",
    [19] = "BOWLING_CLEAR 保龄球",
    [20] = "BOWLING_S_CLEAR 保龄球S",
    [21] = "MAX",
}

local TARGET = 99          -- 补到多少（99 = 自己再打一场刚好凑满 100）
local TARGETS = { 1, 2 }   -- 要补的下标：参加救援 + 多人任务完成

local function ok(f, ...)
    local o, r = pcall(f, ...)
    if o then return r, nil end
    return nil, tostring(r)
end

-- 拿当前槽位的猎人资料对象
local function get_hp()
    local sdm = ok(function() return sdk.get_managed_singleton("app.SaveDataManager") end)
    if not sdm then return nil, "拿不到 SaveDataManager（还没进档？）" end
    local data = ok(function() return sdm:get_field("_UserSaveData"):get_field("_Data") end)
    if not data then return nil, "取不到 _UserSaveData._Data" end
    local slot = ok(function() return data[0] end) or ok(function() return data[1] end)
    if not slot then return nil, "取不到存档槽位" end
    local hp = ok(function() return slot:get_field("_HunterProfile") end)
    if not hp then return nil, "取不到 _HunterProfile" end
    return hp
end

local lines, status = {}, "就绪 v" .. VERSION

local function read_all()
    lines = {}
    local hp, err = get_hp()
    if not hp then return "❌ " .. tostring(err) end
    local rows = {}
    for i = 0, 21 do
        local v, e = ok(function() return hp:call("getCount", i) end)
        rows[#rows + 1] = { idx = i, name = NAMES[i] or "?", val = v, err = e }
        if v ~= nil then
            lines[#lines + 1] = "[" .. i .. "] " .. (NAMES[i] or "?") .. " = " .. tostring(v)
        else
            lines[#lines + 1] = "[" .. i .. "] " .. (NAMES[i] or "?") .. " = 读不到"
        end
    end
    ok(function() json.dump_file("achieve_helper_counts.json", { rows = rows, version = VERSION }) end)
    return "✅ 已读取，见下方列表"
end

local function bump_one(hp, idx, target, acc)
    local cur = ok(function() return hp:call("getCount", idx) end)
    if cur == nil then
        acc[#acc + 1] = "[" .. idx .. "] 读不到，跳过"
        return
    end
    local n = tonumber(cur) or 0
    if n >= target then
        acc[#acc + 1] = "[" .. idx .. "] 已经是 " .. n .. "，不用加"
        return
    end
    local done, fail = 0, 0
    for _ = 1, (target - n) do
        local r = ok(function() return hp:call("addCount", idx) end)
        if r == nil then fail = fail + 1 else done = done + 1 end
        if fail >= 3 then break end
    end
    local after = ok(function() return hp:call("getCount", idx) end)
    acc[#acc + 1] = "[" .. idx .. "] " .. n .. " -> " .. tostring(after) ..
        "（成功 " .. done .. " 次 / 失败 " .. fail .. " 次）"
end

local function bump_all()
    local hp, err = get_hp()
    if not hp then return "❌ " .. tostring(err) end
    local acc = {}
    for i = 1, #TARGETS do bump_one(hp, TARGETS[i], TARGET, acc) end
    acc[#acc + 1] = "→ 现在去打一场联机任务，成就就会判定"
    return table.concat(acc, "\n")
end

-- 每个控件单独 pcall：某个控件在当前 REF 版本上不支持也不会炸整个面板
local function ui(fn)
    local o, e = pcall(fn)
    if not o then
        status = "❌ " .. tostring(e)
        ok(function() json.dump_file("achieve_helper_error.json", { err = tostring(e), version = VERSION }) end)
    end
end

re.on_draw_ui(function()
    ui(function() imgui.text("=== 多人与救援计数助手 v" .. VERSION .. " ===") end)
    ui(function() imgui.text("状态：" .. status) end)
    ui(function()
        if imgui.button("① 读取当前数值") then
            local o, r = pcall(read_all)
            status = o and tostring(r) or ("❌ " .. tostring(r))
        end
    end)
    ui(function()
        if imgui.button("② 一键补到 " .. TARGET .. "（多人任务 + 参加救援）") then
            local o, r = pcall(bump_all)
            status = o and tostring(r) or ("❌ " .. tostring(r))
        end
    end)
    ui(function() imgui.text("提示：补完要去打一场联机任务，成就才判定；打完记得存档") end)
    ui(function() imgui.text("---------------- 读数 ----------------") end)
    for i = 1, #lines do
        local s = lines[i]
        ui(function() imgui.text(s) end)
    end
end)