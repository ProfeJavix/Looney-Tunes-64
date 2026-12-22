local nps = gNetworkPlayers
local states = gMarioStates
local playerTable = gPlayerSyncTable

--#region Handlers ----------------------------------------------------------------------------------------------------------

LTD_TRIGGERS = {} ---@type LTDTriggerCheck[]

---@param data LTDTriggerCheck
---@return integer
local function addLTDTriggerData(data)
    table.insert(LTD_TRIGGERS, data)
    return #LTD_TRIGGERS
end

local function compareParams(p1, p2)
    if type(p1) == "table" and type(p2) == "table" then
        for key in pairs(p1) do
            if type(p1[key]) == "function" then
                if not p1[key](p1, p2) then
                    return false
                end
            elseif p1[key] ~= p2[key] then
                return false
            end
        end
        return true
    elseif type(p1) == "function" then
        return p1(p1, p2)
    else
        return p1 == p2
    end
end

LTD_LEVEL_ENTRY = addLTDTriggerData({
    hook = HOOK_ON_LEVEL_INIT,
    checkFunc = function ()

        local ignoreLevels = {
            [LEVEL_BOWSER_1] = true,
            [LEVEL_BOWSER_2] = true,
            [LEVEL_BOWSER_3] = true,
            [LEVEL_ENDING] = true
        }

        local lvl = nps[0].currLevelNum
        local validLevel = nps[0].currCourseNum ~= 0 and not ignoreLevels[lvl] and lvl ~= playerTable[0].prevLevel
        return validLevel, lvl
    end
})

LTD_AREA_ENTRY = addLTDTriggerData({
    hook = HOOK_ON_SYNC_VALID,
    checkFunc = function ()
        return not playerTable[0].inActSelector, { lvl = nps[0].currLevelNum, area = nps[0].currAreaIndex }
    end,
    resetOnLevelChange = true
})

LTD_CHECK_SPOT = addLTDTriggerData({
    hook = HOOK_MARIO_UPDATE,
    ---@param m MarioState
    checkFunc = function (m)

        if m.playerIndex ~= 0 then return end

        local paramInfo = {
            lvl = nps[0].currLevelNum,
            area = nps[0].currAreaIndex,
            pos = m.pos
        }
        return is_player_active(m) ~= 0, paramInfo
    end,
    resetOnLevelChange = true
})

LTD_GAME_OVER = addLTDTriggerData({
    hook = HOOK_UPDATE,
    checkFunc = function ()
        return get_delayed_warp_op() == WARP_OP_GAME_OVER and states[0].numLives ~= 0
    end,
    resetOnLevelChange = true
})

local NON_INT_OBJ_WLD = 1
local NON_INT_OBJ_1_UP = 2
local NON_INT_PURPLE_SWITCH = 3

LTD_TOUCHED_NON_INTERACTABLE_OBJ = addLTDTriggerData({
    hook = HOOK_MARIO_UPDATE,
    ---@param m MarioState
    checkFunc = function (m)
        if m.playerIndex ~= 0 then return end

        local nonIntBhvs = {
            [NON_INT_OBJ_WLD] = {
                bhvIds = { id_bhvWaterLevelDiamond },
                checkFunc = function(o)
                    return o.oAction == 1 and
                    obj_check_if_collided_with_object(o, m.marioObj) ~= 0 and
                    math.abs(o.oPosY - find_water_level(o.oPosX, o.oPosZ)) > 50
                end
            },
            [NON_INT_OBJ_1_UP] = {
                bhvIds = {
                    id_bhv1Up,
                    id_bhv1upJumpOnApproach,
                    id_bhv1upRunningAway,
                    id_bhv1upSliding,
                    id_bhv1upWalking,
                    id_bhvHidden1up,
                    id_bhvHidden1upInPole
                },
                checkFunc = function (o)
                    return o.header.gfx.node.flags & GRAPH_RENDER_INVISIBLE == 0 and
                    obj_check_if_collided_with_object(o, m.marioObj) ~= 0
                end
            },
            [NON_INT_PURPLE_SWITCH] = {
                bhvIds = {
                    id_bhvFloorSwitchHardcodedModel,
                    id_bhvFloorSwitchGrills,
                    id_bhvFloorSwitchAnimatesObject,
                    id_bhvCapSwitch,
                    id_bhvBlueCoinSwitch
                },
                checkFunc = function (o)
                    if m.marioObj.platform == o then
                        if obj_has_behavior_id(o, id_bhvCapSwitch) ~= 0 then
                            return o.oAction == 2 and o.oTimer < 5
                        elseif obj_has_behavior_id(o, id_bhvBlueCoinSwitch) then
                            return o.oAction == 0 and obj_is_mario_ground_pounding_platform(m, o) ~= 0
                        else
                            return o.oAction == 1
                        end
                    end
                end
            }
        }

        for nonIntType, data in pairs(nonIntBhvs) do
            local minDist = 10000
            local nearestO = nil
            for _, bhvId in ipairs(data.bhvIds) do
                local o = obj_get_nearest_object_with_behavior_id(m.marioObj, bhvId)
                if o then
                    local dist = dist_between_objects(m.marioObj, o)
                    if dist < minDist then
                        minDist = dist
                        nearestO = o
                    end
                end
            end

            if nearestO and data.checkFunc(nearestO) then
                return true, nonIntType
            end
        end
    end,
    maxCooldown = 5400
})

