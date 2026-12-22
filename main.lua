-- name: [CS] Looney Tunes 64
-- description: Play as the iconic Looney Tunes, complete with classic cartoon-inspired movesets and original voice acting!\n\n\\#333\\Profe\\#ff0\\Javix\\#fff\\: coding, movesets, some models setup and custom animations\nLotsaSpaget: character icons and end screen\nDrahnokks: Daffy's mallet animations\n\nModellers: Tilly, Tanooki and LotsaSpaget\n\nVoice Actors:\n-MarcusShawVA: Bugs Bunny\n-Gonz: Daffy Duck, Porky Pig, Elmer Fudd, Foghorn Leghorn\n-Chu-Pay: Marvin the Martian, Tasmanian Devil\n-Mr.VoiceBox: Yosemite Sam\n-Anniemaniac: Lola Bunny\n-ToonTone: Sylvester, Wile E. Coyote\n\nCustom Music:\n-Teraok: Merrily We Roll Along/The Merry-Go-Round Broke Down\n-Gonz: Smile Darn Ya Smile/Medley
-- incompatible: cs
-- category: cs

--#region Localizations ---------------------------------------------------------------------

local djui_popup_create = djui_popup_create
local hook_behavior = hook_behavior
local hook_chat_command = hook_chat_command
local hook_event = hook_event
local hook_mario_action = hook_mario_action
local require = require

--#endregion --------------------------------------------------------------------------------

if not _G.charSelectExists then
    djui_popup_create("\\#ffffdc\\\n[CS] Looney Tunes 64\nRequires the Character Select Mod\nto use as a Library!\n\nPlease turn on the Character Select Mod\nand Restart the Room!", 6)
    return
end

require('src/utils')
require('src/defs')
require('src/animations')
require('src/cs-setup')
local dialogues = require('src/dialogues')
local bhvs = require('src/behaviors')
local actions = require('src/actions')
local hooks = require('src/hooks')

id_bhvBugsDirtHole = hook_behavior(nil, OBJ_LIST_EXT, true, bhvs.bhv_bugs_dirt_hole_init, bhvs.bhv_bugs_dirt_hole_loop)
id_bhvCommonBullet = hook_behavior(nil, OBJ_LIST_DESTRUCTIVE, true, bhvs.bhv_common_bullet_init, bhvs.bhv_common_bullet_loop)
id_bhvTweety = hook_behavior(nil, OBJ_LIST_EXT, true, bhvs.bhv_tweety_init, bhvs.bhv_tweety_loop)
id_bhvSylvesterFightDust = hook_behavior(nil, OBJ_LIST_DEFAULT, true, bhvs.bhv_sylvester_fight_dust_init, bhvs.bhv_sylvester_fight_dust_loop)
id_bhvMarvinLaser = hook_behavior(nil, OBJ_LIST_DESTRUCTIVE, true, bhvs.bhv_marvin_laser_init, bhvs.bhv_marvin_laser_loop)
id_bhvMarvinTNT = hook_behavior(nil, OBJ_LIST_GENACTOR, true, bhvs.bhv_marvin_tnt_init, bhvs.bhv_marvin_tnt_loop)
id_bhvMarvinTNTSmoke = hook_behavior(nil, OBJ_LIST_DEFAULT, true, bhvs.bhv_marvin_tnt_smoke_init, bhvs.bhv_marvin_tnt_smoke_loop)
id_bhvTazCaughtObj = hook_behavior(nil, OBJ_LIST_GENACTOR, true, bhvs.bhv_taz_caught_obj_init, bhvs.bhv_taz_caught_obj_loop)
id_bhvBasketBall = hook_behavior(nil, OBJ_LIST_DESTRUCTIVE, true, bhvs.bhv_basket_ball_init, bhvs.bhv_basket_ball_loop)
id_bhvLTExplosion = hook_behavior(nil, OBJ_LIST_DESTRUCTIVE, true, bhvs.bhv_lt_explosion_init, bhvs.bhv_lt_explosion_loop)