local bossBhvs = {
    [id_bhvKingBobomb] = {
        startCheck = function(m, o)
            return o.oAction == 2 and o.oPosY - 100 < m.pos.y
        end,
        endCheck = function(m, o)
            return o.oAction == 7 and m.action == ACT_READING_NPC_DIALOG and m.actionState >= 9 and o.oDialogState == 3
        end
    },
    [id_bhvWhompKingBoss] = {
        startCheck = function(m, o)
            return o.oAction == 2 and o.oPosY - 100 < m.pos.y
        end,
        endCheck = function(m, o)
            return o.oAction == 8 and m.action == ACT_READING_NPC_DIALOG and m.actionState >= 9 and o.oDialogState == 3
        end
    },
    [id_bhvGhostHuntBigBoo] = {
        startCheck = function(m, o)
            return o.oAction == 1 and m.currentRoom == o.oRoom
        end,
        endCheck = function(m, o)
            return o.oAction == 3 and o.oHealth == 1 and o.oTimer == 0 and nearest_mario_state_to_object(o) == m
        end
    },
    [id_bhvMerryGoRoundBigBoo] = {
        startCheck = function(m, o)
            return o.oAction == 1 and m.currentRoom == o.oRoom
        end,
        endCheck = function(m, o)
            return o.oAction == 3 and o.oHealth == 1 and o.oTimer == 0 and nearest_mario_state_to_object(o) == m
        end
    },
    [id_bhvBalconyBigBoo] = {
        startCheck = function(m, o)
            return o.oAction == 1 and m.currentRoom == o.oRoom and math.abs(m.pos.y - o.oPosY) < 200
        end,
        endCheck = function(m, o)
            return o.oAction == 3 and o.oHealth == 1 and o.oTimer == 0 and nearest_mario_state_to_object(o) == m
        end
    },
    [id_bhvWigglerHead] = {
        startCheck = function(m, o)
            return o.oAction == 1 and o.oHealth == 4 and m.prevAction == ACT_READING_NPC_DIALOG
        end,
        endCheck = function(m, o)
            return o.oAction == 3 and o.oHealth == 2 and m.prevAction == ACT_READING_NPC_DIALOG
        end
    },
    [id_bhvBowser] = {
        startCheck = function(m, o)
            return (o.oAction < 4 and (o.oAction ~= 0 or o.oTimer > 5)) or o.oAction > 6
        end,
        endCheck = function(m, o)
            return o.oAction == 4 and o.oHealth == 0 and m.prevAction == ACT_READING_NPC_DIALOG
        end
    },
}

LTD_START_BOSS_FIGHT = addLTDTriggerData({
    hook = HOOK_MARIO_UPDATE,
    ---@param m MarioState
    checkFunc = function (m)
        local boss = nil
        local minDist = 3000
        for id, checkFuncs in pairs(bossBhvs) do
            local o = obj_get_nearest_object_with_behavior_id(m.marioObj, id)
            if o then
                local dist = dist_between_objects(o, m.marioObj)
                if dist < minDist and checkFuncs.startCheck(m, o) then
                    minDist = dist
                    boss = o
                end
            end
        end

        if boss then
            return true, get_id_from_behavior(boss.behavior)
        end
    end,
    resetOnLevelChange = true
})

LTD_DEFEAT_BOSS = addLTDTriggerData({
    hook = HOOK_MARIO_UPDATE,
    ---@param m MarioState
    checkFunc = function (m)
        local boss = nil
        local minDist = 3000
        for id, checkFuncs in pairs(bossBhvs) do
            local o = obj_get_nearest_object_with_behavior_id(m.marioObj, id)
            if o then
                local dist = dist_between_objects(o, m.marioObj)
                if dist < minDist and checkFuncs.endCheck(m, o) then
                    minDist = dist
                    boss = o
                end
            end
        end

        if boss then
            return true, get_id_from_behavior(boss.behavior)
        end
    end,
    resetOnLevelChange = true
})

LTD_ON_EXIT_DIALOG = addLTDTriggerData({
    hook = HOOK_MARIO_UPDATE,
    ---@param m MarioState
    checkFunc = function (m)
        if m.playerIndex ~= 0 then return end
        return m.action == ACT_EXIT_LAND_SAVE_DIALOG and m.actionState ~= 0, m.actionState
    end,
    resetOnLevelChange = true
})

LTD_LOST_CAP = addLTDTriggerData({
    hook = HOOK_MARIO_UPDATE,
    ---@param m MarioState
    checkFunc = function (m)
        if m.playerIndex ~= 0 then return end

        if m.action == ACT_GETTING_BLOWN then
            return m.actionTimer == 19 and does_mario_have_normal_cap_on_head(m) ~= 0 and not does_mario_have_blown_cap(m), 1
        end

        local capThieves = {
            [id_bhvKlepto] = {
                param = 2,
                checkFunc = function(o)
                    if m.action & (ACT_FLAG_SHORT_HITBOX | ACT_FLAG_BUTT_OR_STOMACH_SLIDE) == 0 and m.action ~= ACT_SLEEPING then
                        local dist = dist_between_objects(m.marioObj, o)
                        local dy = o.oPosY - m.pos.y
                        return dist < 200 and dy > 50 and dy < 90 and does_mario_have_normal_cap_on_head(m) ~= 0
                    end
                end
            },
            [id_bhvUkiki] = {
                param = 3,
                checkFunc = function(o)
                    if o.oBehParams2ndByte == UKIKI_CAP then
                        return m.usedObj == o and o.oUkikiTextState == UKIKI_TEXT_STOLE_CAP and m.action == ACT_PLACING_DOWN
                    end
                end
            }
        }

        for bhvId, data in pairs(capThieves) do
            local o = obj_get_nearest_object_with_behavior_id(m.marioObj, bhvId)
            if o and data.checkFunc(o) then
                return true, data.param
            end
        end
    end
})

local CONT_CHECK_POISON_DMG = 1
local CONT_CHECK_LOW_HP = 2
local CONT_CHECK_BIG_FALL = 3
local CONT_CHECK_IN_QUICKSAND = 4
local CONT_CHECK_IDLE = 5
local CONT_CHECK_GENERIC = 6

LTD_CONTINUOUS_CHECK = addLTDTriggerData({
    hook = HOOK_MARIO_UPDATE,
    ---@param m MarioState
    checkFunc = function (m)
        if m.playerIndex ~= 0 then return end

        local param = 0
        local isLowPriority = false

        if m.input & INPUT_IN_POISON_GAS ~= 0 and m.action & ACT_FLAG_INTANGIBLE == 0 and
        m.flags & MARIO_METAL_CAP == 0 and (m.health >> 8) <= 7 then
            param = CONT_CHECK_POISON_DMG
        elseif m.health < 0x300 and m.invincTimer == 0 and m.squishTimer == 0 and not isActPrevented(m.action) then
            param = CONT_CHECK_LOW_HP
        elseif m.action & ACT_FLAG_AIR ~= 0 and m.flags & MARIO_UNKNOWN_18 ~= 0 then
            param = CONT_CHECK_BIG_FALL
        elseif m.action & ACT_FLAG_INVULNERABLE == 0 and m.quicksandDepth > 30 then
            param = CONT_CHECK_IN_QUICKSAND
        elseif m.action == ACT_IDLE and m.actionTimer > 4 and math.random() < 0.3 then
            param = CONT_CHECK_IDLE
            isLowPriority = true
        elseif not isActPrevented(m.action) and LTD_CUR_DIALOGUES[0].lowPriorityDialogueCooldown == 0 and
        m.action & ACT_FLAG_STATIONARY == 0 and m.action ~= ACT_BUBBLED and
        get_network_area_timer() % 30 == 0 and math.random() < 0.05 then
            param = CONT_CHECK_GENERIC
            isLowPriority = true
        end

        return true, param, isLowPriority
    end
})

local BEFORE_ACT_BURN = 1
local BEFORE_ACT_SHOCK = 2
local BEFORE_ACT_OPEN_DOOR = 3
local BEFORE_ACT_REVIVED = 4