hook_mario_action(ACT_BUGS_LOLA_HOVER, actions.act_bugs_lola_hover)
hook_mario_action(ACT_BUGS_DIVE_POUND, actions.act_bugs_ground_dive_pound, INT_GROUND_POUND)
hook_mario_action(ACT_BUGS_MOVE_UNDERGROUND, actions.act_bugs_move_underground)
hook_mario_action(ACT_DAFFY_POUND, actions.act_daffy_pound, INT_GROUND_POUND)
hook_mario_action(ACT_DAFFY_POUND_LAND, actions.act_daffy_pound_land, INT_GROUND_POUND)
hook_mario_action(ACT_DAFFY_POUND_BOUNCE, actions.act_daffy_pound_bounce)
hook_mario_action(ACT_DAFFY_MALLET_SWING, actions.act_daffy_mallet_swing)
hook_mario_action(ACT_DAFFY_MALLET_POUND, actions.act_daffy_mallet_pound)
hook_mario_action(ACT_DAFFY_MALLET_POUND_LAND, actions.act_daffy_mallet_pound_land, INT_GROUND_POUND)
hook_mario_action(ACT_ELMER_SHOOT_SHOTGUN, actions.act_elmer_shoot_shotgun)
hook_mario_action(ACT_ELMER_AIR_SHOOT_SHOTGUN, actions.act_elmer_shoot_shotgun)
hook_mario_action(ACT_SYLVESTER_TWEETY_GLIDE, actions.act_sylvester_tweety_glide)
hook_mario_action(ACT_SYLVESTER_TWEETY_FIGHT, actions.act_sylvester_tweety_fight)
hook_mario_action(ACT_SYLVESTER_WALL_CRAWL, actions.act_sylvester_wall_crawl)
hook_mario_action(ACT_MARVIN_SHOOT_LASER, actions.act_marvin_shoot_laser)
hook_mario_action(ACT_MARVIN_AIR_SHOOT_LASER, actions.act_marvin_shoot_laser)
hook_mario_action(ACT_MARVIN_GRAB_TNT, actions.act_marvin_grab_tnt)
hook_mario_action(ACT_TAZ_TORNADO_START, actions.act_taz_tornado)
hook_mario_action(ACT_TAZ_TORNADO_ATTACK, actions.act_taz_tornado)
hook_mario_action(ACT_CAUGHT_IN_TAZ_TORNADO, actions.act_caught_in_taz_tornado)
hook_mario_action(ACT_FOGHORN_SLAP_CHARGE, actions.act_foghorn_slap)
hook_mario_action(ACT_FOGHORN_SLAP_RELEASE, actions.act_foghorn_slap)
hook_mario_action(ACT_SLAPPED_BY_FOGHORN, actions.act_slapped_by_foghorn)
hook_mario_action(ACT_LOLA_SLAM_DUNK, actions.act_lola_slam_dunk)
hook_mario_action(ACT_SAM_SHOOT_PISTOL, actions.act_sam_shoot_pistol)
hook_mario_action(ACT_SAM_AIR_SHOOT_PISTOL, actions.act_sam_air_shoot_pistol)
hook_mario_action(ACT_SAM_SHOULDER_BASH, actions.act_sam_shoulder_bash, INT_KICK)
hook_mario_action(ACT_WILE_AIR_WALK, actions.act_wile_air_walk)
hook_mario_action(ACT_WILE_ROCKET_EXPLODE, actions.act_wile_rocket_explode)
hook_mario_action(ACT_WILE_ROCKET_JUMP, actions.act_wile_rocket_jump)

hook_event(HOOK_UPDATE, hooks.update)
hook_event(HOOK_BEFORE_SET_MARIO_ACTION, hooks.before_set_mario_action)
hook_event(HOOK_ON_INTERACT, hooks.on_interact)
hook_event(HOOK_ON_LEVEL_INIT, hooks.on_level_init)
hook_event(HOOK_ON_SYNC_VALID, hooks.on_sync_valid)
hook_event(HOOK_ON_NAMETAGS_RENDER, hooks.on_nametags_render)
hook_event(HOOK_ON_SEQ_LOAD, hooks.on_seq_load)
hook_event(HOOK_ON_PLAY_SOUND, hooks.on_play_sound)
hook_event(HOOK_ON_OBJECT_RENDER, hooks.on_object_render)
hook_event(HOOK_ON_HUD_RENDER_BEHIND, hooks.on_hud_render_behind)
hook_event(HOOK_ON_PACKET_RECEIVE, hooks.on_packet_receive)

_G.charSelect.hook_allow_menu_open(hooks.allow_menu_open)
_G.charSelect.hook_on_character_change(hooks.on_character_change)

_G.charSelect.character_hook_moveset(CT_BUGS, HOOK_ON_SET_MARIO_ACTION, hooks.bugs_lola_on_set_mario_action)
_G.charSelect.character_hook_moveset(CT_DAFFY, HOOK_BEFORE_PHYS_STEP, hooks.daffy_before_phys_step)
_G.charSelect.character_hook_moveset(CT_SYLVESTER, HOOK_MARIO_UPDATE, hooks.sylvester_mario_update)
_G.charSelect.character_hook_moveset(CT_MARVIN, HOOK_MARIO_UPDATE, hooks.marvin_mario_update)
_G.charSelect.character_hook_moveset(CT_LOLA, HOOK_ON_SET_MARIO_ACTION, hooks.bugs_lola_on_set_mario_action)
_G.charSelect.character_hook_moveset(CT_LOLA, HOOK_BEFORE_PHYS_STEP, hooks.lola_before_phys_step)
_G.charSelect.character_hook_moveset(CT_SAM, HOOK_MARIO_UPDATE, hooks.sam_mario_update)

dialogues()

hook_chat_command('lt-controls', 'Display the current LT64 character controls.', hooks.cmd_lt_controls)