LTD_BEFORE_MARIO_ACTION = addLTDTriggerData({
    hook = HOOK_BEFORE_SET_MARIO_ACTION,
    ---@param m MarioState
    ---@param incAct integer
    checkFunc = function (m, incAct)
        if m.playerIndex ~= 0 then return end

        local param = {
            lvl = nps[0].currLevelNum,
            area = nps[0].currAreaIndex,
            act = m.action,
            incAct = incAct
        }

        local burnAct = {
            [ACT_LAVA_BOOST] = true,
            [ACT_LAVA_BOOST_LAND] = true,
            [ACT_BURNING_FALL] = true,
            [ACT_BURNING_GROUND] = true,
            [ACT_BURNING_JUMP] = true
        }
        local shockActs = {
            [ACT_SHOCKED] = true,
            [ACT_WATER_SHOCKED] = true
        }
        local doorActs = {
            [ACT_PUSHING_DOOR] = true,
            [ACT_PULLING_DOOR] = true,
            [ACT_WARP_DOOR_SPAWN] = true
        }

        if burnAct[m.action] and not burnAct[incAct] then
            param.specificType = BEFORE_ACT_BURN
        elseif shockActs[m.action] and not shockActs[incAct] then
            param.specificType = BEFORE_ACT_SHOCK
        elseif doorActs[m.action] and incAct == ACT_IDLE then
            if m.interactObj and (m.interactObj.oInteractType == INTERACT_DOOR or m.interactObj.oInteractType == INTERACT_WARP_DOOR) then
                local num = 0
                for _, bhvId in ipairs({ id_bhvDoor, id_bhvDoorWarp, id_bhvStarDoor }) do
                    local o = obj_get_first_with_behavior_id(bhvId)
                    while o do
                        num = num + 1
                        if o == m.interactObj then
                            param.specificType = BEFORE_ACT_OPEN_DOOR
                            param.doorNum = num
                            break
                        end
                        o = obj_get_next_with_same_behavior_id(o)
                    end

                    if param.doorNum ~= 0 then
                        break
                    end
                end
            end
        elseif m.action == ACT_BUBBLED and (incAct == ACT_FREEFALL or incAct == ACT_WATER_IDLE) then
            param.specificType = BEFORE_ACT_REVIVED
        end

        return true, param
    end
})

LTD_ON_MARIO_ACTION = addLTDTriggerData({
    hook = HOOK_ON_SET_MARIO_ACTION,
    ---@param m MarioState
    checkFunc = function (m)
        if m.playerIndex ~= 0 then return end
        return true, m.action
    end
})

local INT_SPECIFIC_NORMAL = 1
local INT_SPECIFIC_BOO = 2
local INT_SPECIFIC_CAP = 3

local booBhvIds = {
    [id_bhvBoo] = true,
    [id_bhvBooCage] = true,
    [id_bhvGhostHuntBoo] = true,
    [id_bhvMerryGoRoundBoo] = true,
    [id_bhvGhostHuntBigBoo] = true,
    [id_bhvMerryGoRoundBigBoo] = true,
    [id_bhvBalconyBigBoo] = true
}

LTD_ON_INTERACT = addLTDTriggerData({
    hook = HOOK_ON_INTERACT,
    ---@param m MarioState
    ---@param o Object
    ---@param intType InteractionType
    checkFunc = function (m, o, intType)
        if m.playerIndex ~= 0 then return end

        local intSpecific = INT_SPECIFIC_NORMAL
        local bhvId = get_id_from_behavior(o.behavior)
        local intValue = 0

        if o.oInteractStatus & INT_STATUS_ATTACKED_MARIO ~= 0 then
            intValue = INT_STATUS_ATTACKED_MARIO
        elseif o.oInteractStatus & INT_STATUS_WAS_ATTACKED ~= 0 then
            intValue = INT_STATUS_WAS_ATTACKED
        end

        if booBhvIds[bhvId] then
            intSpecific = INT_SPECIFIC_BOO
        elseif intType == INTERACT_CAP then
            intSpecific = INT_SPECIFIC_CAP
            intValue = 0

            local capFlag = get_mario_cap_flag(o)

            if m.action ~= ACT_GETTING_BLOWN and capFlag ~= 0 and
            (capFlag ~= MARIO_NORMAL_CAP or  m.flags & (MARIO_NORMAL_CAP | MARIO_CAP_ON_HEAD) == 0 or
            gBehaviorValues.MultipleCapCollection ~= 0) then
                intValue = capFlag
            end
        end

        return true, {
            intSpecific = intSpecific,
            intType = intType,
            intValue = intValue,
            bhvId = bhvId
        }
    end
})

LTD_ON_PVP_ATTACK = addLTDTriggerData({
    hook = HOOK_ON_PVP_ATTACK,
    ---@param att MarioState
    ---@param vic MarioState
    ---@param interaction integer
    checkFunc = function (att, vic, interaction)
        if att.playerIndex ~= 0 and vic.playerIndex ~= 0 then return end
        return true, { attackedOther = att.playerIndex == 0, wasAttacked = vic.playerIndex == 0, interaction = interaction }
    end
})

--#endregion --------------------------------------------------------------------------------------------------------------------

--#region Char Dialogues ---------------------------------------------------------------------------------------------------------

LT_64_DIALOGUES = {} ---@type LTDialogueData[]

---@param data LTDialogueData
local function addLTDialogueData(data)
    local subtitleStart = data.charName .. ': '
    for _, dialogueData in pairs(data.dialogues) do
        for _, d in ipairs(dialogueData) do
            d.subtitle = subtitleStart .. d.subtitle
        end
    end
    LT_64_DIALOGUES[data.ct] = data.dialogues
end

addLTDialogueData({
    ct = CT_PORKY,
    charName = '\\#feafa7\\Porky',
    dialogues = {
        [LTD_LEVEL_ENTRY] = {
            {
                voice = 'Porky LTD Level Entry BOB.ogg',
                subtitle = "Boy oh boy! What a nice landscape!",
                duration = 90,
                param = LEVEL_BOB
            },
            {
                voice = 'Porky LTD Level Entry LLL.ogg',
                subtitle = "Gosh, something smells good! I wonder what's cooking!",
                duration = 110,
                param = LEVEL_LLL
            },
            {
                voice = 'Porky LTD Level Entry THI.ogg',
                subtitle = "This place is screwier than Wackyland! Maybe I'll see a dodo!",
                duration = 128,
                param = LEVEL_THI
            },
            {
                voice = 'Porky LTD Level Entry THI.ogg',
                subtitle = "This place is screwier than Wackyland! Maybe I'll see a dodo!",
                duration = 128,
                param = LEVEL_THI
            },
            {
                voice = 'Porky LTD Level Entry Bowser.ogg',
                subtitle = "I'm not afra-eh-afr-fr-eh- scared! Let's get a move on!",
                duration = 100,
                param = { LEVEL_BITDW, LEVEL_BITFS, LEVEL_BITS }
            },
            {
                voice = 'Porky LTD Level Entry.ogg',
                subtitle = "Well, come on, now, let's get going!",
                duration = 90
            }
        },
        [LTD_AREA_ENTRY] = {
            {
                voice = 'Porky LTD Area Entry LLL 2.ogg',
                subtitle = "You know... I'm starting to realize what that bacon-like smell was.",
                duration = 135,
                param = { lvl = LEVEL_LLL, area = 2 }
            },
            {
                voice = 'Porky LTD Area Entry SSL 2.ogg',
                subtitle = "Watch out for booby tra-eh-b-b-booby tr-eh- keep your eyes peeled.",
                duration = 120,
                param = { lvl = LEVEL_SSL, area = 2 }
            },
        },
        [LTD_CHECK_SPOT] = {
            {
                voice = 'Porky LTD Spot TTC Giant Clock.ogg',
                subtitle = "Is making a clock THIS big really necessary?",
                duration = 115,
                param = {
                    lvl = LEVEL_TTC,
                    area = 1,
                    checkFunc = function (_, p2)
                        return p2.pos.y > -2500
                    end
                }
            },
            {
                voice = 'Porky LTD Spot HMC Maze.ogg',
                subtitle = "Alright, folks, remember where we parked! Heheheheheh!",
                duration = 110,
                param = {
                    lvl = LEVEL_HMC,
                    area = 1,
                    checkFunc = function (_, p2)
                        return math.abs(find_poison_gas_level(p2.pos.x, p2.pos.z) - p2.pos.y) < 100
                    end
                }
            }
        },
        [LTD_GAME_OVER] = {
            {
                voice = 'Porky LTD Game Over.ogg',
                subtitle = "Well, that wasn't great, but we'll try again!",
                duration = 105
            }
        },
        [LTD_TOUCHED_NON_INTERACTABLE_OBJ] = {
            {
                voice = 'Porky LTD Touched Water Level Diamond.ogg',
                subtitle = "So I moved the water level, no need to make a big fuss!",
                param = NON_INT_OBJ_WLD,
                duration = 140
            },
            {
                voice = 'Porky LTD Interact 1-Up.ogg',
                subtitle = "I'm feeling better already!",
                duration = 51,
                param = NON_INT_OBJ_1_UP,
                maxCooldown = 1800
            },
            {
                voice = 'Porky LTD Interact Switch.ogg',
                subtitle = "Gosh, I wonder what that did!",
                duration = 76,
                param = NON_INT_PURPLE_SWITCH,
                maxCooldown = 1800
            }
        },
        [LTD_START_BOSS_FIGHT] = {
            {
                voice = 'Porky LTD Boss Start Bowser.ogg',
                subtitle = "You don't scare me!... much...",
                duration = 90,
                param = id_bhvBowser
            },
            {
                voice = 'Porky LTD Boss Start.ogg',
                subtitle = "I guess I gotta give you the old one-two!",
                duration = 100,
                param = function (_, bhvId)
                    return bhvId ~= id_bhvBowser
                end
            }
        },
        [LTD_DEFEAT_BOSS] = {
            {
                voice = 'Porky LTD Defeat Boss.ogg',
                subtitle = "Th-th-that's all for them, folks! Heheheheh!",
                duration = 87
            }
        },
        [LTD_ON_EXIT_DIALOG] = {
            {
                voice = 'Porky LTD Exit Dialog Key.ogg',
                subtitle = "Boy oh boy! Aren't I lucky!",
                duration = 85,
                param = 1
            },
            {
                voice = 'Porky LTD Exit Dialog No Cap.ogg',
                subtitle = "Say... something tells me that I left something behind.",
                duration = 130,
                param = 2
            },
            {
                voice = 'Porky LTD Exit Dialog Star.ogg',
                subtitle = "'tweren't nothing!",
                duration = 50,
                param = 3
            },
        },
        [LTD_LOST_CAP] = {
            {
                voice = 'Porky LTD Lost Cap Blown.ogg',
                subtitle = "Oh dear…this is not goo-eh-g-g-eh- this is a problem.",
                duration = 126,
                param = 1
            },
            {
                voice = 'Porky LTD Lost Cap Enemy.ogg',
                subtitle = "Hey! Get back here! Thie-eh-th-thie-eh- robber!",
                duration = 126,
                param = { 2, 3 },
                maxCooldown = 1800
            }
        },
        [LTD_CONTINUOUS_CHECK] = {
            {
                voice = 'Porky LTD Check Poison Damage.ogg',
                subtitle = "Ugh! That smells disguti-eh-disgust-t-eh- ew...",
                duration = 116,
                param = CONT_CHECK_POISON_DMG,
                maxCooldown = 5400
            },
            {
                voice = 'Porky LTD Check Low HP.ogg',
                subtitle = "*Groans* I don't feel wel-eh-w-wel-eh- I'm weary.",
                duration = 114,
                param = CONT_CHECK_LOW_HP,
                maxCooldown = 5400
            },
            {
                voice = 'Porky LTD Check Big Fall.ogg',
                subtitle = "This looks ba-b-eh-b- not good!",
                duration = 76,
                param = CONT_CHECK_BIG_FALL,
                maxCooldown = 3600
            },
            {
                voice = 'Porky LTD Check Quicksand.ogg',
                subtitle = "Boy, I'm getting that sinking feeling.",
                duration = 86,
                param = CONT_CHECK_IN_QUICKSAND,
                maxCooldown = 5400
            },
            {
                voice = 'Porky LTD Check Idle.ogg',
                subtitle = "Hey! We should get moving immedi-immedi-eh- right away!",
                duration = 108,
                param = CONT_CHECK_IDLE,
                maxCooldown = 3600
            },
            {
                voice = 'Porky LTD Check Generic 1.ogg',
                subtitle = "I'm no hero, I'm a p-p-eh-pig!",
                duration = 93,
                param = CONT_CHECK_GENERIC,
                maxCooldown = 5400
            },
            {
                voice = 'Porky LTD Check Generic 2.ogg',
                subtitle = "Can't stop now! There's too much at sta-eh-st-sta-eh- there's a lot on the line!",
                duration = 149,
                param = CONT_CHECK_GENERIC,
                maxCooldown = 5400
            },
            {
                voice = 'Porky LTD Check Generic 3.ogg',
                subtitle = "*Hums -Merrily We Roll Along-*",
                duration = 179,
                param = CONT_CHECK_GENERIC,
                maxCooldown = 5400
            },
            {
                voice = 'Porky LTD Check Generic 4.ogg',
                subtitle = "*Hums -The Merry-Go-Round Broke Down-*",
                duration = 204,
                param = CONT_CHECK_GENERIC,
                maxCooldown = 5400
            },
            {
                voice = 'Porky LTD Check Generic 5.ogg',
                subtitle = "This is some good exerci-eh-exerci-eh- boy, what a workout!",
                duration = 109,
                param = CONT_CHECK_GENERIC,
                maxCooldown = 5400
            },
            {
                voice = 'Porky LTD Check Generic 6.ogg',
                subtitle = "There oughta be a law against crazy creatures!",
                duration = 89,
                param = CONT_CHECK_GENERIC,
                maxCooldown = 5400
            },
            {
                voice = 'Porky LTD Check Generic 7.ogg',
                subtitle = "This adventure would be safer with frie-eh-fr-fr-eh- it's dangerous to go alone.",
                duration = 135,
                param = CONT_CHECK_GENERIC,
                maxCooldown = 5400
            },
        },
        [LTD_BEFORE_MARIO_ACTION] = {
            {
                voice = 'Porky LTD Before Burning.ogg',
                subtitle = 'That really cooks my bacon!',
                duration = 83,
                param = { specificType = BEFORE_ACT_BURN },
                maxCooldown = 3600
            },
            {
                voice = 'Porky LTD Before Shocked.ogg',
                subtitle = 'Gosh! That was a shoc-eh-sho-eh- quite electrifying!',
                duration = 130,
                param = { specificType = BEFORE_ACT_SHOCK },
                maxCooldown = 3600
            },
            {
                voice = 'Porky LTD Before Door BBH Mansion.ogg',
                subtitle = "Now this seems like a quaint, old house! I wonder if they rent out rooms.",
                duration = 130,
                param = {
                    specificType = BEFORE_ACT_OPEN_DOOR,
                    lvl = LEVEL_BBH,
                    area = 1,
                    checkFunc = function (_, p2)
                        return p2.doorNum == 13 or p2.doorNum == 14
                    end
                },
                maxCooldown = -1
            },
            {
                voice = 'Porky LTD Before Door BBH Merry-Go-Round.ogg',
                subtitle = "I'm already getting dizz-diz-eh-diz-eh- my head is spinning.",
                duration = 130,
                param = {
                    specificType = BEFORE_ACT_OPEN_DOOR,
                    lvl = LEVEL_BBH,
                    area = 1,
                    checkFunc = function (_, p2)
                        return p2.doorNum == 2 or p2.doorNum == 3
                    end
                },
                maxCooldown = -1
            },
            {
                voice = 'Porky LTD Before Revived.ogg',
                subtitle = "Thank you! Awfully decent of you!",
                duration = 82,
                param = { specificType = BEFORE_ACT_REVIVED }
            }
        },
        [LTD_ON_MARIO_ACTION] = {
            {
                voice = 'Porky LTD Action Emerge From Pipe THI.ogg',
                subtitle = "Unbelievable, isn't it?",
                duration = 55,
                param = function (_, act)
                    return nps[0].currLevelNum == LEVEL_THI and act == ACT_EMERGE_FROM_PIPE
                end,
                maxCooldown = 3600
            },
            {
                voice = 'Porky LTD Action Pickup Penguin.ogg',
                subtitle = "Awwww! A bab-b-b-eh- a ba-b-b-eh- an infant!",
                duration = 106,
                param = function (_, act)
                    if act == ACT_PICKING_UP or act == ACT_DIVE_PICKING_UP then
                        local o = states[0].usedObj
                        return obj_has_behavior_id(o, id_bhvSmallPenguin) ~= 0 or obj_has_behavior_id(o, id_bhvPenguinBaby) ~= 0
                    end
                end,
                maxCooldown = 5400
            },
            {
                voice = 'Porky LTD Action Shivering.ogg',
                subtitle = "Brrrr! It's col-c-c-col-eh- I'm freezing!",
                duration = 109,
                param = ACT_SHIVERING,
                maxCooldown = 3600
            },
            {
                voice = 'Porky LTD Action Squished.ogg',
                subtitle = "Not exactly how I wanted to slim down.",
                duration = 105,
                param = ACT_SQUISHED,
                maxCooldown = 3600
            },
            {
                voice = 'Porky LTD Action Tornado Twirling.ogg',
                subtitle = "I don't think I'm in Looney Tune Land anymore!",
                duration = 75,
                param = ACT_TORNADO_TWIRLING,
                maxCooldown = 1800
            },
            {
                voice = 'Porky LTD Action Thrown.ogg',
                subtitle = "Help! I'm in trou-eh-tr-tr-eh- great danger!",
                duration = 102,
                param = { ACT_THROWN_BACKWARD, ACT_THROWN_FORWARD },
                maxCooldown = 1800
            }
        },
        [LTD_ON_INTERACT] = {
            {
                voice = 'Porky LTD Interact Red Coin.ogg',
                subtitle = "Jumping juniper! I'm rich! I'm rich!",
                duration = 106,
                param = { intType = INTERACT_COIN, bhvId = id_bhvRedCoin },
                maxCooldown = 3600
            },
            {
                voice = 'Porky LTD Interact Attacked By Enemy.ogg',
                subtitle = "Hey, what's the big idea?!",
                duration = 65,
                param = { intSpecific = INT_SPECIFIC_NORMAL, intValue = INT_STATUS_ATTACKED_MARIO },
                maxCooldown = 3600
            },
            {
                voice = 'Porky LTD Interact Attacked By Boo.ogg',
                subtitle = "Yipe! A gho-gh-eh- a spectre!",
                duration = 92,
                param = { intSpecific = INT_SPECIFIC_BOO, intValue = INT_STATUS_ATTACKED_MARIO },
                maxCooldown = 3600
            },
            {
                voice = 'Porky LTD Interact Attacked Enemy.ogg',
                subtitle = "Good riddance, you screwy thing you!",
                duration = 85,
                param = { intValue = INT_STATUS_WAS_ATTACKED },
                maxCooldown = 5400
            },
            {
                voice = 'Porky LTD Interact Normal Cap.ogg',
                subtitle = "So THAT'S where you were! Heheheheh!",
                duration = 86,
                param = { intSpecific = INT_SPECIFIC_CAP, intValue = MARIO_NORMAL_CAP }
            },
            {
                voice = 'Porky LTD Interact Wing Cap.ogg',
                subtitle = "This pig can fly! Yippee!",
                duration = 88,
                param = { intSpecific = INT_SPECIFIC_CAP, intValue = MARIO_WING_CAP }
            },
            {
                voice = 'Porky LTD Interact Metal Cap.ogg',
                subtitle = "This'll be useful, but I was trying to LOSE weight. Heheheh!",
                duration = 131,
                param = { intSpecific = INT_SPECIFIC_CAP, intValue = MARIO_METAL_CAP }
            },
            {
                voice = 'Porky LTD Interact Vanish Cap.ogg',
                subtitle = "Gosh! I'm invisib-b-eh- I'm invisib-b-eh- I'm see-through!",
                duration = 117,
                param = { intSpecific = INT_SPECIFIC_CAP, intValue = MARIO_VANISH_CAP }
            }
        },
        [LTD_ON_PVP_ATTACK] = {
            {
                voice = 'Porky LTD Pvp Was Attacked.ogg',
                subtitle = "Oh brother. That's just not ni-n-eh- that's unfair.",
                duration = 142,
                param = { wasAttacked = true },
                maxCooldown = 1800
            }
        }
    }
})

--#endregion --------------------------------------------------------------------------------------------------------------------

return function()

    local dialogueHooks = {}
    local groupedHooks = {}

    for ltdIdx, data in ipairs(LTD_TRIGGERS) do
        local hook = data.hook
        local groupedData = { ltdIdx = ltdIdx, checkFunc = data.checkFunc }
        if groupedHooks[hook] then
            table.insert(groupedHooks[hook], groupedData)
        else
            groupedHooks[hook] = { groupedData }
        end
    end

    for hook, groupedData in pairs(groupedHooks) do
        dialogueHooks[hook] = function (...)

            local ct = _G.charSelect.character_get_current_number()
            if not ct or not isLT64Char() then return end

            for _, data in ipairs(groupedData) do
                local ctDialogues = (LT_64_DIALOGUES[ct] or {})[data.ltdIdx]
                if ctDialogues then
                    local triggered, param, isLowPriority = data.checkFunc(...)
                    if triggered then
                        local validDialogues = {}
                        local onlyWithParam = false

                        for dialogueIdx, dialogue in ipairs(ctDialogues) do
                            local playedDialogues = LTD_CUR_DIALOGUES[0].playedDialogues
                            if not playedDialogues[data.ltdIdx] or not playedDialogues[data.ltdIdx][dialogueIdx] then

                                local validIdx = false
                                local validParamFound = false

                                if dialogue.param then
                                    if type(dialogue.param) == "table" and #dialogue.param > 0 then
                                        for _, p in ipairs(dialogue.param) do
                                            if compareParams(p, param) then
                                                validParamFound = true
                                                validIdx = true
                                                break
                                            end
                                        end
                                    elseif compareParams(dialogue.param, param) then
                                        validParamFound = true
                                        validIdx = true
                                    end
                                elseif not onlyWithParam then
                                    validIdx = true
                                end

                                if validIdx then
                                    if not onlyWithParam and validParamFound then
                                        onlyWithParam = true
                                        validDialogues = {}
                                    end
                                    table.insert(validDialogues, dialogueIdx)
                                end
                            end
                        end

                        if #validDialogues > 0 then
                            local dialogueIdx = validDialogues[math.random(#validDialogues)]
                            setPlayerLtDialogue(data.ltdIdx, dialogueIdx, 0, isLowPriority, true)
                            break
                        end
                    end
                end
            end
        end

        hook_event(hook, dialogueHooks[hook])
    end
end