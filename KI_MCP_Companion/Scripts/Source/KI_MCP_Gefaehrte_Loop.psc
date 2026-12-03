Scriptname KI_MCP_Gefaehrte_Loop extends Quest
{Long polling loop between Skyrim and the companion server (companion_main.py in the Mantella fork).
The game can only ask and the server can only answer. So this script keeps one request open at all times.
The server holds it until the AI has a command. Collecting the game state takes about a second,
so a request only carries it when the server asked for it with the command report_state.}

; ------------------------------------------------------------------- settings

int Property ServerPort = 4998 AutoReadOnly
; Pause before asking again after the server could not be reached (damper)
float Property ErrorPauseSeconds = 1.0 AutoReadOnly
; The server holds a request for 25 seconds. If nothing at all came back after this time, ask again
float Property WatchdogSeconds = 40.0 AutoReadOnly
; The quest of the game itself that keeps track of the player's follower (DialogueFollower in Skyrim.esm)
int Property FollowerQuestFormId = 0x000750BA AutoReadOnly
string Property FollowerQuestFile = "Skyrim.esm" AutoReadOnly
; Distances go to the server in meters. One meter is about 70 game units
float Property GameUnitsPerMeter = 70.0 AutoReadOnly
; Characters within this distance of the player are listed for the server
float Property NearbyRadiusMeters = 50.0 AutoReadOnly
; From interface version 11 on the SKSE plugin lists the characters of the whole loaded area (GetCharactersAround).
; With it, "Nearby" reaches this far outdoors, so that archers on a tower and game far off are in the list
int Property NativeVersionWithAround = 11 AutoReadOnly
; From interface version 12 on the SKSE plugin can cut off what the game lets the companion say on its own (SetMutedSpeaker)
int Property NativeVersionWithMute = 12 AutoReadOnly
; From interface version 13 on the rays of the SKSE plugin can look into one direction, as far and as wide as is asked for
; (GetSurroundingsToward), and the plugin tells how high the ground is at a spot (GetGroundHeight)
int Property NativeVersionWithLook = 13 AutoReadOnly
; What GetGroundHeight returns if it finds no ground. Anything above GroundHeightLowest is a real height
float Property GroundHeightLowest = -900000.0 AutoReadOnly
; A look all around: the rays go into eight directions, the first one straight ahead of the companion
int Property SpaceFullCircleDegrees = 360 AutoReadOnly
float Property NearbyOutdoorRadiusMeters = 200.0 AutoReadOnly
; Outdoors the world is cut into cells, and only the cell the player stands in can be listed completely.
; To also catch characters in the cells next to it, this many random characters in reach are drawn in addition
int Property RandomSampleCount = 12 AutoReadOnly
; Form type of characters for Cell.GetNumRefs and Cell.GetNthRef (kNPC in SKSE)
int Property FormTypeNpc = 43 AutoReadOnly
; How fast the companion walks to a character for move_to: 0.0 = walking pace, 1.0 = running
float Property WalkSpeed = 1.0 AutoReadOnly
; The value "Confidence" decides whether a character fights or runs. 0 is "cowardly": never fights, always runs from enemies
float Property ConfidenceCowardly = 0.0 AutoReadOnly
float Property MinutesPerDay = 1440.0 AutoReadOnly
; Name under which the SKSE plugin of this mod (KI_MCP_Gefaehrte.dll) registers with SKSE. It reads what scripts cannot get at
string Property NativePluginName = "KI_MCP_Gefaehrte" AutoReadOnly
; At most this many open quests go to the server
int Property MaxQuests = 25 AutoReadOnly
; From this interface version on the SKSE plugin can listen to what characters say
int Property NativeVersionWithHearing = 2 AutoReadOnly
; At most this many lines that were heard go to the server with one state
int Property MaxHeardLines = 20 AutoReadOnly
; From this interface version on the SKSE plugin knows where quest targets are and which places are around.
; Version 5 made these functions take the character they look from, so an older DLL does not fit this script
int Property NativeVersionWithPlaces = 5 AutoReadOnly
; At most this many targets of tracked quests go to the server
int Property MaxQuestTargets = 8 AutoReadOnly
; Places around the player: how far the plugin looks, and how many map markers and doors go to the server
int Property PlaceRadiusMeters = 300 AutoReadOnly
int Property MaxPlaceMarkers = 6 AutoReadOnly
int Property MaxPlaceDoors = 6 AutoReadOnly
; From this interface version on the SKSE plugin knows the things close to the player (furniture, containers, items).
; Version 5 for the same reason as above
int Property NativeVersionWithThings = 5 AutoReadOnly
; Things around the player: how far the plugin looks. They only go to the server when it asked for them
int Property ThingRadiusMeters = 10 AutoReadOnly
; From this interface version on the SKSE plugin knows the traps, the arrows that were shot, the surroundings by rays,
; and can show what the companion really says as the subtitle of its line
int Property NativeVersionWithRays = 9 AutoReadOnly
; From this interface version on the SKSE plugin finds characters, doors, map markers and things by their name
int Property NativeVersionWithFind = 10 AutoReadOnly
; At most this many matches of such a search go to the server
int Property MaxFound = 8 AutoReadOnly
; Traps around the viewer: how far the plugin looks and how many go to the server. They go along with every state
int Property TrapRadiusMeters = 15 AutoReadOnly
int Property MaxTraps = 6 AutoReadOnly
; Surroundings: how far the rays of the plugin reach. They only go to the server when it asked for them
int Property SurroundingsMeters = 15 AutoReadOnly
; Gold is an item like any other. This is its form ID in Skyrim.esm
int Property GoldFormId = 0x0000000F AutoReadOnly
string Property GoldFile = "Skyrim.esm" AutoReadOnly
; At most this many kinds of items of one inventory go to the server. Every item costs several questions to the game
int Property MaxInventoryItems = 120 AutoReadOnly
; Numbers per item in the inventory lists: form ID, how many, form type, worn or held (see AddInventoryToState)
int Property ValuesPerItem = 4 AutoReadOnly
; The fourth number of an item: 1 = the owner wears or holds it, plus ItemFlagFavorite if the player has it among
; the favorites (only asked for the inventory of the player: the game has favorites for nobody else)
int Property ItemFlagFavorite = 2 AutoReadOnly
; On top of that the fourth number carries what kind of weapon or armor the item is, times ItemKindStep:
; for a weapon Weapon.GetWeaponType + 1 (1 = fists ... 8 = bow, 10 = crossbow), for armor one of the ItemKind numbers below
int Property ItemKindStep = 16 AutoReadOnly
int Property ItemKindShield = 20 AutoReadOnly
int Property ItemKindBody = 21 AutoReadOnly
int Property ItemKindHead = 22 AutoReadOnly
int Property ItemKindHands = 23 AutoReadOnly
int Property ItemKindFeet = 24 AutoReadOnly
int Property ItemKindAmulet = 25 AutoReadOnly
int Property ItemKindRing = 26 AutoReadOnly
int Property ItemKindOtherArmor = 27 AutoReadOnly
; The state with an inventory: only the favorites or only what is worn and held, so that the list stays short
string Property KEY_COMMAND_INVENTORY_FILTER = "companion_inventory_filter" AutoReadOnly
string Property FILTER_FAVORITES = "favorites" AutoReadOnly
string Property FILTER_EQUIPPED = "equipped" AutoReadOnly
int Property EquippedPlaceCount = 11 AutoReadOnly
; favorite: the companion marks weapons, shields, pieces of armor and ammunition of its own. The game hands a
; follower the strongest thing it carries; once a second the script hands it a favorite instead (see CheckFavoriteGear)
string Property ACTION_FAVORITE = "favorite" AutoReadOnly
int Property FavoriteItemCount = 20 AutoReadOnly
; From this interface version on the plugin tells arrows from bolts (see GetAmmoKind in KI_MCP_Gefaehrte_Native.psc)
int Property NativeVersionWithAmmoKind = 37 AutoReadOnly
int Property AmmoKindBolt = 2 AutoReadOnly
; equip on a weapon the companion holds already: it puts the weapon away and takes it in hand anew after this long.
; That got a companion shooting again that boxed although it held its bow
float Property RegripSeconds = 0.5 AutoReadOnly
; What GetEquippedItemType tells for a bow and for a crossbow (not the numbers of GetWeaponType, see WeaponTypeBow)
int Property EquippedTypeBow = 7 AutoReadOnly
int Property EquippedTypeCrossbow = 12 AutoReadOnly
int Property HandValueCount = 5 AutoReadOnly
; Weapon.GetWeaponType of SKSE
int Property WeaponTypeBow = 7 AutoReadOnly
int Property WeaponTypeStaff = 8 AutoReadOnly
int Property WeaponTypeCrossbow = 9 AutoReadOnly
; The parts of the body a piece of armor covers, as Armor.GetSlotMask and Actor.GetWornForm of SKSE count them
int Property SlotMaskHead = 0x00000001 AutoReadOnly
int Property SlotMaskHair = 0x00000002 AutoReadOnly
int Property SlotMaskBody = 0x00000004 AutoReadOnly
int Property SlotMaskHands = 0x00000008 AutoReadOnly
int Property SlotMaskAmulet = 0x00000020 AutoReadOnly
int Property SlotMaskRing = 0x00000040 AutoReadOnly
int Property SlotMaskFeet = 0x00000080 AutoReadOnly
int Property SlotMaskShield = 0x00000200 AutoReadOnly
int Property SlotMaskCirclet = 0x00001000 AutoReadOnly
; Form types as SKSE numbers them (Form.GetType). Only these kinds can be worn or held
int Property FormTypeArmor = 26 AutoReadOnly
int Property FormTypeLight = 31 AutoReadOnly
int Property FormTypeWeapon = 41 AutoReadOnly
int Property FormTypeAmmo = 42 AutoReadOnly
; Potions, poisons and food
int Property FormTypePotion = 46 AutoReadOnly
; Hands for Actor.GetEquippedObject
int Property HandLeft = 0 AutoReadOnly
int Property HandRight = 1 AutoReadOnly
; Numbers per character in the list "nearby" (see AddNearbyToState)
int Property ValuesPerNearby = 5 AutoReadOnly
; Form types of what a thing in the world is made from (Form.GetType as SKSE numbers them)
int Property FormTypeContainer = 28 AutoReadOnly
; The other kinds of things that can lie around and be picked up (see IsLooseItem)
int Property FormTypeScroll = 23 AutoReadOnly
int Property FormTypeBook = 27 AutoReadOnly
int Property FormTypeIngredient = 30 AutoReadOnly
int Property FormTypeMisc = 32 AutoReadOnly
int Property FormTypeKey = 45 AutoReadOnly
int Property FormTypeSoulGem = 52 AutoReadOnly
int Property FormTypeFurniture = 40 AutoReadOnly
; What Actor.GetSitState returns for a character that sits (0 = not sitting, 2 = about to sit, 4 = about to get up)
int Property SitStateSeated = 3 AutoReadOnly
; sheathe: the game setting that says within how many game units followers draw their weapons when the player does
; (0 = they do not), and what the game sets it to on its own
string Property DrawWithPlayerSetting = "fAIDistanceTeammateDrawWeapon" AutoReadOnly
float Property DrawWithPlayerUnits = 2000.0 AutoReadOnly
; open and close: how far away a door may be for the companion to reach it, and what GetOpenState tells
; for a door that is open or just opening
int Property DoorReachMeters = 5 AutoReadOnly
int Property OpenStateOpen = 1 AutoReadOnly
int Property OpenStateOpening = 2 AutoReadOnly
; Goes up whenever the lists of numbers in the state change their length or meaning, together with GAME_PROTOCOL
; in src/companion/game_state.py of the Mantella fork. So the server can tell a game mod that is older or newer than itself
int Property ProtocolNumber = 28 AutoReadOnly
; How many characters (and how many things of each kind) one state lists: what holds if the server names no number,
; and the most it can ask for. Papyrus only takes a plain number as the length of an array, so the lists
; in AddNearbyToState have room for the highest number
int Property DefaultListLimit = 10 AutoReadOnly
int Property HighestListLimit = 30 AutoReadOnly
; Own event that starts the walk of move_to and loot. Walking makes a script wait until the character has arrived,
; and the loop must not wait that long. An event runs next to the loop
string Property EVENT_WALK = "KI_MCP_Gefaehrte_Walk" AutoReadOnly
; Own event that keeps an eye on such a walk: in the game a walk sometimes never started, and the call that
; starts it never came back. And the own event that waits until the companion sits (see OnSitRequested)
string Property EVENT_WALK_WATCH = "KI_MCP_Gefaehrte_WalkWatch" AutoReadOnly
; A walk that is ended before the companion has arrived has to be broken off: the game only drops a walk it was
; told to do (Actor.PathToReference) when it is told another one. So the companion is sent to a marker at its own feet
string Property EVENT_WALK_STOP = "KI_MCP_Gefaehrte_WalkStop" AutoReadOnly
string Property EVENT_SIT = "KI_MCP_Gefaehrte_Sit" AutoReadOnly
; A walk starts this long after its command, so that the game is done with the new orders (wait, follow)
; of the companion before it gets sent off
float Property WalkStartPauseSeconds = 0.5 AutoReadOnly
; After this time a walk has to have moved the companion by WalkStartedUnits. If not, it is started again,
; at most WalkRestarts times
float Property WalkWatchSeconds = 4.0 AutoReadOnly
; For loot the watch does not start the walk again: if the companion has not got going this long after the command,
; it takes the things from where it stands
float Property LootWatchSeconds = 3.0 AutoReadOnly
float Property WalkStartedUnits = 50.0 AutoReadOnly
int Property WalkRestarts = 2 AutoReadOnly
; enter: the game often counts the walk to a door as failed although the companion stands in front of it
; (in a test it stopped about a meter short). Within this distance of the door it goes through all the same
float Property EnterReachUnits = 420.0 AutoReadOnly
; make_room: the thing of the game nobody sees that marks the spot the companion walks to (XMarker of Skyrim.esm)
int Property XMarkerFormId = 0x0000003B AutoReadOnly
; face and look_at: turning with the animation of the game instead of jumping round. A character that travels to a
; marker with a heading turns to that heading when it is there. So the companion is put into the alias "Turner" of
; the turn quest and such a marker, at its own spot, into the alias "Heading": the travel package does the turning
int Property XMarkerHeadingFormId = 0x00000034 AutoReadOnly
int Property TurnQuestFormId = 0x00000819 AutoReadOnly
int Property TurnAliasTurner = 0 AutoReadOnly
int Property TurnAliasHeading = 1 AutoReadOnly
; A turn smaller than TurnSmallDegrees is set at once, there is no jump to see. A turn is done when less than
; TurnDoneDegrees are left. If nothing has happened after TurnStartSeconds, or the turn is not done after
; TurnLongestSeconds, the game does not play it and the companion is turned at once after all
float Property TurnSmallDegrees = 20.0 AutoReadOnly
float Property TurnDoneDegrees = 12.0 AutoReadOnly
float Property TurnProgressDegrees = 8.0 AutoReadOnly
float Property TurnCheckSeconds = 0.2 AutoReadOnly
float Property TurnStartSeconds = 1.4 AutoReadOnly
float Property TurnLongestSeconds = 4.0 AutoReadOnly
; make_room: the numbers the server sends for the directions (anything else = back, away from the player),
; how far the companion steps if the server names no distance, and the furthest it may be sent
int Property RoomDirectionLeft = 1 AutoReadOnly
int Property RoomDirectionRight = 2 AutoReadOnly
int Property RoomDefaultMeters = 3 AutoReadOnly
int Property RoomHighestMeters = 10 AutoReadOnly
; make_room: a companion that has moved less than this far has not made room
float Property RoomMovedUnits = 70.0 AutoReadOnly
; make_room: if the way is blocked, the companion tries this many other directions on its own (first a quarter turn
; to the left of the one it was sent, then the opposite of that)
int Property RoomOtherTries = 2 AutoReadOnly
; make_room: a companion that follows the player waits this long at the new spot before it follows again.
; Otherwise it would come straight back to where it was in the way
float Property RoomHoldSeconds = 10.0 AutoReadOnly
; move_to: how far in front of a character the companion stops if the server names no distance, the furthest it may
; be told to keep, and how much closer than that still counts as being there already
int Property MoveToPersonMeters = 2 AutoReadOnly
int Property MoveToHighestKeepMeters = 10 AutoReadOnly
float Property MoveToNearEnoughUnits = 35.0 AutoReadOnly
; move: how far the companion walks if the server names no distance, and the furthest it may be sent.
; A companion that stopped more than MoveShortUnits before the spot tells the AI so
int Property MoveDefaultMeters = 5 AutoReadOnly
int Property MoveHighestMeters = 30 AutoReadOnly
float Property MoveShortUnits = 105.0 AutoReadOnly
; move: a companion that got at least this part of the way has done it, the rest is only told. Below that it failed
float Property MoveEnoughPart = 0.7 AutoReadOnly
; move_to: the game often says that a walk did not arrive although the companion stands in front of its target
; (a character or a horse is in the way of its own spot). Within this distance, plus half the size of the target,
; the companion has arrived
float Property WalkCloseUnits = 300.0 AutoReadOnly
; The quest of this mod that makes the companion sit: whoever is in its alias "Sitter" gets a package of the game
; that walks to whatever is in its alias "Seat" and uses it. Scripts cannot seat a character on their own
int Property SitQuestFormId = 0x00000801 AutoReadOnly
string Property OwnPluginFile = "KI_MCP_Gefaehrte.esp" AutoReadOnly
int Property SitAliasSitter = 0 AutoReadOnly
int Property SitAliasSeat = 1 AutoReadOnly
; How long the companion gets to walk to a seat and sit down, and how often the script looks whether it sits
float Property SitTimeoutSeconds = 40.0 AutoReadOnly
float Property SitCheckSeconds = 1.0 AutoReadOnly
; sleep: the same for a bed. The package of the sit quest cannot lay a character down, so there is a second quest
; (KI_MCP_Gefaehrte_SleepQuest) whose alias "Sleeper" carries a package that walks to whatever is in "Bed" and
; sleeps in it. Lying down takes longer than sitting down. Whether a thing is a bed, only the plugin can tell
int Property SleepQuestFormId = 0x0000081E AutoReadOnly
int Property SleepAliasSleeper = 0 AutoReadOnly
int Property SleepAliasBed = 1 AutoReadOnly
float Property SleepTimeoutSeconds = 60.0 AutoReadOnly
int Property SleepStateAsleep = 3 AutoReadOnly
int Property NativeVersionWithSleep = 36 AutoReadOnly
; From this interface version on the SKSE plugin can tell the name of a character's voice
int Property NativeVersionWithVoice = 6 AutoReadOnly
; say: the two lines of this mod the companion can speak (topics in the plugin of this mod). The companion server
; puts the sound of what is to be said where the game looks for the sound of these lines. There are two of them
; because the game may still hold on to the sound file of the line that was spoken last
int Property SayTopicOneFormId = 0x00000804 AutoReadOnly
int Property SayTopicTwoFormId = 0x00000806 AutoReadOnly
; The quest of this mod the two lines belong to. A character can only speak the lines of a quest that is running
int Property SayQuestFormId = 0x00000803 AutoReadOnly
; From this interface version on the SKSE plugin knows where a door leads, and who is in a building the player is not in
int Property NativeVersionWithDoors = 7 AutoReadOnly
; Form type of what a door is made from (Form.GetType as SKSE numbers them)
int Property FormTypeDoor = 29 AutoReadOnly
; The quest of this mod that makes the companion follow someone else than the player: whoever is in its alias "Walker"
; gets a package of the game that follows whoever is in its alias "Leader". Built like the sit quest
int Property LeadQuestFormId = 0x00000808 AutoReadOnly
int Property LeadAliasWalker = 0 AutoReadOnly
int Property LeadAliasLeader = 1 AutoReadOnly
; The quest of this mod for running to something that is no character (a door, a chest, a marker): whoever is in its
; alias "Runner" gets a travel package of the game with "Run" as its speed, to whatever is in its alias "Target".
; The package that follows (lead quest) only follows characters
int Property RunQuestFormId = 0x0000080A AutoReadOnly
int Property RunAliasRunner = 0 AutoReadOnly
int Property RunAliasTarget = 1 AutoReadOnly
; say to another character: how often the script looks whether the companion still faces whom it speaks to
float Property SayFaceCheckSeconds = 0.3 AutoReadOnly
; expression: the looks of the game go from 0 to this number (see Actor.SetExpressionOverride)
int Property HighestMood = 16 AutoReadOnly
; visible: what the companion can see lies within this many degrees to the left and right of where it faces.
; For the player the game itself only counts what is in the view of the camera (see CanSee)
float Property VisibleHalfAngleDegrees = 60.0 AutoReadOnly
; look_at only turns the head, and a head does not turn all the way round. If the target is further to the side
; than this many degrees, the body turns as well
float Property LookTurnDegrees = 70.0 AutoReadOnly
; The animation event that brings a character back to standing normally. It ends a gesture that would go on forever
string Property AnimationEventDefault = "IdleForceDefaultState" AutoReadOnly
; Being drunk is ended by the animation "IdleDrunkStop" of the game, whose event is DrunkStopEvent. The event alone,
; sent together with the default state, did not end it in the game. StateStopSeconds lie between the two now
int Property DrunkStopIdleFormId = 0x000CEFD1 AutoReadOnly
string Property DrunkStopEvent = "DrunkStop" AutoReadOnly
float Property StateStopSeconds = 0.5 AutoReadOnly
; "IdleStop_Loose" of the game: a player reported that playing it ended a drunk animation that would not stop.
; It has no conditions. Its event is LooseStopEvent
int Property LooseStopIdleFormId = 0x0010D9EE AutoReadOnly
string Property LooseStopEvent = "IdleStop" AutoReadOnly

; ------------------------------------------------------------------- protocol
; These strings have to match src/companion/companion_constants.py in the Mantella fork

string Property ROUTE_GAME = "companion" AutoReadOnly
string Property KEY_POLL_ID = "companion_poll_id" AutoReadOnly
string Property KEY_STATE = "companion_state" AutoReadOnly
string Property KEY_RESULTS = "companion_results" AutoReadOnly
string Property KEY_RESULT_OK = "companion_ok" AutoReadOnly
string Property KEY_RESULT_MESSAGE = "companion_message" AutoReadOnly
string Property KEY_REPLY_TYPE = "companion_reply_type" AutoReadOnly
string Property REPLY_TYPE_COMMANDS = "companion_commands" AutoReadOnly
string Property KEY_COMMANDS = "companion_commands" AutoReadOnly
string Property KEY_COMMAND_ID = "companion_command_id" AutoReadOnly
string Property KEY_COMMAND_ACTION = "companion_action" AutoReadOnly
; The ref_id of the target as text, and the same ID as a number cut into its upper and lower 16 bits
string Property KEY_COMMAND_TARGET = "companion_target" AutoReadOnly
string Property KEY_COMMAND_TARGET_HIGH = "companion_target_high" AutoReadOnly
string Property KEY_COMMAND_TARGET_LOW = "companion_target_low" AutoReadOnly
; For report_state: whose inventory the state should carry (see INVENTORY_...), or empty for none
string Property KEY_COMMAND_DETAIL = "companion_detail" AutoReadOnly
; For give and take: how many of the item (0 = all of them)
string Property KEY_COMMAND_COUNT = "companion_count" AutoReadOnly
; For report_state: 1 if the state should carry the things close to the player. KEY_COMMAND_COUNT then says how many
; characters (and things of each kind) it should list at most
string Property KEY_COMMAND_THINGS = "companion_things" AutoReadOnly
; For report_state: 1 if the lists of the state (characters, things, places, quest targets) should be seen from
; the companion instead of from the player
string Property KEY_COMMAND_AROUND = "companion_around" AutoReadOnly
; For report_state: 1 if the state should carry the level, the skills and so on of the player (see BuildPlayerStats)
string Property KEY_COMMAND_STATS = "companion_stats" AutoReadOnly
; For report_state: 1 if the list of characters should only hold those the viewer can see (see CanSee)
string Property KEY_COMMAND_VISIBLE = "companion_visible" AutoReadOnly
; For report_state: 1 if the state should carry what the rays of the plugin find around the companion
string Property KEY_COMMAND_SPACE = "companion_space" AutoReadOnly
; For report_state with companion_space: how far the rays reach in meters (0 = SurroundingsMeters), the direction they
; look into in degrees (-1 = none: all around, beginning straight ahead), 1 if those degrees count from where the
; companion faces (otherwise from north), and over how many degrees the rays fan out around that direction
string Property KEY_COMMAND_SPACE_METERS = "companion_space_meters" AutoReadOnly
string Property KEY_COMMAND_SPACE_DEGREES = "companion_space_degrees" AutoReadOnly
string Property KEY_COMMAND_SPACE_FACING = "companion_space_facing" AutoReadOnly
string Property KEY_COMMAND_SPACE_ANGLE = "companion_space_angle" AutoReadOnly
; For report_state: a name, or a part of one, to look for in the whole loaded area (empty = no search)
string Property KEY_COMMAND_FIND = "companion_find" AutoReadOnly
; say: the animation event that moves the hands of the companion while it talks ("" = none)
string Property KEY_COMMAND_TALK = "companion_talk" AutoReadOnly
; report_state: 1 = the sentences the game lets the companion say on its own are to be cut off (a setting of the server)
string Property KEY_COMMAND_MUTE = "companion_mute" AutoReadOnly
; say, say_talk and say_end: the number the server gave the sentence. say_talk and say_end only count for the
; sentence that was started last
string Property KEY_COMMAND_SAY_NUMBER = "companion_say_number" AutoReadOnly
; say: the number of the look the face takes on while the companion speaks (below 0 = none), and how strong in percent
string Property KEY_COMMAND_FACE = "companion_face" AutoReadOnly
int Property SayMoodStrength = 70 AutoReadOnly
; say in a low voice: 1 in the command (the server has made the sound quieter already), and how strong the look is then
string Property KEY_COMMAND_QUIET = "companion_quiet" AutoReadOnly
int Property QuietMoodStrength = 35 AutoReadOnly
; say: the animation variable of the game that tells how fast a character moves, and below which value it counts as standing
string Property SpeedVariable = "Speed" AutoReadOnly
float Property StandingSpeedLimit = 1.0 AutoReadOnly
; say: a companion that follows someone only counts as standing if it is within SayStillNearUnits of them and
; neither of the two has moved by SayStillMovedUnits within SayStillSampleSeconds
float Property SayStillSampleSeconds = 0.2 AutoReadOnly
float Property SayStillMovedUnits = 12.0 AutoReadOnly
float Property SayStillNearUnits = 450.0 AutoReadOnly
; say: own event that watches a companion that moves its hands while it talks, and ends that as soon as it has to walk
string Property EVENT_SAY_WATCH = "KI_MCP_Gefaehrte_SayWatch" AutoReadOnly
; say to a character other than the player: own event that stops the companion, walks it over if the character is
; further away than SayApproachUnits (at most SayApproachSeconds), turns it and only then lets it speak
string Property EVENT_SAY_APPROACH = "KI_MCP_Gefaehrte_SayApproach" AutoReadOnly
float Property SayApproachUnits = 350.0 AutoReadOnly
float Property SayApproachSeconds = 15.0 AutoReadOnly
float Property SayApproachCheckSeconds = 0.25 AutoReadOnly
float Property SayStopSeconds = 0.5 AutoReadOnly
; The companion turns its whole body to whom it speaks to if that one is further to the side than this
float Property SayTurnDegrees = 15.0 AutoReadOnly
; How long after the end of the sound the eyes, face and stance go back (as the server does with say_end)
float Property SayEndExtraSeconds = 0.4 AutoReadOnly
; say: how long the sound of the sentence is in milliseconds (0 = not known)
string Property KEY_COMMAND_SAY_MS = "companion_say_ms" AutoReadOnly
; move_to: a plain walk counts as done once the companion stands this close to where it was to stop. The call of the
; game that does the walk (PathToReference) does not always come back after the companion has arrived
float Property WalkArrivedUnits = 210.0 AutoReadOnly
; run: 1 in the command = run instead of walk (move_to, move, enter, follow)
string Property KEY_COMMAND_RUN = "companion_run" AutoReadOnly
; run: why the companion is in the alias "Walker" of the lead quest although it follows nobody because of follow with
; a target. The package of that quest makes it run after whoever or whatever is in the alias "Leader":
; the first stretch of a walk, follow with run, or catching up with the player on its own
int Property RunModeNone = 0 AutoReadOnly
int Property RunModeWalk = 1 AutoReadOnly
int Property RunModeFollow = 2 AutoReadOnly
int Property RunModeCatchUp = 3 AutoReadOnly
; run: a walk is run until the companion is this close to where it goes, the rest it walks as always.
; Every RunCheckSeconds the script looks how far it still is. If it has not come RunProgressUnits closer
; RunStallChecks times in a row, the running is given up and it walks
float Property RunNearUnits = 350.0 AutoReadOnly
float Property RunCheckSeconds = 0.5 AutoReadOnly
float Property RunProgressUnits = 30.0 AutoReadOnly
int Property RunStallChecks = 5 AutoReadOnly
; follow: own event that looks every FollowWatchSeconds whether the companion has fallen behind the player.
; Further away than CatchUpStartUnits it runs until it is within CatchUpDoneUnits
string Property EVENT_FOLLOW_WATCH = "KI_MCP_Gefaehrte_FollowWatch" AutoReadOnly
float Property FollowWatchSeconds = 1.0 AutoReadOnly
float Property CatchUpStartUnits = 700.0 AutoReadOnly
float Property CatchUpDoneUnits = 300.0 AutoReadOnly
string Property INVENTORY_OWN = "own" AutoReadOnly
string Property INVENTORY_PLAYER = "player" AutoReadOnly
string Property INVENTORY_BOTH = "both" AutoReadOnly
; What the dead character carries that the target of the report_state command names
string Property INVENTORY_CORPSE = "corpse" AutoReadOnly
; For loot: the ID of the one item to take from the body, cut in two like the target. Both 0 = everything.
; For gesture: the ID of the animation to play (an "Idle" of the game). Both 0 = end the gesture
string Property KEY_COMMAND_ITEM_HIGH = "companion_item_high" AutoReadOnly
string Property KEY_COMMAND_ITEM_LOW = "companion_item_low" AutoReadOnly
string Property ACTION_REPORT_STATE = "report_state" AutoReadOnly
string Property ACTION_FOLLOW = "follow" AutoReadOnly
string Property ACTION_WAIT = "wait" AutoReadOnly
string Property ACTION_ATTACK = "attack" AutoReadOnly
string Property ACTION_STAND_DOWN = "stand_down" AutoReadOnly
string Property ACTION_FLEE = "flee" AutoReadOnly
string Property ACTION_MOVE_TO = "move_to" AutoReadOnly
string Property ACTION_EQUIP = "equip" AutoReadOnly
string Property ACTION_UNEQUIP = "unequip" AutoReadOnly
string Property ACTION_GIVE = "give" AutoReadOnly
string Property ACTION_TAKE = "take" AutoReadOnly
; drop: the companion lets items of its own fall to the ground where it stands, one or several like give
string Property ACTION_DROP = "drop" AutoReadOnly
string Property ACTION_LOOT = "loot" AutoReadOnly
; store: the companion walks to a container and puts items of its own into it, several like give (from protocol 27 on)
string Property ACTION_STORE = "store" AutoReadOnly
; Riding. claim_horse: the horse named as the target is the companion's own from now on. mount: the companion gets on
; its horse and rides after the player. dismount: it gets off. ride_lock: with "on" in the detail the companion no
; longer mounts and dismounts when the player does, with "off" it does again
string Property ACTION_CLAIM_HORSE = "claim_horse" AutoReadOnly
; release_horse: the companion gives a horse back that it took with claim_horse
string Property ACTION_RELEASE_HORSE = "release_horse" AutoReadOnly
; The horse of the companion belongs to a faction of this mod that the player and the companion are both in: the
; game lets a character ride a horse it owns, and the player can still ride it without stealing it
int Property HorseFactionFormId = 0x00000818 AutoReadOnly
; mood: the faction of this mod whose rank tells how the companion feels (not in it = no mood). Open Animation
; Replacer gives a character with a rank the walk and the stance of that mood, from the animation files build.py
; copies into the mod (folder OpenAnimationReplacer\KI MCP Stimmungen). The ranks are MOODS in companion_constants.py
int Property MoodFactionFormId = 0x00000825 AutoReadOnly
; "PlayerFaction" of the game: a horse the player bought belongs to it
int Property PlayerFactionFormId = 0x00000DB1 AutoReadOnly
string Property ACTION_MOUNT = "mount" AutoReadOnly
string Property ACTION_DISMOUNT = "dismount" AutoReadOnly
string Property ACTION_RIDE_LOCK = "ride_lock" AutoReadOnly
string Property RIDE_LOCK_OFF = "off" AutoReadOnly
; rename_horse: the horse that is the target (without one the companion's own) gets the name in the detail.
; The game mod remembers up to NamedHorseCount horses it renamed and gives them their name back if the game lost it
string Property ACTION_RENAME_HORSE = "rename_horse" AutoReadOnly
int Property NamedHorseCount = 10 AutoReadOnly
; call_horse: whom the horse runs to, if the detail names someone. Without it every horse runs to its owner
string Property CALL_TO_PLAYER = "player" AutoReadOnly
string Property CALL_TO_COMPANION = "you" AutoReadOnly
; Riding somewhere: the riding package follows whatever is in the alias "Leader", so the companion rides to a target
; and stays near it by having the target put there. Without run it is also put into the alias "WalkRider" of a second
; quest, whose package is the same without a fixed speed and has the higher priority
int Property RideWalkQuestFormId = 0x00000813 AutoReadOnly
int Property RideWalkAliasRider = 0 AutoReadOnly
int Property RideWalkAliasLeader = 1 AutoReadOnly
; passive with "full" in the saddle (a test): a character gets off its horse when a fight begins. To see whether a
; package that ignores fights keeps it seated, a third quest has the riding package once more, with the flag
; "Ignore Combat" and with the highest priority of the riding quests. The companion is in its alias "CalmRider"
; while it does not fight at all and rides after the player (see UpdateRideCalm)
int Property RideCalmQuestFormId = 0x00000823 AutoReadOnly
int Property RideCalmAliasRider = 0 AutoReadOnly
int Property RideCalmAliasLeader = 1 AutoReadOnly
; A rider counts as arrived once it is this close to where it rides to (the riding package stops a bit before that)
float Property RideArrivedUnits = 900.0 AutoReadOnly
; Riding to a thing or a spot: the follow package of the horse quest only follows characters, so a travel package
; with "Ride Horse if possible?" takes the rider there. Its quest has a rider that gallops (alias 0), the target
; (alias 1) and a rider that goes slowly (alias 2)
int Property RideTravelQuestFormId = 0x00000815 AutoReadOnly
int Property RideTravelAliasRider = 0 AutoReadOnly
int Property RideTravelAliasTarget = 1 AutoReadOnly
int Property RideTravelAliasWalker = 2 AutoReadOnly
; The rider has arrived when it is this close. That is further out than where the travel package ends (150 units):
; a travel package that ends may make its rider get off
float Property RideHoldUnits = 450.0 AutoReadOnly
float Property RideWatchSeconds = 0.25 AutoReadOnly
float Property RideWatchLongestSeconds = 180.0 AutoReadOnly
; A rider that has moved less than RideStillUnits per look for RideStillSeconds, after at least RideStartSeconds,
; does not get any closer (the target stands where a horse cannot go): it has arrived as far as it can
float Property RideStillUnits = 10.0 AutoReadOnly
float Property RideStillSeconds = 3.0 AutoReadOnly
float Property RideStartSeconds = 4.0 AutoReadOnly
string Property EVENT_RIDE_WATCH = "KI_MCP_Gefaehrte_RideWatch" AutoReadOnly
; Getting off: the game sometimes leaves a character in the saddle although it was told to get off. So the script
; looks again after this long, tells it again up to DismountTryCount times, and before try number DismountResetTry
; it resets the mind of the character (what the console command resetai does)
float Property DismountHelpSeconds = 1.5 AutoReadOnly
float Property DismountResetSeconds = 0.5 AutoReadOnly
int Property DismountTryCount = 4 AutoReadOnly
int Property DismountResetTry = 3 AutoReadOnly
string Property EVENT_DISMOUNT_HELP = "KI_MCP_Gefaehrte_DismountHelp" AutoReadOnly
; say: how loud the game takes what the companion says, for characters that listen for enemies (0 to 100,
; see ObjectReference.CreateDetectionEvent). In a low voice it makes no noise at all
string Property KEY_COMMAND_LOUD = "companion_loud" AutoReadOnly
int Property SayNoiseNormal = 40 AutoReadOnly
int Property SayNoiseLoud = 100 AutoReadOnly
; With every request to the server: whether the companion is in the middle of something that takes time, and how
; many things it started have failed. The server needs both for commands that wait for each other
string Property KEY_BUSY = "companion_busy" AutoReadOnly
string Property KEY_FAILS = "companion_fails" AutoReadOnly
; gesture: the event that ends the animation, the animation for sitting (ID in two halves, its event, the event that
; ends it) and 1 if the gesture is a state that stays on until it is ended. KEY_COMMAND_TALK carries the event of the
; animation for standing: it is sent if the game refuses to play the animation by its ID
string Property KEY_COMMAND_STOP_EVENT = "companion_stop_event" AutoReadOnly
string Property KEY_COMMAND_SIT_ITEM_HIGH = "companion_sit_item_high" AutoReadOnly
string Property KEY_COMMAND_SIT_ITEM_LOW = "companion_sit_item_low" AutoReadOnly
string Property KEY_COMMAND_SIT_EVENT = "companion_sit_event" AutoReadOnly
string Property KEY_COMMAND_SIT_STOP_EVENT = "companion_sit_stop_event" AutoReadOnly
string Property KEY_COMMAND_GESTURE_STATE = "companion_gesture_state" AutoReadOnly
; How an animation got played: by its ID, or by its event because the game refused the ID
string Property GestureWayIdle = "idle" AutoReadOnly
string Property GestureWayEvent = "event" AutoReadOnly
; equip on a drink or on food plays an animation with it. Drinks and potions are told by the sound of using them
; (ITMPotionUse of Skyrim.esm). The animations for standing and for sitting on a chair, with their events
int Property DrinkSoundFormId = 0x000B6435 AutoReadOnly
int Property IdleDrinkFormId = 0x000FD68B AutoReadOnly
string Property IdleDrinkEvent = "IdleDrink" AutoReadOnly
int Property IdleDrinkPotionFormId = 0x000D33B0 AutoReadOnly
string Property IdleDrinkPotionEvent = "IdleDrinkPotion" AutoReadOnly
int Property ChairDrinkFormId = 0x00065D07 AutoReadOnly
string Property ChairDrinkEvent = "ChairDrinkingStart" AutoReadOnly
int Property IdleEatFormId = 0x00064100 AutoReadOnly
string Property IdleEatEvent = "idleEatingStandingStart" AutoReadOnly
int Property ChairEatFormId = 0x00065D06 AutoReadOnly
string Property ChairEatEvent = "ChairEatingStart" AutoReadOnly
string Property ChairEatStopEvent = "ChairEatingStop" AutoReadOnly
; call_horse: the horse of the companion or the horse of the player runs to the player and stays there
string Property ACTION_CALL_HORSE = "call_horse" AutoReadOnly
; The quest that knows the horse of the player: the alias "PlayersHorse" holds the horse the player rode last
; and keeps it where it is left
int Property PlayerHorseQuestFormId = 0x0000080F AutoReadOnly
int Property PlayerHorseAliasHorse = 0 AutoReadOnly
; The quest for calling a horse: the alias "CalledHorse" has a package that runs to the alias "CallTarget" (the player).
; Its priority is above the quests that make the horses stay
int Property HorseCallQuestFormId = 0x00000811 AutoReadOnly
int Property HorseCallAliasHorse = 0 AutoReadOnly
int Property HorseCallAliasTarget = 1 AutoReadOnly
; A called horse has arrived once it is this close to the player. The watch looks every HorseCallWatchSeconds and
; gives up after HorseCallMaxSeconds. A horse that is not in the loaded area is put HorseCallBesideUnits beside the player
float Property HorseCallDoneUnits = 350.0 AutoReadOnly
float Property HorseCallWatchSeconds = 1.0 AutoReadOnly
int Property HorseCallMaxSeconds = 60 AutoReadOnly
float Property HorseCallBesideUnits = 200.0 AutoReadOnly
string Property EVENT_HORSE_CALL = "KI_MCP_Gefaehrte_HorseCall" AutoReadOnly
; The quest for riding: the alias "Rider" has a package that follows the player on horseback, the alias
; "FollowersHorse" holds the horse of the companion and keeps it where it is left, the alias "Leader" holds the player
int Property HorseQuestFormId = 0x0000080C AutoReadOnly
int Property HorseAliasRider = 0 AutoReadOnly
int Property HorseAliasHorse = 1 AutoReadOnly
int Property HorseAliasLeader = 2 AutoReadOnly
; What the game calls a horse (a keyword of its race)
string Property HorseKeyword = "ActorTypeHorse" AutoReadOnly
; A horse that is further away than this when the companion is to mount is put next to the companion,
; HorseBesideUnits to its side. A moment later the companion is told to get on, if it has not done so on its own
float Property HorseSummonUnits = 512.0 AutoReadOnly
; A companion that is to ride but is not in the saddle, with its horse further away than this (about 43 meters),
; is on foot for good: it arrived somewhere without the horse (see EndImpossibleRide)
float Property RideLostUnits = 3000.0 AutoReadOnly
float Property HorseBesideUnits = 100.0 AutoReadOnly
float Property MountHelpSeconds = 2.0 AutoReadOnly
; mount: the watch looks every MountWatchSeconds. A companion that is not in the saddle and has moved less than
; MountStuckUnits in a look for MountStuckSeconds is stuck: once, the horse is put beside it and it is told to get
; on again. If it is stuck again after that, or not up after MountLongestSeconds, mount has failed
float Property MountWatchSeconds = 1.0 AutoReadOnly
float Property MountStuckUnits = 25.0 AutoReadOnly
float Property MountStuckSeconds = 4.0 AutoReadOnly
float Property MountLongestSeconds = 40.0 AutoReadOnly
; A horse in the loaded area is walked to, however far away it stands, so the walk gets a time of its own:
; MountLongestSeconds only counts while the companion is within HorseSummonUnits of the horse
float Property MountWalkLongestSeconds = 150.0 AutoReadOnly
string Property EVENT_MOUNT_HELP = "KI_MCP_Gefaehrte_MountHelp" AutoReadOnly
; From interface version 14 on the SKSE plugin tells which horse a character rides (GetMount)
int Property NativeVersionWithMount = 14 AutoReadOnly
; From interface version 15 on the SKSE plugin can leave out the places and doors the viewer cannot see (GetVisiblePlaces)
int Property NativeVersionWithSight = 15 AutoReadOnly
; From interface version 16 on the SKSE plugin counts what a dead character carries (GetLootCount), and it tells
; with the things around how many items a container holds
int Property NativeVersionWithLoot = 16 AutoReadOnly
; From interface version 17 on the SKSE plugin keeps what happens in the game with the time it happened (TickEvents,
; TakeEvents, TakeUrgentEvents) and hands out the text of a book page by page (GetBookText)
int Property NativeVersionWithEvents = 17 AutoReadOnly
; From interface version 38 on the plugin is told with every look of the follow watch whether the companion is to
; follow the player (TickWatch instead of TickEvents), and every HorseWatchRounds looks which horses to watch over
; (SetWatchedHorses). See KI_MCP_Gefaehrte_Native.psc
int Property NativeVersionWithWatch = 38 AutoReadOnly
int Property HorseWatchRounds = 20 AutoReadOnly
; At most this many events go to the server with one state
int Property MaxEventLines = 40 AutoReadOnly
; With a request to the server, if there are any: the urgent events since the request before (a fight begins,
; someone dies), one text per event as the plugin writes them
string Property KEY_EVENTS = "companion_events" AutoReadOnly
; The AI can wait for something to happen (the tool WAIT_FOR_EVENT of the server). While it does, every reply of the
; server carries KEY_WATCH = 1, and every request that carries no state then tells all that happened since the
; request before: all events under KEY_EVENTS (not only the urgent ones), what the characters around said under
; KEY_HEARD (built like "heard" of a state) and what became of what the companion started under KEY_REPORT
string Property KEY_WATCH = "companion_watch" AutoReadOnly
string Property KEY_HEARD = "companion_heard" AutoReadOnly
string Property KEY_REPORT = "companion_report" AutoReadOnly
; For report_state: the ID of a book to read, as text and cut in two like the target, and the page of it (from 1).
; The state then carries that page under "book" and the ID that was asked for under "book_for"
string Property KEY_COMMAND_READ = "companion_read" AutoReadOnly
string Property KEY_COMMAND_READ_HIGH = "companion_read_high" AutoReadOnly
string Property KEY_COMMAND_READ_LOW = "companion_read_low" AutoReadOnly
string Property KEY_COMMAND_READ_PAGE = "companion_read_page" AutoReadOnly
; sneak: the game makes a follower sneak whenever the player sneaks. With "on" in the detail the companion sneaks
; whatever the player does, with "off" it walks upright whatever the player does, with anything else ("auto") it
; goes back to doing as the player does
string Property ACTION_SNEAK = "sneak" AutoReadOnly
; passive: with 'on' the companion starts no fight of its own accord (the game calls that unaggressive: its
; aggression is set to 0), but follows as always. 'off' gives it back the aggression it had. The state tells
; "companion_passive" while it is on. An attack with a target still starts a fight
string Property ACTION_PASSIVE = "passive" AutoReadOnly
string Property PASSIVE_OFF = "off" AutoReadOnly
; passive with "full": the companion does not fight at all, not even when it is hit. No script can tell a character
; that. The game does it with packages that take the place of fighting ("combat override"): whoever is in the alias
; "Calm" of the quest KI_MCP_Gefaehrte_CalmQuest follows whoever is in its alias "Leader" while a fight is on.
; The state tells "companion_passive" 2 instead of 1 meanwhile. An attack the AI asks for ends it
string Property PASSIVE_FULL = "full" AutoReadOnly
int Property CalmQuestFormId = 0x00000820 AutoReadOnly
int Property CalmAliasCalm = 0 AutoReadOnly
int Property CalmAliasLeader = 1 AutoReadOnly
string Property AggressionValue = "Aggression" AutoReadOnly
; attack with the detail "hold": the companion stays where it stands and fights from there. The game runs a fight
; by itself; the only say a mod has is a package made from the game's template HoldPosition that overrides combat.
; Such a package hangs on the alias "Holder" of the hold quest. It names the alias "Spot" (a marker nobody sees,
; put where the companion stands) and a small radius as the place to stay at. The game only keeps a character there
; that has something that reaches far (bow, crossbow, staff, spell): one without runs to its target all the same.
; The quest has a higher priority than the follower quest of the game, whose own package of that kind keeps a
; follower near the player in a fight. The state tells "companion_holding" while the companion holds its spot
string Property ATTACK_HOLD = "hold" AutoReadOnly
int Property HoldQuestFormId = 0x0000081B AutoReadOnly
int Property HoldAliasHolder = 0 AutoReadOnly
int Property HoldAliasSpot = 1 AutoReadOnly
; What GetEquippedItemType tells for a hand that holds something that reaches far
int Property ItemTypeBow = 7 AutoReadOnly
int Property ItemTypeStaff = 8 AutoReadOnly
int Property ItemTypeSpell = 9 AutoReadOnly
int Property ItemTypeCrossbow = 12 AutoReadOnly
; cover: the companion runs to a spot none of its enemies can see and keeps to it, like after attack with "hold"
; (same marker, same quest). The plugin finds the spot (see RequestCover in KI_MCP_Gefaehrte_Native.psc): within
; CoverRadiusMeters, at least CoverEnemyMeters away from every enemy. The search runs on the main thread of the game,
; so the script asks for its result every CoverResultWaitSeconds, at most CoverResultTries times.
; While the companion stands in its cover the follow watch asks the plugin once a second whether it was hit or an
; enemy that sees it came closer than CoverNearMeters. Then it runs to the next cover by itself and the AI is told,
; but not more often than every CoverMoveSeconds and at most CoverMoveLimit times per command.
; The state tells "companion_covering" while it keeps to a cover
string Property ACTION_COVER = "cover" AutoReadOnly
int Property NativeVersionWithCover = 27 AutoReadOnly
int Property CoverRadiusMeters = 14 AutoReadOnly
int Property CoverEnemyMeters = 4 AutoReadOnly
int Property CoverNearMeters = 6 AutoReadOnly
float Property CoverResultWaitSeconds = 0.1 AutoReadOnly
int Property CoverResultTries = 20 AutoReadOnly
float Property CoverMoveSeconds = 6.0 AutoReadOnly
int Property CoverMoveLimit = 4 AutoReadOnly
; What the plugin tells about a search: the places in its list, and what the first number means
int Property CoverValueCount = 5 AutoReadOnly
int Property CoverPlaceOfResult = 0 AutoReadOnly
int Property CoverPlaceOfEast = 1 AutoReadOnly
int Property CoverPlaceOfNorth = 2 AutoReadOnly
int Property CoverPlaceOfHeight = 3 AutoReadOnly
int Property CoverPlaceOfEnemies = 4 AutoReadOnly
int Property CoverResultFound = 1 AutoReadOnly
int Property CoverResultHere = 2 AutoReadOnly
int Property CoverResultNone = 0 AutoReadOnly
int Property CoverResultNoEnemy = -1 AutoReadOnly
string Property SNEAK_ON = "on" AutoReadOnly
string Property SNEAK_OFF = "off" AutoReadOnly
int Property SneakModeAuto = 0 AutoReadOnly
int Property SneakModeOn = 1 AutoReadOnly
int Property SneakModeOff = 2 AutoReadOnly
; sneak: how long after the command the script looks whether the companion crouches or stands as it was told
float Property SneakCheckSeconds = 0.6 AutoReadOnly
; From interface version 18 on the SKSE plugin can force a character into or out of sneaking (SetForceSneak), let it
; cast the spell in its right hand the way the game does (StartHandCast, EndHandCast, GetHandCastState), and list
; an inventory in one go (GetInventoryLines)
int Property NativeVersionWithActions = 18 AutoReadOnly
; From interface version 41 on the SKSE plugin can make a character press and let go of the attack button whatever it
; holds (StartAttack, EndAttack), tell what the game said to that (GetAttackActionResult), and tell how far a
; character is with an attack (GetAttackState)
int Property NativeVersionWithAttack = 41 AutoReadOnly
; From interface version 42 on the SKSE plugin can send the arrows of a character to a target (SetArrowTarget,
; GetAimedArrowCount). Without a target an arrow flies straight ahead: in a test it hit the player in front
int Property NativeVersionWithArrowAim = 42 AutoReadOnly
; From interface version 43 on the plugin tells what the aiming saw (GetArrowAimNotes)
int Property NativeVersionWithArrowNotes = 43 AutoReadOnly
; From interface version 19 on the SKSE plugin can say whom a character looks at while it speaks (SetTalkTarget).
; The game puts the player there for every line spoken with Actor.Say, and that comes before what Actor.SetLookAt sets
int Property NativeVersionWithTalkTarget = 19 AutoReadOnly
; From this version on the plugin finds the spells that heal, knows what a merchant offers and at which price,
; and keeps quests and what the companion spots among its events
int Property NativeVersionWithTrade = 20 AutoReadOnly
; From this version on the plugin answers in one go what the script asked the game one by one for the state: the
; characters around (GetNearbyValues) and the plain facts about the player and the companion (GetActorNumbers).
; A script waits for the next picture of the game with nearly every question, which made a state take six seconds
int Property NativeVersionWithQuickState = 21 AutoReadOnly
; How many numbers GetActorNumbers returns (see there for what they are)
int Property ActorNumberCount = 14 AutoReadOnly
; From this version on the plugin tells whether the target of a command is really there: the game keeps characters
; it does not show (disabled, without a body, hidden, in another place)
int Property NativeVersionWithPresence = 22 AutoReadOnly
; say to a character: the number of the look that character's face takes on while the companion speaks to it
; (below 0 = none), and how strong it is. The character also keeps its eyes on the companion for that long
string Property KEY_COMMAND_LISTENER_FACE = "companion_listener_face" AutoReadOnly
int Property ListenerMoodStrength = 70 AutoReadOnly
; A character the companion speaks to also turns its whole body to the companion, but only if it really stands (see
; IsStandingIdle) and the companion is further to its side than this. Otherwise only its head turns
float Property ListenerTurnDegrees = 30.0 AutoReadOnly
; From this version on the plugin finds the loose things around for pick_up with 'all' (FindLooseItems), tells what a
; character holds in one go (GetHandNames), remembers which menus were open (TakeMenuLines), and GetActorNumbers
; returns ActorNumberCountWithSeat numbers: the last two tell whether the character rides and whether it sits
int Property NativeVersionWithCollecting = 23 AutoReadOnly
int Property ActorNumberCountWithSeat = 16 AutoReadOnly
; Whether a character rides, as AddSeatToState is told it: 0 = not known, it asks the game itself
int Property RideStateOnFoot = 1 AutoReadOnly
int Property RideStateRiding = 2 AutoReadOnly
; The menus that were open since the request before, for the log of the server: per menu its name, a tab and how
; long it was open in milliseconds (see TakeMenuLines in the plugin)
string Property KEY_MENUS = "companion_menus" AutoReadOnly
; pick_up with several things. KEY_COMMAND_ITEMS carries ValuesPerPickUp numbers per thing then: the upper and the
; lower half of its ref ID. KEY_COMMAND_PICK_ALL above 0 means: everything loose within that many meters around the
; target, or around the companion without a target; KEY_COMMAND_PICK_FILTER names the kind then ("" = everything,
; see FindLooseItems in the plugin). The companion walks to the nearest thing, bends down once and takes every
; thing of the list that lies within PickUpReachUnits of it, then walks on to the nearest of the rest.
; At most PickUpMaxItems things per command; the answer names at most PickUpNamedKinds different ones
string Property KEY_COMMAND_PICK_ALL = "companion_pick_all" AutoReadOnly
string Property KEY_COMMAND_PICK_FILTER = "companion_pick_filter" AutoReadOnly
string Property PICK_FILTER_NO_CLUTTER = "no_clutter" AutoReadOnly
int Property ValuesPerPickUp = 2 AutoReadOnly
float Property PickUpReachUnits = 250.0 AutoReadOnly
int Property PickUpMaxItems = 30 AutoReadOnly
int Property PickUpNamedKinds = 12 AutoReadOnly
; From this version on the plugin answers what goes along with every state in one go (GetWholeState, see there):
; a list of numbers and a list of texts (GetWholeStateTexts), which go to the server under these two names. The
; server unpacks them into the entries the state always had. What the plugin cannot tell, this script asks the game
; as before and hands in (see BuildQuickState). The places in the lists below are the same as in plugin.cpp
; (STATE_OPTION_..., STATE_FORM_..., STATE_HEAD_...) and must be kept the same there
int Property NativeVersionWithWholeState = 24 AutoReadOnly
string Property KEY_QUICK_NUMBERS = "quick_numbers" AutoReadOnly
string Property KEY_QUICK_TEXTS = "quick_texts" AutoReadOnly
int Property StateOptionProtocol = 0 AutoReadOnly
int Property StateOptionListLimit = 1 AutoReadOnly
int Property StateOptionMute = 2 AutoReadOnly
int Property StateOptionHearing = 3 AutoReadOnly
int Property StateOptionPlayerHealth = 4 AutoReadOnly
int Property StateOptionPlayerSitState = 5 AutoReadOnly
int Property StateOptionPlayerSleepState = 6 AutoReadOnly
int Property StateOptionCompanionHealth = 7 AutoReadOnly
int Property StateOptionCompanionSitState = 8 AutoReadOnly
int Property StateOptionCompanionRuns = 9 AutoReadOnly
int Property StateOptionRideHold = 10 AutoReadOnly
int Property StateOptionFleeing = 11 AutoReadOnly
int Property StateOptionKeepsWeaponAway = 12 AutoReadOnly
int Property StateOptionSneakMode = 13 AutoReadOnly
int Property StateOptionAutoHealPercent = 14 AutoReadOnly
int Property StateOptionLeadState = 15 AutoReadOnly
int Property StateOptionRideLocked = 16 AutoReadOnly
int Property StateOptionMaxQuests = 17 AutoReadOnly
int Property StateOptionMaxQuestTargets = 18 AutoReadOnly
int Property StateOptionPlaceRadius = 19 AutoReadOnly
int Property StateOptionMaxPlaceMarkers = 20 AutoReadOnly
int Property StateOptionMaxPlaceDoors = 21 AutoReadOnly
int Property StateOptionTrapRadius = 22 AutoReadOnly
int Property StateOptionMaxTraps = 23 AutoReadOnly
int Property StateOptionMaxHeardLines = 24 AutoReadOnly
int Property StateOptionMaxEventLines = 25 AutoReadOnly
int Property StateOptionIndoorRadius = 26 AutoReadOnly
int Property StateOptionOutdoorRadius = 27 AutoReadOnly
int Property StateOptionAliasRider = 28 AutoReadOnly
int Property StateOptionAliasHorse = 29 AutoReadOnly
int Property StateOptionAliasPlayerHorse = 30 AutoReadOnly
int Property StateOptionAliasCalledHorse = 31 AutoReadOnly
; From this version on the plugin also builds a state with 'visible' in one go, if the companion is the viewer:
; it lists whom the companion sees within VisibleHalfAngleDegrees to the left and right with nothing solid in
; between, whom it has close by and whom it hears (see GetSenseOf in plugin.cpp). What the player sees, the game
; tells by its camera, so that stays with BuildState
int Property NativeVersionWithSenses = 25 AutoReadOnly
int Property StateOptionVisible = 32 AutoReadOnly
int Property StateOptionVisibleHalfAngle = 33 AutoReadOnly
; From this version on the plugin also works out what this script used to ask the game for every state: health in
; percent, sitting and sleeping, running. StateOptionPluginFacts tells it which of them to fill in itself
; (StateFact...). Nothing here can prove that it tells the same as the game tells a script, so this script checks:
; in the first state after loading and in every FactsCheckEvery-th one it asks the game as before and compares
; with what the plugin worked out (it hands that back in the first numbers, StateHeadPlayerHealth and so on).
; What differs FactsMismatchLimit times in a row is asked for by this script again until the game is loaded anew,
; and every difference is sent to the server for its log ("plugin_mismatch")
int Property NativeVersionWithFacts = 26 AutoReadOnly
int Property StateOptionPluginFacts = 34 AutoReadOnly
int Property StateFactHealth = 1 AutoReadOnly
int Property StateFactSitting = 2 AutoReadOnly
int Property StateFactRunning = 4 AutoReadOnly
int Property StateHeadPlayerHealth = 5 AutoReadOnly
int Property StateHeadPlayerSitState = 6 AutoReadOnly
int Property StateHeadPlayerSleepState = 7 AutoReadOnly
int Property StateHeadCompanionHealth = 8 AutoReadOnly
int Property StateHeadCompanionSitState = 9 AutoReadOnly
int Property StateHeadCompanionRuns = 10 AutoReadOnly
int Property FactsCheckEvery = 20 AutoReadOnly
int Property FactsMismatchLimit = 2 AutoReadOnly
; Health may differ by this many percent: time passes between the question of the plugin and the one of the script
int Property FactsHealthSlack = 2 AutoReadOnly
int Property StateFormWalkTarget = 0 AutoReadOnly
int Property StateFormRideTarget = 1 AutoReadOnly
int Property StateFormLookTarget = 2 AutoReadOnly
int Property StateFormLeader = 3 AutoReadOnly
int Property StateFormRideLeader = 4 AutoReadOnly
int Property StateFormHorseQuest = 5 AutoReadOnly
int Property StateFormPlayerHorseQuest = 6 AutoReadOnly
int Property StateFormHorseCallQuest = 7 AutoReadOnly
; The first numbers of what GetWholeState returns are for this script: how many of them there are, whether the
; player and the companion ride, and whether a horse has lost the name this script gave it
int Property StateHeadLength = 0 AutoReadOnly
int Property StateHeadPlayerRides = 1 AutoReadOnly
int Property StateHeadCompanionRides = 2 AutoReadOnly
int Property StateHeadPlayerHorseNameLost = 3 AutoReadOnly
int Property StateHeadOwnHorseNameLost = 4 AutoReadOnly
int Property StateHeadCount = 5 AutoReadOnly
; Behind them comes the block of the two times: its number, how many (2), then the times. This script writes how
; long the whole state took into the first of them
int Property StateTimeOffset = 2 AutoReadOnly
; report_state: what the state should carry, as one list of numbers instead of one entry each, because every entry
; this script reads costs it a picture of the game. Servers from protocol 16 on send both. The flags at the end tell
; whether the texts that belong to it are worth reading at all
string Property KEY_COMMAND_STATE_OPTIONS = "companion_state_options" AutoReadOnly
int Property WantedOptionListLimit = 0 AutoReadOnly
int Property WantedOptionThings = 1 AutoReadOnly
int Property WantedOptionAround = 2 AutoReadOnly
int Property WantedOptionStats = 3 AutoReadOnly
int Property WantedOptionVisible = 4 AutoReadOnly
int Property WantedOptionSpace = 5 AutoReadOnly
int Property WantedOptionSpaceMeters = 6 AutoReadOnly
int Property WantedOptionSpaceDegrees = 7 AutoReadOnly
int Property WantedOptionSpaceFacing = 8 AutoReadOnly
int Property WantedOptionSpaceAngle = 9 AutoReadOnly
int Property WantedOptionReadHigh = 10 AutoReadOnly
int Property WantedOptionReadLow = 11 AutoReadOnly
int Property WantedOptionReadPage = 12 AutoReadOnly
int Property WantedOptionMute = 13 AutoReadOnly
; 1 = build this state the old way, question by question (the server compares the two ways with it)
int Property WantedOptionSlow = 14 AutoReadOnly
int Property WantedOptionTargetHigh = 15 AutoReadOnly
int Property WantedOptionTargetLow = 16 AutoReadOnly
int Property WantedOptionHasInventory = 17 AutoReadOnly
int Property WantedOptionHasFind = 18 AutoReadOnly
int Property WantedOptionHasFilter = 19 AutoReadOnly
int Property WantedOptionHasRead = 20 AutoReadOnly
int Property WantedOptionCount = 21 AutoReadOnly
; view: a newer server adds how many columns and rows the picture in front of the companion is to have (0 = none).
; The plugin makes it (see GetView in KI_MCP_Gefaehrte_Native.psc), over ViewDegrees from left to right. The state
; carries its numbers as "view" and the names of its legend as "view_names"
int Property WantedOptionViewColumns = 21 AutoReadOnly
int Property WantedOptionViewRows = 22 AutoReadOnly
int Property NativeVersionWithView = 28 AutoReadOnly
; sight: how far the companion sees, by the weather, the time of day and the light (see UpdateSight in
; KI_MCP_Gefaehrte_Native.psc). It is asked for with every state that is about what the companion sees ('visible'
; from the companion, 'space', 'view'), goes to the server as "sight", and the plugin keeps to it by itself
int Property NativeVersionWithSightRange = 32 AutoReadOnly
int Property ViewDegrees = 120 AutoReadOnly
; heights: how much higher or lower than the viewer the characters and things of a state stand (see TakeHeights in
; KI_MCP_Gefaehrte_Native.psc). Goes to the server as "heights"
int Property NativeVersionWithHeights = 35 AutoReadOnly
; lead: the companion walks ahead to a target like move_to, but stops while the player is further behind than
; LeadFarUnits and goes on once the player is within LeadNearUnits. It gives up after LeadGiveUpSeconds of waiting.
; At the end it follows the player again
string Property ACTION_LEAD = "lead" AutoReadOnly
string Property EVENT_LEAD_WATCH = "KI_MCP_Gefaehrte_LeadWatch" AutoReadOnly
float Property LeadFarUnits = 1050.0 AutoReadOnly
float Property LeadNearUnits = 560.0 AutoReadOnly
float Property LeadWatchSeconds = 1.0 AutoReadOnly
float Property LeadGiveUpSeconds = 120.0 AutoReadOnly
float Property LeadArrivedUnits = 400.0 AutoReadOnly
int Property LeadStateWalking = 1 AutoReadOnly
int Property LeadStateWaiting = 2 AutoReadOnly
; auto_heal: the companion heals the player, or itself, when the health of one of them is below a part of the
; whole (AutoHealPercent unless the AI names another). Only with a spell it knows, and for its magicka.
; detail: "off", or anything else for on; the count is the percent (0 = leave it as it is)
string Property ACTION_AUTO_HEAL = "auto_heal" AutoReadOnly
string Property AUTO_HEAL_OFF = "off" AutoReadOnly
int Property AutoHealPercent = 40 AutoReadOnly
float Property AutoHealPauseSeconds = 6.0 AutoReadOnly
float Property AutoHealUnits = 1400.0 AutoReadOnly
; buy and sell: the companion trades with a merchant without the menu of the game. The target is the merchant,
; the item comes like the one of loot, the count is how many (0 = all there are).
; "merchant" as the inventory of report_state: what the merchant in the target offers (see AddMerchantToState)
string Property ACTION_BUY = "buy" AutoReadOnly
string Property ACTION_SELL = "sell" AutoReadOnly
string Property INVENTORY_MERCHANT = "merchant" AutoReadOnly
float Property TradeUnits = 250.0 AutoReadOnly
float Property TradeReachUnits = 450.0 AutoReadOnly
int Property MaxWares = 60 AutoReadOnly
; What the plugin says about an offer (see GetTradeOffer)
int Property OfferNoMerchant = 1 AutoReadOnly
int Property OfferClosed = 2 AutoReadOnly
int Property OfferNotDealtIn = 3 AutoReadOnly
int Property OfferNoneThere = 4 AutoReadOnly
int Property OfferWorthless = 5 AutoReadOnly
; buy and sell with several items in one command carry them like give and take do (see KEY_COMMAND_ITEMS).
; The answer names at most this many things that could not be traded with their reason
int Property TradeNamedFailures = 5 AutoReadOnly
; say to someone other than the player without stopping for it (the companion walks, follows someone, fights or
; sits): own event that keeps the eyes on that character for the length of the sentence, and how long that is
; taken to be if the server did not tell
string Property EVENT_SAY_LOOK = "KI_MCP_Gefaehrte_SayLook" AutoReadOnly
float Property SayLookDefaultSeconds = 4.0 AutoReadOnly
; sneak: the key the player sneaks with, as SKSE names it. When it is pressed the script looks at once whether the
; companion still does what it was told, and SneakControlSeconds later the game knows that the player sneaks
string Property SneakControl = "Sneak" AutoReadOnly
float Property SneakControlSeconds = 0.2 AutoReadOnly
; cast_spell: a spell that is held (flames, healing hands) runs this long, unless the server names other seconds
; (KEY_COMMAND_SECONDS, at most CastHoldLongestSeconds). MagicEffect.GetCastingType of SKSE tells such a spell
string Property KEY_COMMAND_SECONDS = "companion_seconds" AutoReadOnly
float Property CastHoldSeconds = 3.0 AutoReadOnly
float Property CastHoldLongestSeconds = 15.0 AutoReadOnly
int Property CastingTypeConcentration = 2 AutoReadOnly
; cast_spell by hand: how long the companion gets to raise its hands, how long after that the spell is ready,
; how long the script waits for the hand to begin, how often it looks, how much longer than its charge time a spell
; is charged, and how long the hand gets to let the spell fly before it is emptied again
float Property CastDrawSeconds = 2.0 AutoReadOnly
float Property CastReadySeconds = 0.4 AutoReadOnly
float Property CastStartSeconds = 1.2 AutoReadOnly
float Property CastCheckSeconds = 0.2 AutoReadOnly
float Property CastChargeExtraSeconds = 0.3 AutoReadOnly
float Property CastReleaseSeconds = 1.0 AutoReadOnly
string Property EVENT_CAST = "KI_MCP_Gefaehrte_Cast" AutoReadOnly
; shoot: the companion shoots one arrow at the target with the bow it holds, also from the saddle. The game has the
; movements and the actions for a rider with a bow (the player uses them), but its fighting knows no riders: a
; character gets off its horse to fight. So the script makes the companion do what the attack button does for the
; player: draw the bow, let go. The game itself shoots the arrow (see ShootArrow). A first build, to see in the
; game what a rider that is not the player is allowed to do
string Property ACTION_SHOOT = "shoot" AutoReadOnly
string Property EVENT_SHOOT = "KI_MCP_Gefaehrte_Shoot" AutoReadOnly
; How long the companion gets to take its bow into its hands, how long after that the shot begins, how long the game
; gets to have the bow drawn, how long the companion aims with the bow drawn, how long the arrow gets to leave the
; bow, and how often the script looks
float Property ShootDrawSeconds = 3.0 AutoReadOnly
float Property ShootReadySeconds = 0.5 AutoReadOnly
float Property ShootNockSeconds = 4.0 AutoReadOnly
float Property ShootAimSeconds = 0.6 AutoReadOnly
float Property ShootReleaseSeconds = 1.2 AutoReadOnly
float Property ShootCheckSeconds = 0.2 AutoReadOnly
; What the animation of a character tells while its bow is drawn
string Property BowDrawnVariable = "bBowDrawn" AutoReadOnly
; The events of the animation that begin drawing a bow and let go of it, and how the game numbers how far a
; character is with its bow (see GetAttackState of the plugin): the bow is drawn, and from letting go to the end
; of the shot
string Property BowStartEvent = "bowAttackStart" AutoReadOnly
string Property BowReleaseEvent = "attackRelease" AutoReadOnly
int Property AttackStateBowDrawn = 10 AutoReadOnly
int Property AttackStateBowReleasing = 11 AutoReadOnly
int Property AttackStateBowFollowThrough = 14 AutoReadOnly
; What GetInventoryLines of the plugin lists: everything, the favorites, or what is worn and held
int Property InventoryFilterAll = 0 AutoReadOnly
int Property InventoryFilterFavorites = 1 AutoReadOnly
int Property InventoryFilterEquipped = 2 AutoReadOnly
; loot: at the body the companion kneels down ("IdleSearchBody" of the game), at a container it goes through it
; ("IdleSearchingChest"). It takes the things LootKneelSeconds later, while it is down, stays LootAfterSeconds
; and gets up again ("IdleKneelingExit" and "IdleSearchChestExit", whose event is KneelExitEvent). After
; LootStandUpSeconds the default state makes sure that it stands. Only within LootAnimationUnits of what it loots
int Property SearchBodyIdleFormId = 0x000EFC64 AutoReadOnly
string Property SearchBodyEvent = "IdleKneeling" AutoReadOnly
int Property SearchChestIdleFormId = 0x0006FF14 AutoReadOnly
string Property SearchChestEvent = "IdleSearchingChest" AutoReadOnly
int Property KneelExitIdleFormId = 0x000E8E53 AutoReadOnly
int Property SearchChestExitIdleFormId = 0x000EFC70 AutoReadOnly
string Property KneelExitEvent = "IdleChairExitStart" AutoReadOnly
float Property LootKneelSeconds = 1.5 AutoReadOnly
float Property LootAfterSeconds = 1.0 AutoReadOnly
float Property LootStandUpSeconds = 1.5 AutoReadOnly
float Property LootAnimationUnits = 250.0 AutoReadOnly
; pick_up: the companion bends down for the thing ("IdlePickup_Ground") and has it PickUpSeconds later
int Property PickUpIdleFormId = 0x00075C3E AutoReadOnly
string Property PickUpEvent = "IdlePickup_Ground" AutoReadOnly
float Property PickUpSeconds = 0.8 AutoReadOnly
; give and take: the companion holds its hand out ("IdleGive", "IdleTake") if it stands within HandOverUnits of
; the player, and the thing changes hands HandOverSeconds later
int Property GiveIdleFormId = 0x000B5E20 AutoReadOnly
string Property GiveEvent = "IdleGive" AutoReadOnly
int Property TakeIdleFormId = 0x000B5E1F AutoReadOnly
string Property TakeEvent = "IdleTake" AutoReadOnly
float Property HandOverSeconds = 0.6 AutoReadOnly
float Property HandOverUnits = 300.0 AutoReadOnly
; give and take with several items in one command: a list of numbers, ValuesPerHandOver per item: the two halves of
; its ID and how many (0 = all of them). The answer names at most HandOverNamedCount of the items
string Property KEY_COMMAND_ITEMS = "companion_items" AutoReadOnly
int Property ValuesPerHandOver = 3 AutoReadOnly
int Property HandOverNamedCount = 15 AutoReadOnly
; Reading: a spell tome (equip) is read for TomeReadSeconds before the companion knows its spell, and a book the
; AI reads (STATE with read) is held open if the companion carries it. Standing "IdleBook_Reading", on a chair
; "IdleBookSitting_Reading"
int Property ReadIdleFormId = 0x000BB052 AutoReadOnly
string Property ReadEvent = "IdleBook_Read" AutoReadOnly
int Property ChairReadIdleFormId = 0x0003505C AutoReadOnly
string Property ChairReadEvent = "ChairReadingStart" AutoReadOnly
float Property TomeReadSeconds = 2.5 AutoReadOnly
; What goes to the server as the name of a mount the game mod cannot name
string Property UnknownMountName = "?" AutoReadOnly
; cast_spell: the companion casts a spell it knows, at once, without the movement of the hands and without paying magicka.
; Which spell: its ID in the two halves of the item, or else its name in the detail. On whom: the target, or nobody
string Property ACTION_CAST_SPELL = "cast_spell" AutoReadOnly
; How many spells of the companion go to the server at most, and how many numbers each of them has there
int Property MaxSpells = 40 AutoReadOnly
int Property ValuesPerSpell = 2 AutoReadOnly
string Property ACTION_SIT = "sit" AutoReadOnly
string Property ACTION_SLEEP = "sleep" AutoReadOnly
string Property ACTION_LOOK_AT = "look_at" AutoReadOnly
string Property ACTION_GESTURE = "gesture" AutoReadOnly
string Property ACTION_SAY = "say" AutoReadOnly
; say: two commands only the server sends, never the AI. say_talk = play the next animation of a long sentence,
; say_end = the sentence is over, so the eyes, the face and the stance go back to what they were (see ReleaseSay)
string Property ACTION_SAY_TALK = "say_talk" AutoReadOnly
string Property ACTION_SAY_END = "say_end" AutoReadOnly
string Property ACTION_ENTER = "enter" AutoReadOnly
string Property ACTION_EXPRESSION = "expression" AutoReadOnly
; mood: how the companion feels, shown by its walk, its stance and its face (from protocol 28 on). The name of the look
; that goes with the mood comes in KEY_COMMAND_LOOK ("" = none)
string Property ACTION_MOOD = "mood" AutoReadOnly
string Property KEY_COMMAND_LOOK = "companion_look" AutoReadOnly
string Property ACTION_MAKE_ROOM = "make_room" AutoReadOnly
string Property ACTION_FACE = "face" AutoReadOnly
string Property ACTION_MOVE = "move" AutoReadOnly
string Property ACTION_PICK_UP = "pick_up" AutoReadOnly
string Property ACTION_SHEATHE = "sheathe" AutoReadOnly
string Property ACTION_DRAW = "draw" AutoReadOnly
string Property ACTION_OPEN = "open" AutoReadOnly
string Property ACTION_CLOSE = "close" AutoReadOnly

; ------------------------------------------------------------------ variables

; Number of the newest request. The server sends it back, so replies to older requests can be told apart
int _pollId = 0
bool _isContactShown = false
; Whether the AI waits for something to happen, as the last reply of the server told (see KEY_WATCH)
bool _isWatching = false
; The follower quest of the game, looked up once
DialogueFollowerScript _followerQuest
; Whom or what the companion is walking to at the moment because of move_to, loot or sit (None = nothing)
ObjectReference _walkTarget
; sit: the companion is on its way to a seat, and the seat it was sent to because of sit (None = none).
; As long as _seat is set, the companion is in the alias of the sit quest
bool _isSitWalk = false
ObjectReference _seat
; The sit quest of this mod, looked up once
Quest _sitQuest
Quest _sleepQuest
; Whether the seat the companion took (_seat) is a bed it sleeps in (see the command sleep)
bool _isSeatBed = false
; What the companion looks at because of look_at (None = nothing in particular)
ObjectReference _lookTarget
; Whether the companion plays a gesture that may go on until something ends it
bool _isGesturing = false
; follow with a target: the quest that makes the companion follow someone else (looked up once), whom it follows
; (None = the player or nobody), and whether it is in the alias of that quest
Quest _leadQuest
; The run quest of this mod, looked up once
Quest _runQuest
Quest _horseQuest
Quest _playerHorseQuest
Quest _horseCallQuest
Quest _rideWalkQuest
Quest _turnQuest
ObjectReference _stopMarker
ObjectReference _turnMarker
bool _isTurning = false
Quest _rideTravelQuest
; passive with "full" in the saddle: the quest for it, and whether the companion is in its alias (see UpdateRideCalm)
Quest _rideCalmQuest
bool _isRideCalm = false
ObjectReference _rideHoldMarker
int _rideWatchNumber = 0
Faction _horseFaction
; Whom the horse of the companion belonged to before claim_horse (a character or a faction, or nobody), for giving it back
ActorBase _horseOwnerBefore
Faction _horseFactionBefore
bool _isHorseOwnerKnown = false
int _dismountNumber = 0
int _mountNumber = 0
bool _isDismounting = false
; Whom the called horse runs to
Actor _horseCallTarget
; Riding somewhere: what the companion rides to (None = it rides after someone or waits), whom it rides after
; instead of the player, whether it stays where it is in the saddle, and the marker for a spot to ride to or to wait at
ObjectReference _rideTarget
Actor _rideLeader
bool _isRideHolding = false
ObjectReference _rideMarker
bool _isRideMoveOk = false
; Whether the companion is getting on its horse at the moment
bool _isMounting = false
; How many things the companion started have failed (see AddFailReport)
int _failNumber = 0
; The horses the game mod renamed and their names, and the place the next one takes if all are taken
Form[] _namedHorses
; favorite: what the companion marked, and which companion that was (another one starts with an empty list)
Form[] _favoriteItems
Actor _favoriteOwner
bool _hasFavoriteWeapon = false
bool _hasFavoriteArmor = false
bool _hasFavoriteAmmo = false
string[] _horseNames
int _nextNamedHorsePlace = 0
; A gesture that is a state (being drunk): the event that ends it, empty if none is on.
; A gesture that plays now: the event that ends it, and whether it is one for sitting
string _stateStopEvent = ""
string _gestureStopEvent = ""
bool _isSitGesture = false
; Every call of a horse gets a new number, so that the watch of an earlier call notices that it is over
int _horseCallNumber = 0
; Whether the companion keeps to itself when the player mounts or dismounts (ride_lock)
bool _isRideLocked = false
; Whether the player sat on a mount the last time the follow watch looked
bool _wasPlayerRiding = false
Actor _leader
bool _hasLeader = false
; enter: the walk that is running leads to a door the companion is to go through, and the door it went through last
; (None = none). 'follow' brings it back out of that door
bool _isEnterWalk = false
ObjectReference _entryDoor
; expression: how the companion looks because of it, as the AI named it ("" = its own face)
string _expressionName = ""
; mood: the faction of moods, the mood the companion is in as the AI named it ("" = none) and the look that came with
; it ("" = none), so that a new mood only takes off a look the AI did not change with expression since
Faction _moodFaction
string _moodName = ""
string _moodLookName = ""
; say: the number of the sentence that was started last, whom the companion looks at only because it speaks
; (None = nobody), whether its face carries a look only because it speaks, and whether an animation of say was played
int _sayNumber = 0
ObjectReference _sayLookTarget
bool _isSayFaceSet = false
bool _isSayPoseHeld = false
; say: whether the watch over a companion that moves its hands while it talks is running (see OnSayWatchRequested)
bool _isSayWatchRunning = false
; say to another character (see OnSayApproachRequested): whether a sentence waits until the companion has turned or
; walked over, to whom, its line, the look and the animation for its hands, how long it is, and whether the companion
; follows the player again afterwards
bool _isSayDelayed = false
Actor _sayApproachTarget
Topic _sayApproachTopic
int _sayApproachMood = -1
bool _isSayApproachQuiet = false
int _sayApproachNoise = 0
string _sayApproachTalk = ""
int _sayApproachIdleHigh = 0
int _sayApproachIdleLow = 0
int _sayApproachMs = 0
bool _isSayApproachFollowing = false
; say: how long the sentence is whose look OnSayLookRequested keeps (in milliseconds, 0 = not known)
int _sayLookMs = 0
; run: whether the walk that was just started is to be run, why the companion is in the lead quest for running
; (see RunModeNone), and the number of the watch over following that counts (an older one ends itself)
bool _isRunWanted = false
int _runMode = 0
int _followWatchNumber = 0
; make_room: the walk that is running only takes the companion out of the way. The marker of this mod it walks to
; (made once, then moved to where it is needed), and where the companion stood when it set off
bool _isRoomWalk = false
ObjectReference _roomMarker
float _roomStartX = 0.0
float _roomStartY = 0.0
; make_room: the step the companion is trying at the moment (to the east and to the north, together of the length 1),
; how far it should go, and how many other directions it has tried because the way was blocked
float _roomStepX = 0.0
float _roomStepY = 0.0
float _roomUnits = 0.0
int _roomTryCount = 0
; make_room: the companion was following the player and only waits until it has made room and stood there for a while
bool _isRoomHold = false
; move_to with a distance: the walk leads to the marker, which stands in front of this character or thing.
; It is what the state and the reports name as the target of the walk (None = the target of the walk itself)
ObjectReference _walkShownTarget
; move: the walk to the marker is one of move (the companion waits where it ends), and how far it was sent
bool _isMoveWalk = false
float _moveWantedUnits = 0.0
; move_to: how far in front of the target the companion was to stop
float _walkKeepUnits = 0.0
; pick_up: the loot walk that is running leads to a thing that lies around, which the companion picks up there.
; If that thing is an arrow that was shot, these are the two halves of its ID (both 0 = it is an item like any other)
bool _isPickUp = false
int _pickUpHigh = 0
int _pickUpLow = 0
; How often the walk that is running was started again because the companion did not get going
int _walkRestartCount = 0
; loot: the walk that is running leads to a body or a container. What to take there (None = everything),
; and whether the companion followed the player before and should do so again afterwards
bool _isLootWalk = false
Form _lootItem
bool _followAfterLoot = false
; What became of commands that take time (loot, move_to, sit), as text for the AI. Goes out with the next state
string _report = ""
; Goes up with every command. A walk that was started under an older number has been replaced and stays silent
int _walkNumber = 0
; Who is retreating at the moment because of flee (None = nobody), and how brave that character was before
Actor _fleeingActor
float _confidenceBeforeFlee = 0.0
; Interface version of the SKSE plugin of this mod (0 = the DLL is not loaded, so its functions must not be called)
int _nativeVersion = 0
; Whether the SKSE plugin listens to what characters say (it could hook into the subtitles of the game)
bool _isHearing = false
; The item "gold", looked up once
Form _gold
; Whose inventory the next state should carry (see INVENTORY_...). Set by a report_state command, used up by BuildState
string _wantedInventory = ""
string _wantedInventoryFilter = ""
; For INVENTORY_CORPSE: whose body or which container that is
ObjectReference _wantedCorpse
; What the last report_state command asked for besides: how long the lists may get (0 = it named no number),
; and whether the things close to the player should go along. Both are used up by BuildState
int _wantedListLimit = 0
bool _wantedThings = false
; Whether the last report_state command asked for the lists as the companion sees them. Used up by BuildState
bool _wantedAround = false
; Whether it asked for the level, the skills and so on of the player. Used up by BuildState
bool _wantedStats = false
; Whether it asked only for what the viewer can see. Used up by BuildState
bool _wantedVisible = false
; Whether it asked for what the rays find around the companion. Used up by BuildState
bool _wantedSpace = false
; view: how many columns and rows the last report_state command asked for (0 = no picture). Used up by AddViewToState
int _wantedViewColumns = 0
int _wantedViewRows = 0
; sight: how many meters the companion sees in the state that is being built (0 = not asked or not known)
int _sightMeters = 0
; How it wants the rays to look (see KEY_COMMAND_SPACE_METERS and the keys after it). They hold as long as _wantedSpace does
int _wantedSpaceMeters = 0
int _wantedSpaceDegrees = -1
bool _wantedSpaceFromFacing = false
int _wantedSpaceAngle = 360
; The name it asked to look for in the whole loaded area ("" = none). Used up by BuildState
string _wantedFind = ""
; While BuildState collects the characters nearby: whether only those the viewer can see go into the list
bool _isVisibleOnlyScan = false
; sheathe: the companion keeps its weapon put away although the player draws one, and what the game setting
; for drawing with the player was before (0 = not read yet)
bool _keepsWeaponAway = false
; Whether the server wants the sentences cut off that the game lets the companion say on its own.
; Kept from one report_state to the next, and in the save, so that it also holds right after loading
bool _isMuteWanted = false
float _drawWithPlayerUnits = 0.0
; sneak: whether the companion sneaks as the player does (SneakModeAuto), always or never. While it is to do
; something else than the player does, it is taken out of being the player's teammate (see UpdateSneak), and
; _sneakActor is the companion that was done to
int _sneakMode = 0
bool _isTeammateCleared = false
Actor _sneakActor
; cast_spell: the companion is casting (see OnCastRequested), the number of that cast, what it casts on whom,
; for how long it holds the spell (0 = it is not a spell that is held), and whether it casts with its hand
bool _isCasting = false
int _castNumber = 0
Spell _castSpell
ObjectReference _castTarget
float _castHoldSeconds = 0.0
bool _isCastByHand = false
bool _isCastOk = false
; shoot: the companion is shooting (see OnShootRequested), the number of that shot, and whom it shoots at
bool _isShooting = false
int _shootNumber = 0
Actor _shootTarget
; shoot: whether the try that just ran got the bow drawn, and whether the game showed it letting go (see TryShot)
bool _isShotDrawn = false
bool _isShotReleased = false
; give and take with several items: whether anything changed hands
bool _isHandOverOk = false
; lead: the companion is leading the player to _leadTarget (also while it waits for the player to catch up)
bool _isLeading = false
bool _isLeadPaused = false
int _leadNumber = 0
ObjectReference _leadTarget
int _leadKeepMeters = -1
bool _isLeadRun = false
; auto_heal: off, the percent the AI chose (0 = AutoHealPercent), and when to look again (seconds the game runs)
bool _isAutoHealOff = false
int _autoHealPercent = 0
float _autoHealNextSeconds = 0.0
; buy and sell: the walk that is going on leads to a merchant, and what is to be traded there
bool _isTrade = false
Actor _tradeMerchant
Form _tradeItem
int _tradeCount = 0
bool _isTradeBuying = false
bool _isTradeOk = false
; What the plugin said about the last offer: the price of one piece and how many change hands
int _tradePrice = 0
int _tradeDoneCount = 0
; buy and sell with several items: the numbers of KEY_COMMAND_ITEMS (empty = one item, _tradeItem)
int[] _tradeValues
; store: the walk that is going on leads to a container, into which the companion puts the items of _storeValues
; (ValuesPerHandOver numbers per item, as KEY_COMMAND_ITEMS brings them)
bool _isStore = false
int[] _storeValues
bool _isStoreOk = false
; say: the character the companion speaks to at the moment, which looks at the companion for that long, and
; whether its face was changed for it
Actor _sayListener
bool _isListenerFaceSet = false
int _sayApproachListenerMood = -1
; pick_up with several things: what is still to be picked up (None = done or gone), and what became of the rest
ObjectReference[] _pickItems
bool _isPickList = false
bool _isPickListOk = false
int _pickTakenCount = 0
int _pickMissedCount = 0
string[] _pickNames
int[] _pickNameCounts
int _pickKindCount = 0
; Whether the companion rides, as BuildCompanionValues learned it from the plugin (see RideStateOnFoot; 0 = not known)
int _companionRideState = 0
; The state in one go (see NativeVersionWithWholeState): whether the last try worked, whether it is switched off
; until the game is loaded again because it failed, and whether the server asked for the old way this time
bool _isQuickStateOk = false
; The check of what the plugin works out itself (see NativeVersionWithFacts): how many states until the next check,
; and how often in a row each kind of fact has differed
int _factsCheckCountdown = 0
int _healthMismatchCount = 0
int _sittingMismatchCount = 0
int _runningMismatchCount = 0
; passive: whether it is on, for whom, and the aggression that character had before
bool _isPassive = false
; Whether the companion that holds back does not fight at all (passive with "full")
bool _isCalm = false
Quest _calmQuest
Actor _passiveActor
float _aggressionBefore = 0.0
; attack with "hold": whether the companion holds a spot, who holds it, and the marker at that spot
bool _isHolding = false
Actor _holdActor
Quest _holdQuest
ObjectReference _holdMarker
; cover: whether the spot the companion holds is a cover, whether the command found one, whether the walk that is
; going on leads to a cover, whether the plugin has not looked at this cover yet, how often the companion changed
; its cover by itself, when it did so last, and whether the AI was told that it stays put from now on
bool _isCovering = false
bool _isCoverOk = false
bool _isCoverWalk = false
bool _isCoverFresh = false
int _coverMoveCount = 0
float _coverMovedAt = 0.0
bool _isCoverStayTold = false
bool _isQuickStateOff = false
bool _isSlowStateWanted = false
; loot and pick_up: the companion has arrived and is taking the things (kneeling down, taking, getting up).
; It still counts as busy, so that the next command of a chain waits until it stands again
bool _isLooting = false
; The book the last report_state command asked to read (its ID as text, "" = none, and in two halves) and the page.
; Used up by BuildState
string _wantedBookText = ""
int _wantedBookHigh = 0
int _wantedBookLow = 0
int _wantedBookPage = 1

; --------------------------------------------------------------------- events

Event OnInit()
    StartLoop()
EndEvent

; Called by KI_MCP_Gefaehrte_PlayerAlias. Registrations for mod events do not survive loading a save
Function OnGameLoaded()
    _isQuickStateOff = false
    _factsCheckCountdown = 0
    _healthMismatchCount = 0
    _sittingMismatchCount = 0
    _runningMismatchCount = 0
    KeepPassive()
    StartLoop()
    KeepHorseNames()
    KeepHorseOwner()
    KeepSneakMode()
EndFunction

Function StartLoop()
    RegisterForModEvent("SKSE_HTTP_OnHttpReplyReceived", "OnHttpReplyReceived")
    RegisterForModEvent("SKSE_HTTP_OnHttpErrorReceived", "OnHttpErrorReceived")
    RegisterForModEvent(EVENT_WALK, "OnWalkRequested")
    RegisterForModEvent(EVENT_WALK_WATCH, "OnWalkWatchRequested")
    RegisterForModEvent(EVENT_SIT, "OnSitRequested")
    RegisterForModEvent(EVENT_SAY_WATCH, "OnSayWatchRequested")
    RegisterForModEvent(EVENT_SAY_APPROACH, "OnSayApproachRequested")
    RegisterForModEvent(EVENT_FOLLOW_WATCH, "OnFollowWatchRequested")
    RegisterForModEvent(EVENT_MOUNT_HELP, "OnMountHelpRequested")
    RegisterForModEvent(EVENT_WALK_STOP, "OnWalkStopRequested")
    RegisterForModEvent(EVENT_RIDE_WATCH, "OnRideWatchRequested")
    RegisterForModEvent(EVENT_DISMOUNT_HELP, "OnDismountHelpRequested")
    RegisterForModEvent(EVENT_HORSE_CALL, "OnHorseCallRequested")
    RegisterForModEvent(EVENT_CAST, "OnCastRequested")
    RegisterForModEvent(EVENT_SHOOT, "OnShootRequested")
    RegisterForModEvent(EVENT_LEAD_WATCH, "OnLeadWatchRequested")
    RegisterForModEvent(EVENT_SAY_LOOK, "OnSayLookRequested")
    RegisterForControl(SneakControl)
    _isCasting = false
    _isShooting = false
    ; The game does not keep a changed "Confidence" in a save, so a retreat ends with loading. So does a walk.
    ; A seat stays: the game keeps who is in the aliases of the sit quest, so the companion still sits after loading
    StopFleeing()
    EndWalk()
    _isGesturing = false
    _isSitGesture = false
    _gestureStopEvent = ""
    _isMounting = false
    ; A sentence that was being spoken when the game was saved is over: its say_end will not come any more
    Actor speaker = GetCompanion()
    If speaker
        ReleaseSay(speaker)
    EndIf
    _sayLookTarget = None
    _isSayFaceSet = false
    _isSayPoseHeld = false
    _isSayWatchRunning = false
    _isSayDelayed = false
    ; The watch over following starts anew with every loaded game. The one from before finds a new number and ends
    _followWatchNumber += 1
    SendModEvent(EVENT_FOLLOW_WATCH, "", _followWatchNumber as float)
    ; The game forgets a changed game setting when it is closed. So what sheathe set is set again after loading
    If _keepsWeaponAway
        Game.SetGameSettingFloat(DrawWithPlayerSetting, 0.0)
    EndIf
    _nativeVersion = 0
    _isHearing = false
    If SKSE.GetPluginVersion(NativePluginName) != -1
        _nativeVersion = KI_MCP_Gefaehrte_Native.GetInterfaceVersion()
        If _nativeVersion >= NativeVersionWithHearing
            _isHearing = KI_MCP_Gefaehrte_Native.IsHearing()
        EndIf
    EndIf
    ; Koi's wish: see at once which plugin runs (its interface version), shown top left after every load
    If _nativeVersion > 0
        Debug.Notification("KI-Gefaehrtin: Plugin " + _nativeVersion)
    Else
        Debug.Notification("KI-Gefaehrtin: kein Plugin")
    EndIf
    _isContactShown = false
    _pollId = Utility.RandomInt(1, 1000000)
    int[] noResults
    ; The first request carries the state, so the server has one even before the AI asks for it
    SendPoll(noResults, true)
EndFunction

Event OnHttpReplyReceived(int typedDictionaryHandle)
    string replyType = SKSE_HTTP.getString(typedDictionaryHandle, KEY_REPLY_TYPE, "")
    If replyType == ""
        ; Not for us. SKSE_HTTP sends every reply to all scripts that listen
        Return
    EndIf
    If SKSE_HTTP.getInt(typedDictionaryHandle, KEY_POLL_ID, -1) != _pollId
        ; Reply to an older request (eg one from before a save was loaded). The newest request is still open
        Return
    EndIf

    If !_isContactShown
        _isContactShown = true
        Debug.Notification("AI companion: server connected")
    EndIf
    _isWatching = SKSE_HTTP.getInt(typedDictionaryHandle, KEY_WATCH, 0) != 0

    int[] resultHandles
    bool isStateWanted = false
    If replyType == REPLY_TYPE_COMMANDS
        int[] commandHandles = SKSE_HTTP.getNestedDictionariesArray(typedDictionaryHandle, KEY_COMMANDS)
        resultHandles = RunCommands(commandHandles)
        ; Every command gets a result, except for report_state. So a missing result means: the server wants the state
        isStateWanted = resultHandles.Length < commandHandles.Length
    EndIf
    SendPoll(resultHandles, isStateWanted)
EndEvent

Event OnHttpErrorReceived(int typedDictionaryHandle)
    ; The server is not running or it answered with an error
    If _isContactShown
        _isContactShown = false
        Debug.Notification("AI companion: server lost, trying again")
    EndIf
    RegisterForSingleUpdate(ErrorPauseSeconds)
EndEvent

Event OnUpdate()
    ; Either the pause after an error is over, or the watchdog hit because no reply came for too long
    int[] noResults
    SendPoll(noResults, false)
EndEvent

; -------------------------------------------------------------------- request

; Collecting the state takes about a second, and the results of commands would have to wait for it.
; So a request only carries the state if isStateWanted is set
Function SendPoll(int[] resultHandles, bool isStateWanted)
    _pollId += 1
    int ownPollId = _pollId

    int requestHandle = SKSE_HTTP.createDictionary()
    SKSE_HTTP.setInt(requestHandle, KEY_POLL_ID, ownPollId)
    SKSE_HTTP.setInt(requestHandle, KEY_BUSY, ToNumber(IsBusy()))
    SKSE_HTTP.setInt(requestHandle, KEY_FAILS, _failNumber)
    If isStateWanted
        SKSE_HTTP.setNestedDictionary(requestHandle, KEY_STATE, BuildState())
    EndIf
    ; What cannot wait until the AI asks for the state: a fight that begins, someone who dies. The server hangs
    ; it onto its next answer to the AI. A state that goes along has taken these already (see BuildState)
    If !isStateWanted && _nativeVersion >= NativeVersionWithEvents
        string[] urgentLines
        If _isWatching
            ; The AI waits for something to happen: it gets all of it, the server picks what wakes it
            urgentLines = KI_MCP_Gefaehrte_Native.TakeEvents(MaxEventLines)
        Else
            urgentLines = KI_MCP_Gefaehrte_Native.TakeUrgentEvents()
        EndIf
        If urgentLines.Length > 0
            SKSE_HTTP.setStringArray(requestHandle, KEY_EVENTS, urgentLines)
        EndIf
    EndIf
    ; While the AI waits, what was said and what became of what the companion started go along as well. Otherwise
    ; they wait for the next state
    If !isStateWanted && _isWatching
        If _isHearing
            string[] watchedLines = KI_MCP_Gefaehrte_Native.TakeHeardLines(MaxHeardLines)
            If watchedLines.Length > 0
                SKSE_HTTP.setStringArray(requestHandle, KEY_HEARD, watchedLines)
            EndIf
        EndIf
        If _report != ""
            string watchedReport = _report
            _report = ""
            SetStringSafely(requestHandle, KEY_REPORT, watchedReport)
        EndIf
    EndIf
    ; Which menus were open in the meantime. The server only writes that into its log, so that a silence can be
    ; told apart from a lost connection afterwards
    If _nativeVersion >= NativeVersionWithCollecting
        string[] menuLines = KI_MCP_Gefaehrte_Native.TakeMenuLines()
        If menuLines.Length > 0
            SKSE_HTTP.setStringArray(requestHandle, KEY_MENUS, menuLines)
        EndIf
    EndIf
    If resultHandles.Length > 0
        SKSE_HTTP.setNestedDictionariesArray(requestHandle, KEY_RESULTS, resultHandles)
    EndIf
    SKSE_HTTP.sendLocalhostHttpRequest(requestHandle, ServerPort, ROUTE_GAME)

    RegisterForSingleUpdate(WatchdogSeconds)
EndFunction

; ---------------------------------------------------------------------- state
; Every call into SKSE_HTTP and every question to the game makes this script wait for the next frame.
; So the state goes to the server in few big pieces: a few texts and a few lists of plain numbers,
; instead of one named entry per value. The server gives the numbers their names back
; (src/companion/game_state.py in the Mantella fork). The order of the numbers has to match that file

int Function BuildState()
    ; The plugin answers what goes along with every state in one go, if it is new enough and nothing is asked for
    ; that only the way below can do. If that does not work out, the way below builds the state as it always did
    If CanBuildQuickState()
        int quickHandle = BuildQuickState()
        If _isQuickStateOk
            Return quickHandle
        EndIf
    EndIf
    _isSlowStateWanted = false
    float startTime = Utility.GetCurrentRealTime()
    Actor player = Game.GetPlayer()
    Cell playerCell = player.GetParentCell()
    bool isInterior = false
    If playerCell
        isInterior = playerCell.IsInterior()
    EndIf

    int stateHandle = SKSE_HTTP.createDictionary()
    SetStringSafely(stateHandle, "location", GetLocationName(player))
    SetStringSafely(stateHandle, "player_name", player.GetDisplayName())

    ; From whom the lists of this state are seen (characters, things, places, quest targets): from the player,
    ; or from the companion if the server asked for that and the companion stands in the loaded area.
    ; A companion inside a building the player is not in can look around as well, with the help of the SKSE plugin:
    ; the game has not loaded that building, so there is only what it keeps of it in memory (isRemoteViewer)
    bool isAroundWanted = _wantedAround
    _wantedAround = false
    bool areStatsWanted = _wantedStats
    _wantedStats = false
    bool isVisibleWanted = _wantedVisible
    _wantedVisible = false
    bool isSpaceWanted = _wantedSpace
    _wantedSpace = false
    string findText = _wantedFind
    _wantedFind = ""
    Actor companion = GetCompanion()
    Actor viewer = player
    bool isRemoteViewer = false
    If isAroundWanted && companion
        If companion.Is3DLoaded()
            viewer = companion
        ElseIf _nativeVersion >= NativeVersionWithDoors && IsInOtherInterior(companion, playerCell)
            viewer = companion
            isRemoteViewer = true
        EndIf
    EndIf
    ; How far the companion sees, before anything is collected that it sees. What the player sees, the game tells
    ; by its camera, so there is no such limit for the player
    _sightMeters = 0
    If companion && (isSpaceWanted || _wantedViewColumns > 0 || (isVisibleWanted && viewer == companion && !isRemoteViewer))
        int[] sightNumbers = ReadSight(companion)
        If sightNumbers.Length > 0
            SKSE_HTTP.setIntArray(stateHandle, "sight", sightNumbers)
        EndIf
    EndIf
    ; The plugin is told with every state whose own sentences of the game it has to cut off: the companion of the
    ; moment, or nobody. So a new follower is muted in place of the one before, and switching it off counts at once
    UpdateMutedSpeaker(companion)
    ; A companion that was sent away while it sat would keep sitting for good
    If _seat && !companion
        ReleaseSeat()
    EndIf

    ; Health in percent, in combat, position x, y and z in game units,
    ; direction the player faces in degrees (0 = north, 90 = east), indoors, weapon drawn,
    ; sitting and sleeping as the game tells them (3 = seated, 3 = asleep, see GetSitState and GetSleepState), sneaking
    float playerX = 0.0
    float playerY = 0.0
    float playerZ = 0.0
    int[] playerValues = new int[11]
    ; The plugin answers most of this in one go (see NativeVersionWithQuickState)
    int[] playerNumbers
    If _nativeVersion >= NativeVersionWithQuickState
        playerNumbers = KI_MCP_Gefaehrte_Native.GetActorNumbers(player, None)
    EndIf
    ; Whether the two ride and sit, for AddSeatToState further down: asked once here instead of again there
    int playerRideState = 0
    If playerNumbers.Length >= ActorNumberCountWithSeat
        playerRideState = RideStateOnFoot + playerNumbers[14]
    EndIf
    int companionSitState = 0
    _companionRideState = 0
    If playerNumbers.Length >= ActorNumberCount
        playerX = playerNumbers[3] as float
        playerY = playerNumbers[4] as float
        playerZ = playerNumbers[5] as float
        playerValues[1] = playerNumbers[2]
        playerValues[2] = playerNumbers[3]
        playerValues[3] = playerNumbers[4]
        playerValues[4] = playerNumbers[5]
        playerValues[5] = playerNumbers[6]
        playerValues[7] = playerNumbers[7]
        playerValues[10] = playerNumbers[8]
    Else
        playerX = player.GetPositionX()
        playerY = player.GetPositionY()
        playerZ = player.GetPositionZ()
        playerValues[1] = ToNumber(player.IsInCombat())
        playerValues[2] = playerX as int
        playerValues[3] = playerY as int
        playerValues[4] = playerZ as int
        playerValues[5] = player.GetAngleZ() as int
        playerValues[7] = ToNumber(player.IsWeaponDrawn())
        playerValues[10] = ToNumber(player.IsSneaking())
    EndIf
    playerValues[0] = GetHealthPercent(player)
    playerValues[6] = ToNumber(isInterior)
    playerValues[8] = player.GetSitState()
    playerValues[9] = player.GetSleepState()
    SKSE_HTTP.setIntArray(stateHandle, "player", playerValues)

    ; Only when the server asked for them: level, skills and so on. They cost about thirty questions to the game
    If areStatsWanted
        SKSE_HTTP.setIntArray(stateHandle, "stats_player", BuildPlayerStats(player))
        If companion
            SKSE_HTTP.setIntArray(stateHandle, "stats_companion", BuildCompanionStats(companion))
        EndIf
    EndIf

    ; Weather outside (-1 = unknown, 0 = pleasant, 1 = cloudy, 2 = rainy, 3 = snow), the time of day in minutes since midnight,
    ; the interface version of the SKSE plugin of this mod (0 = not loaded, so there are no quests in this state),
    ; whether that plugin listens to what characters say, the number of this protocol (see ProtocolNumber),
    ; whether the lists of this state are seen from the companion (1) or from the player (0),
    ; and whether the list of characters only holds those the viewer can see (1). Inside a building the game has not
    ; loaded nobody can see anything, so there the list is never filtered
    bool isVisibleOnly = isVisibleWanted && !isRemoteViewer
    int[] worldValues = new int[8]
    worldValues[0] = -1
    Weather currentWeather = Weather.GetCurrentWeather()
    If currentWeather
        worldValues[0] = currentWeather.GetClassification()
    EndIf
    ; The game counts time in days since the start of the game. What stands behind the point is the time of day
    float gameDays = Utility.GetCurrentGameTime()
    worldValues[1] = ((gameDays - (gameDays as int)) * MinutesPerDay) as int
    worldValues[2] = _nativeVersion
    worldValues[3] = ToNumber(_isHearing)
    worldValues[4] = ProtocolNumber
    worldValues[5] = ToNumber(viewer != player)
    worldValues[6] = ToNumber(isVisibleOnly)
    ; How many days have passed in the game, for the memory of the companion on the server (see memory.py there)
    worldValues[7] = gameDays as int
    SKSE_HTTP.setIntArray(stateHandle, "world", worldValues)

    ; The open quests of the journal with the texts of their objectives, one text per quest
    ; (see KI_MCP_Gefaehrte_Native.psc). No "quests" entry means: no open quests, or the SKSE plugin is not loaded
    If _nativeVersion > 0
        string[] questLines = KI_MCP_Gefaehrte_Native.GetOpenQuests(MaxQuests)
        If questLines.Length > 0
            SKSE_HTTP.setStringArray(stateHandle, "quests", questLines)
        EndIf
    EndIf

    ; Where the targets of the tracked quests are, and the places around the viewer (map markers and doors
    ; that lead somewhere), one text per target and per place (see KI_MCP_Gefaehrte_Native.psc).
    ; The targets name their quest by its place in the list above, so both lists are fetched with the same limit
    If _nativeVersion >= NativeVersionWithPlaces
        string[] targetLines = KI_MCP_Gefaehrte_Native.GetQuestTargets(MaxQuests, MaxQuestTargets, viewer)
        If targetLines.Length > 0
            SKSE_HTTP.setStringArray(stateHandle, "quest_targets", targetLines)
        EndIf
        ; visible: only the places and doors in front of the viewer with no wall in between. An older plugin
        ; cannot check that, then the server leaves out what lies behind the viewer
        string[] placeLines
        If isVisibleOnly && _nativeVersion >= NativeVersionWithSight
            placeLines = KI_MCP_Gefaehrte_Native.GetVisiblePlaces(PlaceRadiusMeters, MaxPlaceMarkers, MaxPlaceDoors, viewer, VisibleHalfAngleDegrees as int)
        Else
            placeLines = KI_MCP_Gefaehrte_Native.GetNearbyPlaces(PlaceRadiusMeters, MaxPlaceMarkers, MaxPlaceDoors, viewer)
        EndIf
        If placeLines.Length > 0
            SKSE_HTTP.setStringArray(stateHandle, "places", placeLines)
        EndIf
    EndIf

    ; How long the lists of this state may get
    int listLimit = _wantedListLimit
    _wantedListLimit = 0
    If listLimit < 1
        listLimit = DefaultListLimit
    ElseIf listLimit > HighestListLimit
        listLimit = HighestListLimit
    EndIf
    bool areThingsWanted = _wantedThings
    _wantedThings = false

    ; Only when the server asked for them: the things close to the viewer (furniture, containers and items that
    ; lie around), one text per thing (see KI_MCP_Gefaehrte_Native.psc). The plugin goes through them far faster than this script could
    If areThingsWanted && _nativeVersion >= NativeVersionWithThings
        string[] thingLines = KI_MCP_Gefaehrte_Native.GetNearbyThings(ThingRadiusMeters, listLimit, viewer)
        If thingLines.Length > 0
            SKSE_HTTP.setStringArray(stateHandle, "things", thingLines)
        EndIf
    EndIf

    ; Only when the server asked for it: what in the whole loaded area carries a name, seen from the viewer.
    ; The text that was looked for goes back as well, so that the server can tell "nothing found" from "could not look"
    If findText != "" && _nativeVersion >= NativeVersionWithFind
        string[] foundLines = KI_MCP_Gefaehrte_Native.FindByName(findText, MaxFound, viewer)
        SetStringSafely(stateHandle, "found_for", findText)
        If foundLines.Length > 0
            SKSE_HTTP.setStringArray(stateHandle, "found", foundLines)
        EndIf
    EndIf

    ; The traps close to the viewer go along every time, because a warning that has to be asked for comes too late.
    ; One text per trap (see KI_MCP_Gefaehrte_Native.psc)
    If _nativeVersion >= NativeVersionWithRays
        string[] trapLines = KI_MCP_Gefaehrte_Native.GetNearbyTraps(TrapRadiusMeters, MaxTraps, viewer)
        If trapLines.Length > 0
            SKSE_HTTP.setStringArray(stateHandle, "traps", trapLines)
        EndIf
        ; Only when the server asked for it: walls, rising ground and drops around the companion, found by rays.
        ; Always seen from the companion, because it is the companion that walks by them (see the command move)
        If isSpaceWanted && companion && companion.Is3DLoaded()
            int[] spaceValues
            If _nativeVersion >= NativeVersionWithLook
                ; The direction the rays look into as a point of the compass, and how wide they fan out.
                ; Without a direction they go all around, the first one straight ahead
                int facingDegrees = companion.GetAngleZ() as int
                int spaceHeading = facingDegrees
                int spaceAngle = SpaceFullCircleDegrees
                If _wantedSpaceDegrees >= 0
                    spaceHeading = _wantedSpaceDegrees
                    If _wantedSpaceFromFacing
                        spaceHeading += facingDegrees
                    EndIf
                    spaceAngle = _wantedSpaceAngle
                EndIf
                spaceHeading = spaceHeading % SpaceFullCircleDegrees
                If spaceHeading < 0
                    spaceHeading += SpaceFullCircleDegrees
                EndIf
                int spaceMeters = _wantedSpaceMeters
                If spaceMeters <= 0
                    spaceMeters = SurroundingsMeters
                EndIf
                ; The rays reach no further than the companion sees
                If _sightMeters > 0 && spaceMeters > _sightMeters
                    spaceMeters = _sightMeters
                EndIf
                spaceValues = KI_MCP_Gefaehrte_Native.GetSurroundingsToward(companion, spaceMeters, spaceHeading, spaceAngle)
                ; How the rays looked, so that the server can name the direction of each: the middle of the look as a
                ; point of the compass in degrees, the angle the rays fan out over, how far they reach in meters,
                ; and where the companion faces in degrees
                int[] spaceInfo = new int[4]
                spaceInfo[0] = spaceHeading
                spaceInfo[1] = spaceAngle
                spaceInfo[2] = spaceMeters
                spaceInfo[3] = facingDegrees
                SKSE_HTTP.setIntArray(stateHandle, "space_info", spaceInfo)
            Else
                spaceValues = KI_MCP_Gefaehrte_Native.GetSurroundings(companion, SurroundingsMeters)
            EndIf
            If spaceValues.Length > 0
                SKSE_HTTP.setIntArray(stateHandle, "space", spaceValues)
            EndIf
        EndIf
    EndIf
    AddHeightsToState(stateHandle, viewer)
    AddViewToState(stateHandle, companion)

    ; What the characters around the player said since the last state, one text per line
    ; (see KI_MCP_Gefaehrte_Native.psc). The plugin forgets a line once it has handed it out, the server keeps it for the AI
    If _isHearing
        string[] heardLines = KI_MCP_Gefaehrte_Native.TakeHeardLines(MaxHeardLines)
        If heardLines.Length > 0
            SKSE_HTTP.setStringArray(stateHandle, "heard", heardLines)
        EndIf
    EndIf

    ; What happened since the last state: fights, deaths, hits, what the player used, read and took, one text per
    ; event with how long ago it was (see KI_MCP_Gefaehrte_Native.psc). The plugin forgets an event once it has
    ; handed it out, the server keeps it for the AI
    If _nativeVersion >= NativeVersionWithEvents
        string[] eventLines = KI_MCP_Gefaehrte_Native.TakeEvents(MaxEventLines)
        If eventLines.Length > 0
            SKSE_HTTP.setStringArray(stateHandle, "events", eventLines)
        EndIf
    EndIf

    ; No "companion" entry means: the player has no follower at the moment
    Actor companionTarget = None
    If companion
        companionTarget = companion.GetCombatTarget()
        SetStringSafely(stateHandle, "companion_name", companion.GetDisplayName())
        ; The name of the companion's voice (eg FemaleEvenToned). The server needs it for the command say
        If _nativeVersion >= NativeVersionWithVoice
            string voiceName = KI_MCP_Gefaehrte_Native.GetVoiceTypeName(companion)
            If voiceName != ""
                SetStringSafely(stateHandle, "companion_voice", voiceName)
            EndIf
        EndIf
        ; Where the companion is if it is not in the loaded area: the name of the building, if the game has one
        If !companion.Is3DLoaded()
            Cell companionCell = companion.GetParentCell()
            If companionCell && companionCell.GetName() != ""
                SetStringSafely(stateHandle, "companion_place", companionCell.GetName())
            EndIf
        EndIf
        If _expressionName != ""
            SetStringSafely(stateHandle, "companion_expression", _expressionName)
        EndIf
        If _moodName != "" && IsInMood(companion)
            SetStringSafely(stateHandle, "companion_mood", _moodName)
        EndIf
        AddHandTypesToState(stateHandle, companion)
        If _isPassive && _passiveActor == companion
            SKSE_HTTP.setInt(stateHandle, "companion_passive", 1 + ToNumber(_isCalm))
        EndIf
        If _isHolding && _holdActor == companion
            SKSE_HTTP.setInt(stateHandle, "companion_holding", 1)
            If _isCovering
                SKSE_HTTP.setInt(stateHandle, "companion_covering", 1)
            EndIf
        EndIf
        int[] ownValues = BuildCompanionValues(companion, player, companionTarget)
        companionSitState = ownValues[12]
        SKSE_HTTP.setIntArray(stateHandle, "companion", ownValues)
    EndIf

    ; Gold of the player and of the companion (0 without a companion)
    int[] goldValues = new int[2]
    Form gold = GetGold()
    If gold
        goldValues[0] = player.GetItemCount(gold)
        If companion
            goldValues[1] = companion.GetItemCount(gold)
        EndIf
    EndIf
    SKSE_HTTP.setIntArray(stateHandle, "gold", goldValues)
    If companion
        AddHandsToState(stateHandle, companion)
    EndIf

    ; A whole inventory costs seconds, so it only goes along when the server asked for it
    string wantedInventory = _wantedInventory
    string wantedFilter = _wantedInventoryFilter
    _wantedInventory = ""
    _wantedInventoryFilter = ""
    If wantedInventory == INVENTORY_PLAYER || wantedInventory == INVENTORY_BOTH
        AddWantedInventory(stateHandle, player, "inventory_player", wantedFilter)
    EndIf
    If companion && (wantedInventory == INVENTORY_OWN || wantedInventory == INVENTORY_BOTH)
        AddWantedInventory(stateHandle, companion, "inventory_own", wantedFilter)
        ; The spells belong to the whole inventory, a short list is asked for to switch weapons quickly
        If wantedFilter == ""
            AddSpellsToState(stateHandle, companion)
        EndIf
    EndIf
    ; On what the player and the companion sit, and where the horse of the companion is
    AddSeatToState(stateHandle, player, "player", playerValues[8], playerRideState)
    AddPlayerHorseToState(stateHandle, player)
    If companion
        AddSeatToState(stateHandle, companion, "companion", companionSitState, _companionRideState)
        AddHorseToState(stateHandle, companion)
    EndIf
    If wantedInventory == INVENTORY_CORPSE
        AddCorpseToState(stateHandle, _wantedCorpse)
    EndIf
    If wantedInventory == INVENTORY_MERCHANT
        AddMerchantToState(stateHandle, companion, _wantedCorpse as Actor)
    EndIf
    _wantedCorpse = None
    ; Only when the server asked for it: one page of a book or a note
    string wantedBookText = _wantedBookText
    _wantedBookText = ""
    If wantedBookText != ""
        AddBookToState(stateHandle, companion, wantedBookText, GetFormFromHalves(_wantedBookHigh, _wantedBookLow), _wantedBookPage)
    EndIf

    ; What became of loot, move_to and sit since the last state. The text is taken out first,
    ; because a walk that ends while this script waits for the game adds to it
    string report = _report
    _report = ""
    If report != ""
        SetStringSafely(stateHandle, "report", report)
    EndIf

    float scanStartTime = Utility.GetCurrentRealTime()
    _isVisibleOnlyScan = isVisibleOnly
    ; The plugin lists the characters around in one go. Not for 'visible': what the viewer can see, only the game tells
    bool isNearbyListed = false
    If !isRemoteViewer && !isVisibleOnly && _nativeVersion >= NativeVersionWithQuickState
        bool isViewerIndoors = isInterior
        If viewer != player
            Cell quickViewerCell = viewer.GetParentCell()
            isViewerIndoors = quickViewerCell && quickViewerCell.IsInterior()
        EndIf
        isNearbyListed = AddQuickNearby(stateHandle, viewer, companion, isViewerIndoors, listLimit)
    EndIf
    If isNearbyListed
        ; Done
    ElseIf isRemoteViewer
        ; The characters in a building that is not loaded cannot be asked anything by a script. The plugin lists them:
        ; one text per character (see KI_MCP_Gefaehrte_Native.psc)
        string[] characterLines = KI_MCP_Gefaehrte_Native.GetCharactersInCell(companion, listLimit)
        If characterLines.Length > 0
            SKSE_HTTP.setStringArray(stateHandle, "nearby_lines", characterLines)
        EndIf
    ElseIf viewer == player
        AddNearbyToState(stateHandle, player, player, playerX, playerY, playerZ, playerCell, isInterior, companion, companionTarget, listLimit)
    Else
        Cell viewerCell = viewer.GetParentCell()
        bool isViewerInterior = false
        If viewerCell
            isViewerInterior = viewerCell.IsInterior()
        EndIf
        AddNearbyToState(stateHandle, player, viewer, viewer.GetPositionX(), viewer.GetPositionY(), viewer.GetPositionZ(), viewerCell, isViewerInterior, companion, companionTarget, listLimit)
    EndIf

    _isVisibleOnlyScan = false

    ; How long collecting took in milliseconds: all of it, and the characters nearby alone.
    ; The AI has to wait this long for every state, so these numbers show where time is lost
    float endTime = Utility.GetCurrentRealTime()
    int[] timeValues = new int[2]
    timeValues[0] = ((endTime - startTime) * 1000.0) as int
    timeValues[1] = ((endTime - scanStartTime) * 1000.0) as int
    SKSE_HTTP.setIntArray(stateHandle, "times_ms", timeValues)
    Return stateHandle
EndFunction

; Whether the state can be built in one go by the plugin (see BuildQuickState). Rays around the companion are
; rare and stay with the old way, and so does "only what can be seen" unless the companion is the viewer
bool Function CanBuildQuickState()
    If _nativeVersion < NativeVersionWithWholeState || _isQuickStateOff || _isSlowStateWanted || _wantedSpace
        Return false
    EndIf
    Return !_wantedVisible || (_wantedAround && _nativeVersion >= NativeVersionWithSenses)
EndFunction

; The state, built in one go: the plugin collects what goes along with every state (GetWholeState), and this
; script hands the two lists it gets on to the server. Every question to the game and every entry of the request
; costs a picture of the game, so there are as few of both as possible here. What is only added when the server
; asked for it (things, inventories, a book ...) is added as BuildState does it.
; _isQuickStateOk tells whether it worked. If not, nothing was used up that BuildState needs
int Function BuildQuickState()
    _isQuickStateOk = false
    float startTime = Utility.GetCurrentRealTime()
    Actor player = Game.GetPlayer()
    Actor companion = GetCompanion()
    Actor viewer = player
    If _wantedAround && companion
        If !companion.Is3DLoaded()
            ; A companion that is not in the loaded area: BuildState knows what to do then
            Return 0
        EndIf
        viewer = companion
    EndIf
    If _wantedVisible && viewer == player
        ; What the player sees, the game tells by its camera: BuildState asks it
        Return 0
    EndIf
    ; How far the companion sees, before the plugin collects what it sees
    int[] sightNumbers
    _sightMeters = 0
    If companion && (_wantedViewColumns > 0 || (_wantedVisible && viewer == companion))
        sightNumbers = ReadSight(companion)
    EndIf
    ; The quests that keep the horses. They are looked up once, then this script knows them
    If !_horseQuest || !_playerHorseQuest || !_horseCallQuest
        GetHorseAlias(HorseAliasHorse)
        GetPlayerHorseAlias()
        GetHorseCallAlias(HorseCallAliasHorse)
    EndIf
    int listLimit = _wantedListLimit
    If listLimit < 1
        listLimit = DefaultListLimit
    ElseIf listLimit > HighestListLimit
        listLimit = HighestListLimit
    EndIf

    int[] options = new int[35]
    ; What the plugin works out itself is not asked for here, except in a round that checks it (see NativeVersionWithFacts)
    bool canUseFacts = _nativeVersion >= NativeVersionWithFacts
    bool isFactsCheck = canUseFacts && _factsCheckCountdown <= 0
    bool isHealthAsked = !canUseFacts || isFactsCheck || _healthMismatchCount >= FactsMismatchLimit
    bool isSittingAsked = !canUseFacts || isFactsCheck || _sittingMismatchCount >= FactsMismatchLimit
    bool isRunningAsked = !canUseFacts || isFactsCheck || _runningMismatchCount >= FactsMismatchLimit
    int pluginFacts = 0
    If !isHealthAsked
        pluginFacts += StateFactHealth
    EndIf
    If !isSittingAsked
        pluginFacts += StateFactSitting
    EndIf
    If !isRunningAsked
        pluginFacts += StateFactRunning
    EndIf
    options[StateOptionPluginFacts] = pluginFacts
    options[StateOptionProtocol] = ProtocolNumber
    options[StateOptionVisible] = ToNumber(_wantedVisible)
    options[StateOptionVisibleHalfAngle] = VisibleHalfAngleDegrees as int
    options[StateOptionListLimit] = listLimit
    options[StateOptionMute] = ToNumber(_isMuteWanted)
    options[StateOptionHearing] = ToNumber(_isHearing)
    If isHealthAsked
        options[StateOptionPlayerHealth] = GetHealthPercent(player)
    EndIf
    If isSittingAsked
        options[StateOptionPlayerSitState] = player.GetSitState()
        options[StateOptionPlayerSleepState] = player.GetSleepState()
    EndIf
    Form[] ownForms = new Form[8]
    If companion
        If isHealthAsked
            options[StateOptionCompanionHealth] = GetHealthPercent(companion)
        EndIf
        If isSittingAsked
            options[StateOptionCompanionSitState] = companion.GetSitState()
        EndIf
        If isRunningAsked
            options[StateOptionCompanionRuns] = ToNumber(companion.IsRunning() || companion.IsSprinting())
        EndIf
        ; What this script keeps itself, as BuildCompanionValues tells it
        options[StateOptionRideHold] = ToNumber(_isRideHolding && !_rideTarget)
        options[StateOptionFleeing] = ToNumber(_fleeingActor == companion)
        options[StateOptionKeepsWeaponAway] = ToNumber(_keepsWeaponAway)
        options[StateOptionSneakMode] = _sneakMode
        If !_isAutoHealOff
            options[StateOptionAutoHealPercent] = GetAutoHealPercent()
        EndIf
        If _isLeading && _isLeadPaused
            options[StateOptionLeadState] = LeadStateWaiting
        ElseIf _isLeading
            options[StateOptionLeadState] = LeadStateWalking
        EndIf
        options[StateOptionRideLocked] = ToNumber(_isRideLocked)
        If _walkShownTarget
            ownForms[StateFormWalkTarget] = _walkShownTarget
        ElseIf _walkTarget && !_isRoomWalk
            ownForms[StateFormWalkTarget] = _walkTarget
        EndIf
        If _rideTarget && _rideTarget != _rideMarker
            ownForms[StateFormRideTarget] = _rideTarget
        EndIf
        ownForms[StateFormLookTarget] = _lookTarget
        If _hasLeader && _leader
            ownForms[StateFormLeader] = _leader
        EndIf
        ownForms[StateFormRideLeader] = _rideLeader
    EndIf
    ownForms[StateFormHorseQuest] = _horseQuest
    ownForms[StateFormPlayerHorseQuest] = _playerHorseQuest
    ownForms[StateFormHorseCallQuest] = _horseCallQuest
    options[StateOptionMaxQuests] = MaxQuests
    options[StateOptionMaxQuestTargets] = MaxQuestTargets
    options[StateOptionPlaceRadius] = PlaceRadiusMeters
    options[StateOptionMaxPlaceMarkers] = MaxPlaceMarkers
    options[StateOptionMaxPlaceDoors] = MaxPlaceDoors
    options[StateOptionTrapRadius] = TrapRadiusMeters
    options[StateOptionMaxTraps] = MaxTraps
    options[StateOptionMaxHeardLines] = MaxHeardLines
    options[StateOptionMaxEventLines] = MaxEventLines
    options[StateOptionIndoorRadius] = NearbyRadiusMeters as int
    options[StateOptionOutdoorRadius] = NearbyOutdoorRadiusMeters as int
    options[StateOptionAliasRider] = HorseAliasRider
    options[StateOptionAliasHorse] = HorseAliasHorse
    options[StateOptionAliasPlayerHorse] = PlayerHorseAliasHorse
    options[StateOptionAliasCalledHorse] = HorseCallAliasHorse

    int[] stateNumbers = KI_MCP_Gefaehrte_Native.GetWholeState(player, companion, viewer, ownForms, options, _namedHorses, _horseNames)
    If stateNumbers.Length <= StateHeadCount + StateTimeOffset
        ; The plugin cannot build this state. It has not touched anything then
        Return 0
    EndIf
    string[] stateTexts = KI_MCP_Gefaehrte_Native.GetWholeStateTexts()
    int stateHandle = SKSE_HTTP.createDictionary()
    If !SKSE_HTTP.setStringArray(stateHandle, KEY_QUICK_TEXTS, stateTexts)
        ; A text that cannot be sent. Until the game is loaded again the states are built the old way. What was
        ; heard and what happened since the last state is lost with this one try
        _isQuickStateOff = true
        Debug.Trace("KI_MCP_Gefaehrte: the state in one go could not be sent, back to the old way")
        Return 0
    EndIf

    If canUseFacts && stateNumbers[StateHeadLength] > StateHeadCompanionRuns
        If isFactsCheck
            string mismatchText = CheckPluginFacts(stateNumbers, options, companion != None)
            _factsCheckCountdown = FactsCheckEvery
            If mismatchText != ""
                ; Looked at again with the next state: only what differs twice in a row is given up
                _factsCheckCountdown = 0
                SetStringSafely(stateHandle, "plugin_mismatch", mismatchText)
            EndIf
        Else
            _factsCheckCountdown -= 1
        EndIf
        ; What the plugin filled in itself is what the rest of this function goes by
        If !isSittingAsked
            options[StateOptionPlayerSitState] = stateNumbers[StateHeadPlayerSitState]
            options[StateOptionCompanionSitState] = stateNumbers[StateHeadCompanionSitState]
        EndIf
    EndIf

    ; From here on it works out, so what the server asked for is used up
    _wantedAround = false
    _wantedVisible = false
    bool areStatsWanted = _wantedStats
    _wantedStats = false
    string findText = _wantedFind
    _wantedFind = ""
    _wantedListLimit = 0
    bool areThingsWanted = _wantedThings
    _wantedThings = false
    ; A companion that was sent away while it sat would keep sitting for good
    If _seat && !companion
        ReleaseSeat()
    EndIf
    If companion && _expressionName != ""
        SetStringSafely(stateHandle, "companion_expression", _expressionName)
    EndIf
    If companion && _moodName != "" && IsInMood(companion)
        SetStringSafely(stateHandle, "companion_mood", _moodName)
    EndIf
    AddHandTypesToState(stateHandle, companion)
    If companion && _isPassive && _passiveActor == companion
        SKSE_HTTP.setInt(stateHandle, "companion_passive", 1 + ToNumber(_isCalm))
    EndIf
    If companion && _isHolding && _holdActor == companion
        SKSE_HTTP.setInt(stateHandle, "companion_holding", 1)
        If _isCovering
            SKSE_HTTP.setInt(stateHandle, "companion_covering", 1)
        EndIf
    EndIf
    If sightNumbers.Length > 0
        SKSE_HTTP.setIntArray(stateHandle, "sight", sightNumbers)
    EndIf
    AddViewToState(stateHandle, companion)

    ; Only when the server asked for it, as in BuildState: levels and skills, the things close to the viewer,
    ; what carries a name
    If areStatsWanted
        SKSE_HTTP.setIntArray(stateHandle, "stats_player", BuildPlayerStats(player))
        If companion
            SKSE_HTTP.setIntArray(stateHandle, "stats_companion", BuildCompanionStats(companion))
        EndIf
    EndIf
    If areThingsWanted
        string[] thingLines = KI_MCP_Gefaehrte_Native.GetNearbyThings(ThingRadiusMeters, listLimit, viewer)
        If thingLines.Length > 0
            SKSE_HTTP.setStringArray(stateHandle, "things", thingLines)
        EndIf
    EndIf
    If findText != ""
        string[] foundLines = KI_MCP_Gefaehrte_Native.FindByName(findText, MaxFound, viewer)
        SetStringSafely(stateHandle, "found_for", findText)
        If foundLines.Length > 0
            SKSE_HTTP.setStringArray(stateHandle, "found", foundLines)
        EndIf
    EndIf
    AddHeightsToState(stateHandle, viewer)

    ; A whole inventory costs seconds, so it only goes along when the server asked for it
    string wantedInventory = _wantedInventory
    string wantedFilter = _wantedInventoryFilter
    _wantedInventory = ""
    _wantedInventoryFilter = ""
    If wantedInventory == INVENTORY_PLAYER || wantedInventory == INVENTORY_BOTH
        AddWantedInventory(stateHandle, player, "inventory_player", wantedFilter)
    EndIf
    If companion && (wantedInventory == INVENTORY_OWN || wantedInventory == INVENTORY_BOTH)
        AddWantedInventory(stateHandle, companion, "inventory_own", wantedFilter)
        If wantedFilter == ""
            AddSpellsToState(stateHandle, companion)
        EndIf
    EndIf
    ; On what the two sit. The plugin told whether they ride, so someone on foot who does not sit costs no question
    AddSeatToState(stateHandle, player, "player", options[StateOptionPlayerSitState], RideStateOnFoot + stateNumbers[StateHeadPlayerRides])
    If companion
        AddSeatToState(stateHandle, companion, "companion", options[StateOptionCompanionSitState], RideStateOnFoot + stateNumbers[StateHeadCompanionRides])
    EndIf
    If wantedInventory == INVENTORY_CORPSE
        AddCorpseToState(stateHandle, _wantedCorpse)
    EndIf
    If wantedInventory == INVENTORY_MERCHANT
        AddMerchantToState(stateHandle, companion, _wantedCorpse as Actor)
    EndIf
    _wantedCorpse = None
    string wantedBookText = _wantedBookText
    _wantedBookText = ""
    If wantedBookText != ""
        AddBookToState(stateHandle, companion, wantedBookText, GetFormFromHalves(_wantedBookHigh, _wantedBookLow), _wantedBookPage)
    EndIf

    ; What became of loot, move_to and sit since the last state
    string report = _report
    _report = ""
    If report != ""
        SetStringSafely(stateHandle, "report", report)
    EndIf

    ; A horse the game no longer shows under the name this script gave it gets that name back. The state names it
    ; by that name already
    If stateNumbers[StateHeadPlayerHorseNameLost] != 0
        KeepHorseName(GetPlayersHorse())
    EndIf
    If stateNumbers[StateHeadOwnHorseNameLost] != 0
        KeepHorseName(GetOwnHorse())
    EndIf

    ; How long the state took in all, without the two entries that follow. The plugin has written how long it took itself
    float endTime = Utility.GetCurrentRealTime()
    ; The place and the time are worked out first: written in one line with the list itself in the index, the time
    ; never arrived (the log showed 0 for every state)
    int timePlace = stateNumbers[StateHeadLength] + StateTimeOffset
    int totalMilliseconds = ((endTime - startTime) * 1000.0) as int
    stateNumbers[timePlace] = totalMilliseconds
    SKSE_HTTP.setIntArray(stateHandle, KEY_QUICK_NUMBERS, stateNumbers)
    _isQuickStateOk = true
    Return stateHandle
EndFunction

; Compares what the plugin worked out for a state (the first numbers of stateNumbers) with what this script asked
; the game (options), see NativeVersionWithFacts. Returns what differs as a text for the log of the server, or ""
string Function CheckPluginFacts(int[] stateNumbers, int[] options, bool hasCompanion)
    string mismatchText = ""
    int healthGap = stateNumbers[StateHeadPlayerHealth] - options[StateOptionPlayerHealth]
    int companionGap = 0
    If hasCompanion
        companionGap = stateNumbers[StateHeadCompanionHealth] - options[StateOptionCompanionHealth]
    EndIf
    If healthGap > FactsHealthSlack || healthGap < -FactsHealthSlack || companionGap > FactsHealthSlack || companionGap < -FactsHealthSlack
        _healthMismatchCount += 1
        mismatchText = AddToList(mismatchText, "health in percent: plugin " + stateNumbers[StateHeadPlayerHealth] + " and " + stateNumbers[StateHeadCompanionHealth] + ", script " + options[StateOptionPlayerHealth] + " and " + options[StateOptionCompanionHealth] + " (player and companion)")
    ElseIf _healthMismatchCount < FactsMismatchLimit
        _healthMismatchCount = 0
    EndIf
    bool isSittingSame = stateNumbers[StateHeadPlayerSitState] == options[StateOptionPlayerSitState] && stateNumbers[StateHeadPlayerSleepState] == options[StateOptionPlayerSleepState]
    If hasCompanion && stateNumbers[StateHeadCompanionSitState] != options[StateOptionCompanionSitState]
        isSittingSame = false
    EndIf
    If !isSittingSame
        _sittingMismatchCount += 1
        mismatchText = AddToList(mismatchText, "sitting, sleeping, companion sitting: plugin " + stateNumbers[StateHeadPlayerSitState] + " " + stateNumbers[StateHeadPlayerSleepState] + " " + stateNumbers[StateHeadCompanionSitState] + ", script " + options[StateOptionPlayerSitState] + " " + options[StateOptionPlayerSleepState] + " " + options[StateOptionCompanionSitState])
    ElseIf _sittingMismatchCount < FactsMismatchLimit
        _sittingMismatchCount = 0
    EndIf
    If hasCompanion && stateNumbers[StateHeadCompanionRuns] != options[StateOptionCompanionRuns]
        _runningMismatchCount += 1
        mismatchText = AddToList(mismatchText, "companion runs: plugin " + stateNumbers[StateHeadCompanionRuns] + ", script " + options[StateOptionCompanionRuns])
    ElseIf _runningMismatchCount < FactsMismatchLimit
        _runningMismatchCount = 0
    EndIf
    Return mismatchText
EndFunction

; Ref ID, health in percent, dead, in combat, waiting, in the loaded area, distance to the player in meters,
; angle from where the player faces to the companion in degrees (negative = left, positive = right),
; ref ID of whom the companion fights (0 = nobody), direction the companion faces in degrees (0 = north, 90 = east),
; retreating because of flee, ref ID of whom or what the companion is walking to because of move_to, loot or sit (0 = nothing),
; sitting as the game tells it (see SitStateSeated), weapon drawn,
; ref ID of what the companion looks at because of look_at (0 = nothing in particular),
; ref ID of whom the companion follows because of follow with a target (0 = the player or nobody),
; keeps its weapon put away because of sheathe, running, sneaking, and how it sneaks because of sneak (see SneakModeAuto)
int[] Function BuildCompanionValues(Actor companion, Actor player, Actor companionTarget)
    int[] companionValues = new int[22]
    ; The plugin answers most of the plain facts in one go (see NativeVersionWithQuickState)
    int[] companionNumbers
    If _nativeVersion >= NativeVersionWithQuickState
        companionNumbers = KI_MCP_Gefaehrte_Native.GetActorNumbers(companion, player)
    EndIf
    bool isQuick = companionNumbers.Length >= ActorNumberCount
    If companionNumbers.Length >= ActorNumberCountWithSeat
        _companionRideState = RideStateOnFoot + companionNumbers[14]
    EndIf
    bool isToldToWait = false
    If isQuick
        companionValues[0] = companionNumbers[0]
        companionValues[2] = companionNumbers[1]
        companionValues[3] = companionNumbers[2]
        isToldToWait = companionNumbers[13] != 0
        ; Far away (eg left behind in another place) the game has no position worth measuring
        If companionNumbers[9] != 0
            companionValues[5] = 1
            companionValues[6] = companionNumbers[10]
            companionValues[7] = companionNumbers[11]
            companionValues[9] = companionNumbers[6]
        EndIf
        companionValues[8] = companionNumbers[12]
    Else
        companionValues[0] = companion.GetFormID()
        companionValues[2] = ToNumber(companion.IsDead())
        companionValues[3] = ToNumber(companion.IsInCombat())
        isToldToWait = IsWaiting(companion)
        If companion.Is3DLoaded()
            companionValues[5] = 1
            companionValues[6] = ToMeters(companion.GetDistance(player))
            companionValues[7] = player.GetHeadingAngle(companion) as int
            companionValues[9] = companion.GetAngleZ() as int
        EndIf
        If companionTarget
            companionValues[8] = companionTarget.GetFormID()
        EndIf
    EndIf
    companionValues[1] = GetHealthPercent(companion)
    companionValues[4] = ToNumber(isToldToWait || (_isRideHolding && !_rideTarget && IsRideWanted()))
    companionValues[10] = ToNumber(_fleeingActor == companion)
    ; The marker of make_room and move is nothing the AI could name, so that walk is not told.
    ; For move_to with a distance the marker stands for the one it was put in front of
    If _walkShownTarget
        companionValues[11] = _walkShownTarget.GetFormID()
    ElseIf _walkTarget && !_isRoomWalk
        companionValues[11] = _walkTarget.GetFormID()
    ElseIf _rideTarget && _rideTarget != _rideMarker && IsRideWanted()
        ; What the companion rides to
        companionValues[11] = _rideTarget.GetFormID()
    EndIf
    companionValues[12] = companion.GetSitState()
    If isQuick
        companionValues[13] = companionNumbers[7]
    Else
        companionValues[13] = ToNumber(companion.IsWeaponDrawn())
    EndIf
    If _lookTarget
        companionValues[14] = _lookTarget.GetFormID()
    EndIf
    If _hasLeader && _leader
        companionValues[15] = _leader.GetFormID()
    ElseIf _rideLeader && IsRideWanted()
        companionValues[15] = _rideLeader.GetFormID()
    EndIf
    companionValues[16] = ToNumber(_keepsWeaponAway)
    companionValues[17] = ToNumber(companion.IsRunning() || companion.IsSprinting())
    If isQuick
        companionValues[18] = companionNumbers[8]
    Else
        companionValues[18] = ToNumber(companion.IsSneaking())
    EndIf
    companionValues[19] = _sneakMode
    ; Below how many percent of health the companion heals by itself (0 = it does not)
    If !_isAutoHealOff
        companionValues[20] = GetAutoHealPercent()
    EndIf
    If _isLeading && _isLeadPaused
        companionValues[21] = LeadStateWaiting
    ElseIf _isLeading
        companionValues[21] = LeadStateWalking
    EndIf
    Return companionValues
EndFunction

; read: one page of a book or a note for the AI. bookForm is the book itself (its ID from an inventory or from the
; events) or a book that lies in the world (its ref_id from the things). The plugin takes the marks of the game out
; of the text and cuts it into pages. The ID that was asked for goes back too, so that the server can tell
; "that is no book" from "could not look". Reading this way does nothing in the game
Function AddBookToState(int stateHandle, Actor companion, string bookText, Form bookForm, int page)
    SetStringSafely(stateHandle, "book_for", bookText)
    If !bookForm || _nativeVersion < NativeVersionWithEvents
        Return
    EndIf
    string[] bookLines = KI_MCP_Gefaehrte_Native.GetBookText(bookForm, page)
    If bookLines.Length == 0
        Return
    EndIf
    SKSE_HTTP.setStringArray(stateHandle, "book", bookLines)
    ; A companion that carries the book opens it, on the first page
    Form bookBase = bookForm
    ObjectReference bookRef = bookForm as ObjectReference
    If bookRef
        bookBase = bookRef.GetBaseObject()
    EndIf
    If companion && page <= 1 && bookBase && companion.GetItemCount(bookBase) > 0
        PlayReadAnimation(companion)
    EndIf
EndFunction

; The companion opens a book and reads, standing or on a chair, until a command makes it move on or 'gesture'
; with 'stop' ends it. Returns whether the game played it
bool Function PlayReadAnimation(Actor companion)
    If companion.IsDead() || !companion.Is3DLoaded() || companion.IsInCombat() || companion.IsOnMount() || companion.IsSneaking() || _walkTarget || _isLooting
        Return false
    EndIf
    bool isSeated = companion.GetSitState() == SitStateSeated
    If !isSeated && !IsHoldingStill(companion)
        Return false
    EndIf
    int readIdleId = ReadIdleFormId
    string readStartEvent = ReadEvent
    If isSeated
        readIdleId = ChairReadIdleFormId
        readStartEvent = ChairReadEvent
    EndIf
    If PlayGesture(companion, Game.GetForm(readIdleId) as Idle, readStartEvent) == ""
        Return false
    EndIf
    _isGesturing = true
    _isSitGesture = isSeated
    _gestureStopEvent = ""
    Return true
EndFunction

; Whether a character is inside a building (or a cave ...) the player is not in. The game has not loaded that place
bool Function IsInOtherInterior(Actor character, Cell playerCell)
    If character.Is3DLoaded()
        Return false
    EndIf
    Cell characterCell = character.GetParentCell()
    If !characterCell
        Return false
    EndIf
    Return characterCell.IsInterior() && characterCell != playerCell
EndFunction

; ---------------------------------------------------------------------- stats
; What the player can do, for the AI to talk about. Only on request: every number is a question to the game

; The names of the eighteen skills as the game knows them, in the order the server expects them
; (PLAYER_SKILLS in src/companion/game_state.py of the Mantella fork)
string[] Function GetSkillNames()
    string[] skills = new string[18]
    skills[0] = "OneHanded"
    skills[1] = "TwoHanded"
    skills[2] = "Marksman"
    skills[3] = "Block"
    skills[4] = "Smithing"
    skills[5] = "HeavyArmor"
    skills[6] = "LightArmor"
    skills[7] = "Pickpocket"
    skills[8] = "Lockpicking"
    skills[9] = "Sneak"
    skills[10] = "Alchemy"
    skills[11] = "Speechcraft"
    skills[12] = "Alteration"
    skills[13] = "Conjuration"
    skills[14] = "Destruction"
    skills[15] = "Illusion"
    skills[16] = "Restoration"
    skills[17] = "Enchanting"
    Return skills
EndFunction

; Level, health, magicka and stamina as they are now, magicka and stamina in percent, the weight carried and
; the most that can be carried, perk points not spent yet, the experience gathered in this level and
; how much it takes to reach the next one, then the eighteen skills (see GetSkillNames)
int[] Function BuildPlayerStats(Actor player)
    int[] stats = new int[29]
    int level = player.GetLevel()
    stats[0] = level
    stats[1] = player.GetActorValue("Health") as int
    stats[2] = player.GetActorValue("Magicka") as int
    stats[3] = player.GetActorValue("Stamina") as int
    stats[4] = (player.GetActorValuePercentage("Magicka") * 100.0 + 0.5) as int
    stats[5] = (player.GetActorValuePercentage("Stamina") * 100.0 + 0.5) as int
    stats[6] = player.GetActorValue("InventoryWeight") as int
    stats[7] = player.GetActorValue("CarryWeight") as int
    stats[8] = Game.GetPerkPoints()
    stats[9] = Game.GetPlayerExperience() as int
    stats[10] = Game.GetExperienceForLevel(level) as int
    string[] skills = GetSkillNames()
    int index = 0
    While index < skills.Length
        stats[11 + index] = player.GetActorValue(skills[index]) as int
        index += 1
    EndWhile
    Return stats
EndFunction

; Level, health, magicka and stamina as they are now, magicka and stamina in percent
int[] Function BuildCompanionStats(Actor companion)
    int[] stats = new int[6]
    stats[0] = companion.GetLevel()
    stats[1] = companion.GetActorValue("Health") as int
    stats[2] = companion.GetActorValue("Magicka") as int
    stats[3] = companion.GetActorValue("Stamina") as int
    stats[4] = (companion.GetActorValuePercentage("Magicka") * 100.0 + 0.5) as int
    stats[5] = (companion.GetActorValuePercentage("Stamina") * 100.0 + 0.5) as int
    Return stats
EndFunction

; ---------------------------------------------------------------- inventory

Form Function GetGold()
    If !_gold
        _gold = Game.GetFormFromFile(GoldFormId, GoldFile)
    EndIf
    Return _gold
EndFunction

; What the companion holds: always two texts, "R:" and "L:" followed by the name of what is in that hand (nothing = empty hand).
; A shield counts as the left hand. A weapon for both hands is only named for the right hand
Function AddHandsToState(int stateHandle, Actor companion)
    ; The plugin answers this in one go
    If _nativeVersion >= NativeVersionWithCollecting
        string[] handNames = KI_MCP_Gefaehrte_Native.GetHandNames(companion)
        If handNames.Length == 2
            SKSE_HTTP.setStringArray(stateHandle, "hands", handNames)
            Return
        EndIf
    EndIf
    Form rightHand = companion.GetEquippedObject(HandRight)
    Form leftHand = companion.GetEquippedObject(HandLeft)
    If !leftHand
        leftHand = companion.GetEquippedShield()
    EndIf
    string[] hands = new string[2]
    hands[0] = "R:"
    hands[1] = "L:"
    If rightHand
        hands[0] = "R:" + rightHand.GetName()
    EndIf
    If leftHand && leftHand != rightHand
        hands[1] = "L:" + leftHand.GetName()
    EndIf
    SKSE_HTTP.setStringArray(stateHandle, "hands", hands)
EndFunction

; The inventory of the player, of the companion, of a body or of a container as two lists under keyName and keyName + "_names".
; Numbers: first how many kinds of items there are in all (more than MaxInventoryItems are cut off), then per item
; form ID, how many, form type, worn or held (1 or 0). An item without a name (the game hides those) stays all 0.
; Names: one text per item, its place in the list of numbers (from 0), a colon and the name
; ---------------------------------------------------------------------- spells
; The spells of the companion are those it learned while playing (they belong to the character in the world) and those
; it has from the start (they belong to what the game made the character from). Only what costs magicka counts:
; that leaves out the abilities and powers the game also keeps as spells

bool Function IsCastableSpell(Spell candidate)
    Return candidate && candidate.GetName() != "" && candidate.GetMagickaCost() > 0
EndFunction

; The spell at this place among all spells of the companion (learned ones first), or None
Spell Function GetSpellAt(Actor companion, int place)
    int learnedCount = companion.GetSpellCount()
    If place < learnedCount
        Return companion.GetNthSpell(place)
    EndIf
    ActorBase companionBase = companion.GetActorBase()
    If companionBase && place - learnedCount < companionBase.GetSpellCount()
        Return companionBase.GetNthSpell(place - learnedCount)
    EndIf
    Return None
EndFunction

int Function GetSpellPlaces(Actor companion)
    int places = companion.GetSpellCount()
    ActorBase companionBase = companion.GetActorBase()
    If companionBase
        places += companionBase.GetSpellCount()
    EndIf
    Return places
EndFunction

; The spell the companion knows that is wantedForm, or, if that is None, the one with exactly this name
; (capitals do not matter). None if it knows no such spell
Spell Function FindKnownSpell(Actor companion, Form wantedForm, string wantedName)
    int places = GetSpellPlaces(companion)
    int place = 0
    While place < places
        Spell candidate = GetSpellAt(companion, place)
        If IsCastableSpell(candidate)
            If wantedForm
                If candidate == wantedForm
                    Return candidate
                EndIf
            ElseIf wantedName != "" && candidate.GetName() == wantedName
                Return candidate
            EndIf
        EndIf
        place += 1
    EndWhile
    Return None
EndFunction

; Goes along with the own inventory. "spells": how many spells there are, then ValuesPerSpell numbers per spell:
; its form ID and what it costs in magicka. "spells_names": the names, built like the names of the inventory
Function AddSpellsToState(int stateHandle, Actor companion)
    int places = GetSpellPlaces(companion)
    int[] foundIds = Utility.CreateIntArray(MaxSpells)
    int[] foundCosts = Utility.CreateIntArray(MaxSpells)
    string[] foundNames = Utility.CreateStringArray(MaxSpells)
    int foundCount = 0
    int place = 0
    While place < places && foundCount < MaxSpells
        Spell candidate = GetSpellAt(companion, place)
        ; A spell that is in both lists is only listed once
        If IsCastableSpell(candidate) && foundIds.Find(candidate.GetFormID()) < 0
            foundIds[foundCount] = candidate.GetFormID()
            foundCosts[foundCount] = candidate.GetMagickaCost()
            foundNames[foundCount] = candidate.GetName()
            foundCount += 1
        EndIf
        place += 1
    EndWhile
    int[] spellValues = Utility.CreateIntArray(1 + foundCount * ValuesPerSpell)
    spellValues[0] = foundCount
    SKSE_HTTP.setIntArray(stateHandle, "spells", spellValues)
    If foundCount == 0
        Return
    EndIf
    string[] spellNames = Utility.CreateStringArray(foundCount)
    int index = 0
    While index < foundCount
        spellValues[1 + index * ValuesPerSpell] = foundIds[index]
        spellValues[2 + index * ValuesPerSpell] = foundCosts[index]
        spellNames[index] = (index as string) + ":" + foundNames[index]
        index += 1
    EndWhile
    SKSE_HTTP.setIntArray(stateHandle, "spells", spellValues)
    SKSE_HTTP.setStringArray(stateHandle, "spells_names", spellNames)
EndFunction

Function AddInventoryToState(int stateHandle, ObjectReference owner, string keyName)
    If AddInventoryLines(stateHandle, owner, keyName, InventoryFilterAll)
        Return
    EndIf
    ; Only a character can wear or hold something
    Actor ownerActor = owner as Actor
    bool isPlayerInventory = owner == Game.GetPlayer()
    int totalCount = owner.GetNumItems()
    int itemCount = totalCount
    If itemCount > MaxInventoryItems
        itemCount = MaxInventoryItems
    EndIf
    int[] itemValues = Utility.CreateIntArray(1 + itemCount * ValuesPerItem)
    itemValues[0] = totalCount
    If itemCount == 0
        SKSE_HTTP.setIntArray(stateHandle, keyName, itemValues)
        Return
    EndIf

    string[] itemNames = Utility.CreateStringArray(itemCount)
    int index = 0
    While index < itemCount
        Form item = owner.GetNthForm(index)
        If item
            FillItem(itemValues, itemNames, index, owner, ownerActor, isPlayerInventory, item)
        EndIf
        index += 1
    EndWhile
    SKSE_HTTP.setIntArray(stateHandle, keyName, itemValues)
    SKSE_HTTP.setStringArray(stateHandle, keyName + "_names", itemNames)
EndFunction

; One item of an inventory list: its four numbers and its name (see ValuesPerItem). Nothing for an item without a name
Function FillItem(int[] itemValues, string[] itemNames, int index, ObjectReference owner, Actor ownerActor, bool isPlayerInventory, Form item)
    If !item
        Return
    EndIf
    string itemName = item.GetName()
    If itemName == ""
        Return
    EndIf
    int start = 1 + index * ValuesPerItem
    int itemType = item.GetType()
    int flags = 0
    itemValues[start] = item.GetFormID()
    itemValues[start + 1] = owner.GetItemCount(item)
    itemValues[start + 2] = itemType
    If ownerActor && (itemType == FormTypeWeapon || itemType == FormTypeArmor || itemType == FormTypeAmmo || itemType == FormTypeLight)
        flags = ToNumber(ownerActor.IsEquipped(item))
    EndIf
    If isPlayerInventory && Game.IsObjectFavorited(item)
        flags += ItemFlagFavorite
    EndIf
    If ownerActor && IsFavoriteItem(ownerActor, item)
        flags += ItemFlagFavorite
    EndIf
    itemValues[start + 3] = flags + ItemKindStep * GetItemKind(item, itemType)
    itemNames[index] = (index as string) + ":" + itemName
EndFunction

; What kind of weapon or armor an item is (see ItemKindStep), 0 for everything else
int Function GetItemKind(Form item, int itemType)
    If itemType == FormTypeWeapon
        Return (item as Weapon).GetWeaponType() + 1
    EndIf
    If itemType != FormTypeArmor
        Return 0
    EndIf
    int slotMask = (item as Armor).GetSlotMask()
    If Math.LogicalAnd(slotMask, SlotMaskShield) != 0
        Return ItemKindShield
    ElseIf Math.LogicalAnd(slotMask, SlotMaskBody) != 0
        Return ItemKindBody
    ElseIf Math.LogicalAnd(slotMask, SlotMaskHead + SlotMaskHair + SlotMaskCirclet) != 0
        Return ItemKindHead
    ElseIf Math.LogicalAnd(slotMask, SlotMaskHands) != 0
        Return ItemKindHands
    ElseIf Math.LogicalAnd(slotMask, SlotMaskFeet) != 0
        Return ItemKindFeet
    ElseIf Math.LogicalAnd(slotMask, SlotMaskAmulet) != 0
        Return ItemKindAmulet
    ElseIf Math.LogicalAnd(slotMask, SlotMaskRing) != 0
        Return ItemKindRing
    EndIf
    Return ItemKindOtherArmor
EndFunction

; A short inventory list: only the items handed over (places without an item are left out), in the form of
; AddInventoryToState. For the favorites of the companion and for what a character wears and holds, which the script
; can tell without going through the whole inventory
Function AddItemsToState(int stateHandle, Actor owner, string keyName, Form[] items)
    int[] itemValues = Utility.CreateIntArray(1 + items.Length * ValuesPerItem)
    string[] itemNames = Utility.CreateStringArray(items.Length)
    bool isPlayerInventory = owner == Game.GetPlayer()
    int foundCount = 0
    int index = 0
    While index < items.Length
        If items[index] && owner.GetItemCount(items[index]) > 0
            FillItem(itemValues, itemNames, index, owner, owner, isPlayerInventory, items[index])
            foundCount += 1
        EndIf
        index += 1
    EndWhile
    itemValues[0] = foundCount
    SKSE_HTTP.setIntArray(stateHandle, keyName, itemValues)
    SKSE_HTTP.setStringArray(stateHandle, keyName + "_names", itemNames)
EndFunction

; What a character holds in its hands and wears on the parts of the body that count. Arrows and spells are not among them
Form[] Function GetEquippedForms(Actor owner)
    Form[] equipped = Utility.CreateFormArray(EquippedPlaceCount)
    int count = AddEquippedForm(equipped, 0, owner.GetEquippedWeapon())
    count = AddEquippedForm(equipped, count, owner.GetEquippedWeapon(true))
    count = AddEquippedForm(equipped, count, owner.GetEquippedShield())
    count = AddEquippedForm(equipped, count, owner.GetWornForm(SlotMaskBody))
    count = AddEquippedForm(equipped, count, owner.GetWornForm(SlotMaskHead))
    count = AddEquippedForm(equipped, count, owner.GetWornForm(SlotMaskHair))
    count = AddEquippedForm(equipped, count, owner.GetWornForm(SlotMaskCirclet))
    count = AddEquippedForm(equipped, count, owner.GetWornForm(SlotMaskHands))
    count = AddEquippedForm(equipped, count, owner.GetWornForm(SlotMaskFeet))
    count = AddEquippedForm(equipped, count, owner.GetWornForm(SlotMaskAmulet))
    AddEquippedForm(equipped, count, owner.GetWornForm(SlotMaskRing))
    Return equipped
EndFunction

int Function AddEquippedForm(Form[] equipped, int count, Form item)
    If !item || equipped.Find(item) >= 0
        Return count
    EndIf
    equipped[count] = item
    Return count + 1
EndFunction

; The inventory of the player or of the companion for the state, the whole of it or only a part (see
; KEY_COMMAND_INVENTORY_FILTER). The favorites of the player can only be found by going through everything,
; so there the whole inventory is sent and the server picks them out
; An inventory as the SKSE plugin lists it, in one go: one text per item under keyName + "_lines" (see
; KI_MCP_Gefaehrte_Native.psc). The script itself has to ask the game several questions per item, which took longer
; than the server waits for the inventory of a player who carries a lot. Returns false if the plugin is too old
bool Function AddInventoryLines(int stateHandle, ObjectReference owner, string keyName, int filterNumber)
    If _nativeVersion < NativeVersionWithActions
        Return false
    EndIf
    ; The favorites of the companion are the script's own list. The plugin knows those of the player itself
    Form[] marked = _favoriteItems
    If owner != _favoriteOwner || marked.Length == 0
        marked = Utility.CreateFormArray(1)
    EndIf
    string[] itemLines = KI_MCP_Gefaehrte_Native.GetInventoryLines(owner, filterNumber, MaxInventoryItems, marked)
    If itemLines.Length == 0
        Return false
    EndIf
    SKSE_HTTP.setStringArray(stateHandle, keyName + "_lines", itemLines)
    Return true
EndFunction

Function AddWantedInventory(int stateHandle, Actor owner, string keyName, string filter)
    int filterNumber = InventoryFilterAll
    If filter == FILTER_EQUIPPED
        filterNumber = InventoryFilterEquipped
    ElseIf filter == FILTER_FAVORITES
        filterNumber = InventoryFilterFavorites
    EndIf
    If AddInventoryLines(stateHandle, owner, keyName, filterNumber)
        Return
    EndIf
    If filter == FILTER_EQUIPPED
        AddItemsToState(stateHandle, owner, keyName, GetEquippedForms(owner))
    ElseIf filter == FILTER_FAVORITES && owner != Game.GetPlayer()
        Form[] favorites = _favoriteItems
        If owner != _favoriteOwner || favorites.Length == 0
            favorites = Utility.CreateFormArray(1)
        EndIf
        AddItemsToState(stateHandle, owner, keyName, favorites)
    Else
        AddInventoryToState(stateHandle, owner, keyName)
    EndIf
EndFunction

; What a merchant offers and what the companion could sell to it, as the plugin lists it (see GetMerchantLines there),
; under "merchant_lines". Nothing without the plugin that knows merchants
Function AddMerchantToState(int stateHandle, Actor companion, Actor merchant)
    If !merchant || !companion || _nativeVersion < NativeVersionWithTrade
        Return
    EndIf
    string[] merchantLines = KI_MCP_Gefaehrte_Native.GetMerchantLines(merchant, companion, MaxWares)
    If merchantLines.Length > 0
        SKSE_HTTP.setStringArray(stateHandle, "merchant_lines", merchantLines)
    EndIf
EndFunction

; What a dead character carries or a container holds, for loot. Three numbers under "corpse": its ref ID,
; whether it is a container (1) or a body (0), and whether it is locked. Its name under "corpse_name",
; and its things under "inventory_corpse" like the other inventories (not for a locked container, nobody can look into that).
; Nothing at all if there is no such body or container in the loaded area
Function AddCorpseToState(int stateHandle, ObjectReference owner)
    If !owner || !owner.Is3DLoaded()
        Return
    EndIf
    Actor ownerActor = owner as Actor
    bool isContainer = false
    bool isLocked = false
    If ownerActor
        If !ownerActor.IsDead()
            Return
        EndIf
    Else
        isContainer = IsContainer(owner)
        If !isContainer
            Return
        EndIf
        isLocked = owner.IsLocked()
    EndIf
    int[] corpseValues = new int[3]
    corpseValues[0] = owner.GetFormID()
    corpseValues[1] = ToNumber(isContainer)
    corpseValues[2] = ToNumber(isLocked)
    SKSE_HTTP.setIntArray(stateHandle, "corpse", corpseValues)
    SetStringSafely(stateHandle, "corpse_name", owner.GetDisplayName())
    If !isLocked
        AddInventoryToState(stateHandle, owner, "inventory_corpse")
    EndIf
EndFunction

; Whether a thing in the world is a container (a chest, a barrel, a sack ...)
bool Function IsContainer(ObjectReference target)
    Form baseForm = target.GetBaseObject()
    Return baseForm && baseForm.GetType() == FormTypeContainer
EndFunction

; ------------------------------------------------------------------- nearby
; The characters around the viewer (the player, or the companion if the server asked for that), living and dead,
; without the player and the companion. The position, the cell and "indoors" are those of the viewer.
; If there are more than fit into the list, the living win over the dead, and among each the closest ones.
; The server sorts the list. If nobody is around, the state gets no "nearby" entries at all

Function AddNearbyToState(int stateHandle, Actor player, Actor viewer, float viewerX, float viewerY, float viewerZ, Cell viewerCell, bool isInterior, Actor companion, Actor companionTarget, int listLimit)
    ; The length of these arrays is the highest number of characters that can get listed (HighestListLimit),
    ; listLimit is how many of the places are used this time. Papyrus only takes a plain number as the length of a new array
    Actor[] found = new Actor[30]
    float[] distances = new float[30]
    bool[] deadFlags = new bool[30]
    ; Characters that were looked at and do not belong into the list. Outdoors the same character
    ; is drawn several times, and with this list looking at it again costs no question to the game
    Actor[] rejected = new Actor[20]
    int foundCount = 0
    float radius = NearbyRadiusMeters * GameUnitsPerMeter
    ; Outdoors the plugin lists the characters of the whole loaded area, hostile ones first. The script alone only
    ; reaches the cell the viewer stands in (about 60 meters wide) and a few characters picked at random
    bool isWideScan = !isInterior && _nativeVersion >= NativeVersionWithAround
    If isWideScan
        radius = NearbyOutdoorRadiusMeters * GameUnitsPerMeter
    EndIf

    ; Whoever the companion fights belongs into the list first
    foundCount = AddNearbyActor(found, distances, deadFlags, rejected, foundCount, companionTarget, player, companion, viewer, radius, listLimit)

    If isWideScan
        ; The companion may be among them, and with 'visible' some drop out again: so more are fetched than fit
        int aroundCount = listLimit + 1
        If _isVisibleOnlyScan
            aroundCount = HighestListLimit * 2
        EndIf
        Actor[] around = KI_MCP_Gefaehrte_Native.GetCharactersAround(viewer, NearbyOutdoorRadiusMeters as int, aroundCount)
        int aroundIndex = 0
        While aroundIndex < around.Length && foundCount < listLimit
            Actor aroundActor = around[aroundIndex]
            If aroundActor && aroundActor != player && aroundActor != companion && found.Find(aroundActor) < 0
                If !_isVisibleOnlyScan || CanSee(viewer, player, aroundActor)
                    found[foundCount] = aroundActor
                    distances[foundCount] = aroundActor.GetDistance(viewer)
                    deadFlags[foundCount] = aroundActor.IsDead()
                    foundCount += 1
                EndIf
            EndIf
            aroundIndex += 1
        EndWhile
    ElseIf viewerCell
        int refCount = viewerCell.GetNumRefs(FormTypeNpc)
        int refIndex = 0
        While refIndex < refCount
            foundCount = AddNearbyActor(found, distances, deadFlags, rejected, foundCount, viewerCell.GetNthRef(refIndex, FormTypeNpc) as Actor, player, companion, viewer, radius, listLimit)
            refIndex += 1
        EndWhile

        If !isInterior
            int sampleIndex = 0
            While sampleIndex < RandomSampleCount
                foundCount = AddNearbyActor(found, distances, deadFlags, rejected, foundCount, Game.FindRandomActor(viewerX, viewerY, viewerZ, radius), player, companion, viewer, radius, listLimit)
                sampleIndex += 1
            EndWhile
        EndIf
    EndIf

    If foundCount == 0
        Return
    EndIf

    ; Five numbers per character: ref ID, distance to the viewer in meters,
    ; angle from where the viewer faces to the character in degrees (negative = left, positive = right),
    ; hostile to the player, dead. The dead are never hostile: for them the fourth number is how many different
    ; items they carry, plus 1 (0 = the plugin is too old to count)
    int[] nearbyValues = Utility.CreateIntArray(foundCount * ValuesPerNearby)
    ; One text per character: its place in the list, a colon and its name, eg "0:Bandit".
    ; SKSE_HTTP drops every name that is not valid UTF-8 without a word, so the server could not count the places
    string[] nearbyNames = Utility.CreateStringArray(foundCount)
    int index = 0
    While index < foundCount
        Actor nearbyActor = found[index]
        int valueIndex = index * ValuesPerNearby
        nearbyValues[valueIndex] = nearbyActor.GetFormID()
        nearbyValues[valueIndex + 1] = ToMeters(distances[index])
        nearbyValues[valueIndex + 2] = viewer.GetHeadingAngle(nearbyActor) as int
        If deadFlags[index]
            nearbyValues[valueIndex + 4] = 1
            If _nativeVersion >= NativeVersionWithLoot
                nearbyValues[valueIndex + 3] = KI_MCP_Gefaehrte_Native.GetLootCount(nearbyActor) + 1
            EndIf
        Else
            nearbyValues[valueIndex + 3] = ToNumber(nearbyActor.IsHostileToActor(player))
        EndIf
        nearbyNames[index] = (index as string) + ":" + nearbyActor.GetDisplayName()
        index += 1
    EndWhile
    SKSE_HTTP.setIntArray(stateHandle, "nearby", nearbyValues)
    SKSE_HTTP.setStringArray(stateHandle, "nearby_names", nearbyNames)
EndFunction

; The same list from the plugin, in one go instead of several questions per character (see NativeVersionWithQuickState).
; Returns false if the plugin cannot look around in this game: then the script has to do it itself
bool Function AddQuickNearby(int stateHandle, Actor viewer, Actor companion, bool isIndoors, int listLimit)
    float radiusMeters = NearbyOutdoorRadiusMeters
    If isIndoors
        radiusMeters = NearbyRadiusMeters
    EndIf
    int[] nearbyValues = KI_MCP_Gefaehrte_Native.GetNearbyValues(viewer, companion, radiusMeters as int, listLimit)
    If nearbyValues.Length == 1
        Return false
    EndIf
    If nearbyValues.Length >= ValuesPerNearby
        SKSE_HTTP.setIntArray(stateHandle, "nearby", nearbyValues)
        SKSE_HTTP.setStringArray(stateHandle, "nearby_names", KI_MCP_Gefaehrte_Native.GetNearbyNames())
    EndIf
    Return true
EndFunction

; Puts the candidate into the list if it is a character in reach, living or dead, that is not listed yet.
; Returns the new number of listed characters
int Function AddNearbyActor(Actor[] found, float[] distances, bool[] deadFlags, Actor[] rejected, int foundCount, Actor candidate, Actor player, Actor companion, Actor viewer, float radius, int listLimit)
    If !candidate || candidate == player || candidate == companion
        Return foundCount
    EndIf
    If found.Find(candidate) >= 0 || rejected.Find(candidate) >= 0
        Return foundCount
    EndIf
    ; The distance comes first because most characters that do not belong into the list are too far away.
    ; Disabled characters and characters outside the loaded area have no body in the world
    float distance = candidate.GetDistance(viewer)
    If distance > radius || !candidate.Is3DLoaded()
        RememberRejected(rejected, candidate)
        Return foundCount
    EndIf
    ; STATE with 'visible': only who the viewer can see. That costs one more question per character, so it comes last
    If _isVisibleOnlyScan && !CanSee(viewer, player, candidate)
        RememberRejected(rejected, candidate)
        Return foundCount
    EndIf
    bool isDead = candidate.IsDead()

    If foundCount < listLimit
        found[foundCount] = candidate
        distances[foundCount] = distance
        deadFlags[foundCount] = isDead
        Return foundCount + 1
    EndIf

    ; The list is full. The living come first: a living candidate takes the place of the farthest dead one.
    ; Among its own kind (living or dead) the candidate takes the place of the farthest one if it is closer
    int farthestLiving = -1
    int farthestDead = -1
    int index = 0
    While index < foundCount
        If deadFlags[index]
            If farthestDead < 0 || distances[index] > distances[farthestDead]
                farthestDead = index
            EndIf
        ElseIf farthestLiving < 0 || distances[index] > distances[farthestLiving]
            farthestLiving = index
        EndIf
        index += 1
    EndWhile
    int placeToTake = -1
    If farthestDead >= 0 && (!isDead || distance < distances[farthestDead])
        placeToTake = farthestDead
    ElseIf !isDead && farthestLiving >= 0 && distance < distances[farthestLiving]
        placeToTake = farthestLiving
    EndIf
    If placeToTake >= 0
        RememberRejected(rejected, found[placeToTake])
        found[placeToTake] = candidate
        distances[placeToTake] = distance
        deadFlags[placeToTake] = isDead
    Else
        RememberRejected(rejected, candidate)
    EndIf
    Return foundCount
EndFunction

; Whether the viewer can see the character: it lies in front of the viewer and no wall is in between.
; For the player the game checks the line of sight only within the view of the camera, so a character the player
; does not look at counts as not seen. In VR that is where the head looks. For the companion the script itself
; only counts what lies within VisibleHalfAngleDegrees of where it faces
bool Function CanSee(Actor viewer, Actor player, Actor candidate)
    If viewer != player
        float angle = viewer.GetHeadingAngle(candidate)
        If angle > VisibleHalfAngleDegrees || angle < -VisibleHalfAngleDegrees
            Return false
        EndIf
    EndIf
    Return viewer.HasLOS(candidate)
EndFunction

; If the list of rejected characters is full, the candidate is simply looked at again next time
Function RememberRejected(Actor[] rejected, Actor candidate)
    int freeIndex = rejected.Find(None)
    If freeIndex >= 0
        rejected[freeIndex] = candidate
    EndIf
EndFunction

; ------------------------------------------------------------------- commands

; report_state from a server that sends what the state should carry as one list of numbers (see
; KEY_COMMAND_STATE_OPTIONS): reads it with as few questions as possible. Returns false if the list is not there,
; then RunCommands reads the single entries as before
bool Function ReadWantedState(int reportHandle)
    int[] wantedOptions = SKSE_HTTP.getIntArray(reportHandle, KEY_COMMAND_STATE_OPTIONS)
    If wantedOptions.Length < WantedOptionCount
        Return false
    EndIf
    _wantedListLimit = wantedOptions[WantedOptionListLimit]
    _wantedThings = wantedOptions[WantedOptionThings] != 0
    _wantedAround = wantedOptions[WantedOptionAround] != 0
    _wantedStats = wantedOptions[WantedOptionStats] != 0
    _wantedVisible = wantedOptions[WantedOptionVisible] != 0
    _wantedSpace = wantedOptions[WantedOptionSpace] != 0
    _wantedSpaceMeters = wantedOptions[WantedOptionSpaceMeters]
    _wantedSpaceDegrees = wantedOptions[WantedOptionSpaceDegrees]
    _wantedSpaceFromFacing = wantedOptions[WantedOptionSpaceFacing] != 0
    _wantedSpaceAngle = wantedOptions[WantedOptionSpaceAngle]
    _wantedViewColumns = 0
    _wantedViewRows = 0
    If wantedOptions.Length > WantedOptionViewRows
        _wantedViewColumns = wantedOptions[WantedOptionViewColumns]
        _wantedViewRows = wantedOptions[WantedOptionViewRows]
    EndIf
    _wantedBookHigh = wantedOptions[WantedOptionReadHigh]
    _wantedBookLow = wantedOptions[WantedOptionReadLow]
    _wantedBookPage = wantedOptions[WantedOptionReadPage]
    _isMuteWanted = wantedOptions[WantedOptionMute] != 0
    _isSlowStateWanted = wantedOptions[WantedOptionSlow] != 0
    ; The texts are only read if there are any
    _wantedInventory = ""
    If wantedOptions[WantedOptionHasInventory] != 0
        _wantedInventory = SKSE_HTTP.getString(reportHandle, KEY_COMMAND_DETAIL, "")
    EndIf
    _wantedFind = ""
    If wantedOptions[WantedOptionHasFind] != 0
        _wantedFind = SKSE_HTTP.getString(reportHandle, KEY_COMMAND_FIND, "")
    EndIf
    _wantedInventoryFilter = ""
    If wantedOptions[WantedOptionHasFilter] != 0
        _wantedInventoryFilter = SKSE_HTTP.getString(reportHandle, KEY_COMMAND_INVENTORY_FILTER, "")
    EndIf
    _wantedBookText = ""
    If wantedOptions[WantedOptionHasRead] != 0
        _wantedBookText = SKSE_HTTP.getString(reportHandle, KEY_COMMAND_READ, "")
    EndIf
    If _wantedInventory == INVENTORY_CORPSE || _wantedInventory == INVENTORY_MERCHANT
        _wantedCorpse = GetFormFromHalves(wantedOptions[WantedOptionTargetHigh], wantedOptions[WantedOptionTargetLow]) as ObjectReference
    EndIf
    Return true
EndFunction

; Returns the handles of the results that go to the server with the next request
int[] Function RunCommands(int[] commandHandles)
    int resultCount = 0
    int index = 0
    While index < commandHandles.Length
        If SKSE_HTTP.getString(commandHandles[index], KEY_COMMAND_ACTION, "") != ACTION_REPORT_STATE
            resultCount += 1
        ElseIf ReadWantedState(commandHandles[index])
            ; A newer server sent what the state should carry in one list. It is read
        Else
            _wantedInventory = SKSE_HTTP.getString(commandHandles[index], KEY_COMMAND_DETAIL, "")
            _wantedListLimit = SKSE_HTTP.getInt(commandHandles[index], KEY_COMMAND_COUNT, 0)
            _wantedThings = SKSE_HTTP.getInt(commandHandles[index], KEY_COMMAND_THINGS, 0) != 0
            _wantedAround = SKSE_HTTP.getInt(commandHandles[index], KEY_COMMAND_AROUND, 0) != 0
            _wantedStats = SKSE_HTTP.getInt(commandHandles[index], KEY_COMMAND_STATS, 0) != 0
            _wantedVisible = SKSE_HTTP.getInt(commandHandles[index], KEY_COMMAND_VISIBLE, 0) != 0
            _wantedSpace = SKSE_HTTP.getInt(commandHandles[index], KEY_COMMAND_SPACE, 0) != 0
            _wantedSpaceMeters = SKSE_HTTP.getInt(commandHandles[index], KEY_COMMAND_SPACE_METERS, 0)
            _wantedSpaceDegrees = SKSE_HTTP.getInt(commandHandles[index], KEY_COMMAND_SPACE_DEGREES, -1)
            _wantedSpaceFromFacing = SKSE_HTTP.getInt(commandHandles[index], KEY_COMMAND_SPACE_FACING, 0) != 0
            _wantedSpaceAngle = SKSE_HTTP.getInt(commandHandles[index], KEY_COMMAND_SPACE_ANGLE, SpaceFullCircleDegrees)
            _wantedFind = SKSE_HTTP.getString(commandHandles[index], KEY_COMMAND_FIND, "")
            _wantedInventoryFilter = SKSE_HTTP.getString(commandHandles[index], KEY_COMMAND_INVENTORY_FILTER, "")
            _wantedBookText = SKSE_HTTP.getString(commandHandles[index], KEY_COMMAND_READ, "")
            _wantedBookHigh = SKSE_HTTP.getInt(commandHandles[index], KEY_COMMAND_READ_HIGH, 0)
            _wantedBookLow = SKSE_HTTP.getInt(commandHandles[index], KEY_COMMAND_READ_LOW, 0)
            _wantedBookPage = SKSE_HTTP.getInt(commandHandles[index], KEY_COMMAND_READ_PAGE, 1)
            _isMuteWanted = SKSE_HTTP.getInt(commandHandles[index], KEY_COMMAND_MUTE, 0) != 0
            If _wantedInventory == INVENTORY_CORPSE || _wantedInventory == INVENTORY_MERCHANT
                _wantedCorpse = GetTargetForm(commandHandles[index]) as ObjectReference
            EndIf
        EndIf
        index += 1
    EndWhile

    int[] resultHandles
    If resultCount == 0
        ; Only report_state: nothing to do, the next request carries the fresh state anyway
        Return resultHandles
    EndIf

    resultHandles = Utility.CreateIntArray(resultCount)
    int resultIndex = 0
    index = 0
    While index < commandHandles.Length
        string actionName = SKSE_HTTP.getString(commandHandles[index], KEY_COMMAND_ACTION, "")
        If actionName != ACTION_REPORT_STATE
            resultHandles[resultIndex] = RunCommand(commandHandles[index], actionName)
            resultIndex += 1
        EndIf
        index += 1
    EndWhile
    Return resultHandles
EndFunction

int Function RunCommand(int commandHandle, string actionName)
    bool isOk = false
    string resultText = ""
    Actor companion = GetCompanion()
    ; A companion that got somewhere without its horse is on foot, whatever it was told before
    EndImpossibleRide(companion)
    ; A target the game keeps but does not show is no target (see GetAbsentTargetText)
    string absentText = ""
    If companion && IsKnownAction(actionName)
        absentText = GetAbsentTargetText(commandHandle, actionName)
    EndIf
    ; give and take with several items carry them as a list of numbers (see KEY_COMMAND_ITEMS)
    int[] handOverValues
    If actionName == ACTION_GIVE || actionName == ACTION_TAKE || actionName == ACTION_DROP
        handOverValues = SKSE_HTTP.getIntArray(commandHandle, KEY_COMMAND_ITEMS)
    EndIf
    If !IsKnownAction(actionName)
        resultText = "The game mod cannot do '" + actionName + "' yet. So far it can do follow, wait, attack, stand_down, flee, move_to, move, enter, open, close, make_room, face, loot, pick_up, sit, sleep, look_at, gesture, expression, mood, say, sheathe, draw, cast_spell, claim_horse, mount, dismount, ride_lock, call_horse, rename_horse, sneak, lead, auto_heal, buy, sell, equip, unequip, give, take, drop and store."
    ElseIf !companion
        resultText = "You have no character in the game yet. The player has to take a follower along first, then that follower is you."
    ElseIf companion.IsDead()
        resultText = "Your character is dead."
    ElseIf absentText != ""
        resultText = absentText
    ElseIf IsRideWanted() && (actionName == ACTION_MOVE_TO || actionName == ACTION_MOVE || actionName == ACTION_WAIT || actionName == ACTION_FOLLOW)
        ; In the saddle these mean: ride there, stay here, ride after someone
        resultText = DoRideMove(companion, actionName, commandHandle)
        isOk = _isRideMoveOk
    ElseIf actionName == ACTION_RENAME_HORSE
        string renameText = SKSE_HTTP.getString(commandHandle, KEY_COMMAND_TARGET, "")
        string newHorseName = SKSE_HTTP.getString(commandHandle, KEY_COMMAND_DETAIL, "")
        Actor renamedHorse = GetOwnHorse()
        If renameText != ""
            renamedHorse = GetTargetForm(commandHandle) as Actor
        EndIf
        If !renamedHorse && renameText == ""
            resultText = "You have no horse to rename. Name a horse as the target (its ref_id from STATE), or take one as yours first with claim_horse."
        ElseIf !renamedHorse
            resultText = "There is no animal with the ref_id '" + renameText + "'. Take the ref_id of the horse from STATE."
        ElseIf renamedHorse.IsDead()
            resultText = renamedHorse.GetDisplayName() + " is dead."
        ElseIf !IsHorse(renamedHorse)
            resultText = renamedHorse.GetDisplayName() + " is not a horse."
        ElseIf newHorseName == ""
            resultText = "rename_horse needs the new name in the detail."
        Else
            string oldHorseName = renamedHorse.GetDisplayName()
            ; "true": the name also replaces one a quest of the game gave the horse (a horse bought at a stable)
            If renamedHorse.SetDisplayName(newHorseName, true)
                isOk = true
                RememberHorseName(renamedHorse, newHorseName)
                resultText = oldHorseName + " is called " + renamedHorse.GetDisplayName() + " now."
            Else
                resultText = "The game did not take the new name for " + oldHorseName + "."
            EndIf
        EndIf
    ElseIf actionName == ACTION_PASSIVE
        isOk = true
        resultText = SetPassive(companion, SKSE_HTTP.getString(commandHandle, KEY_COMMAND_DETAIL, ""))
    ElseIf actionName == ACTION_SNEAK
        string sneakDetail = SKSE_HTTP.getString(commandHandle, KEY_COMMAND_DETAIL, "")
        If sneakDetail == SNEAK_ON && (IsRideWanted() || companion.IsOnMount())
            resultText = "You cannot sneak in the saddle. Get off first with dismount."
        Else
            isOk = true
            resultText = SetSneakMode(companion, sneakDetail)
        EndIf
    ElseIf actionName == ACTION_AUTO_HEAL
        isOk = true
        resultText = SetAutoHeal(companion, SKSE_HTTP.getString(commandHandle, KEY_COMMAND_DETAIL, ""), SKSE_HTTP.getInt(commandHandle, KEY_COMMAND_COUNT, 0))
    ElseIf (IsRideWanted() || companion.IsOnMount()) && IsOnFootAction(actionName, commandHandle)
        resultText = "You sit on your horse, and this is something you do on foot. Get off first with dismount."
    ElseIf actionName == ACTION_CLAIM_HORSE
        string horseText = SKSE_HTTP.getString(commandHandle, KEY_COMMAND_TARGET, "")
        Actor wantedHorse = GetTargetForm(commandHandle) as Actor
        resultText = GetHorseProblem(wantedHorse, horseText)
        If resultText == ""
            resultText = GetClaimProblem(companion, wantedHorse)
        EndIf
        If resultText == ""
            isOk = true
            resultText = ClaimHorse(companion, wantedHorse)
        EndIf
    ElseIf actionName == ACTION_RELEASE_HORSE
        ; Without a target it is the horse of the companion
        string releaseText = SKSE_HTTP.getString(commandHandle, KEY_COMMAND_TARGET, "")
        Actor releasedHorse = GetClaimedHorse()
        If releaseText != ""
            releasedHorse = GetTargetForm(commandHandle) as Actor
        EndIf
        If !releasedHorse && releaseText == ""
            resultText = "You have no horse to give back."
        ElseIf !releasedHorse
            resultText = "There is no animal with the ref_id '" + releaseText + "'. Take the ref_id of the horse from STATE."
        ElseIf releasedHorse != GetClaimedHorse() && releasedHorse.GetActorOwner() != companion.GetActorBase()
            resultText = releasedHorse.GetDisplayName() + " is not a horse you took with claim_horse."
        Else
            isOk = true
            resultText = ReleaseHorse(companion, releasedHorse)
        EndIf
    ElseIf actionName == ACTION_MOUNT
        ; With a target the companion takes that horse as its own first
        string mountText = SKSE_HTTP.getString(commandHandle, KEY_COMMAND_TARGET, "")
        If mountText != ""
            Actor namedHorse = GetTargetForm(commandHandle) as Actor
            resultText = GetHorseProblem(namedHorse, mountText)
            If resultText == ""
                resultText = GetClaimProblem(companion, namedHorse)
            EndIf
            If resultText == ""
                ClaimHorse(companion, namedHorse)
            EndIf
        EndIf
        If resultText == ""
            resultText = GetRideProblem(companion)
        EndIf
        If resultText == ""
            isOk = true
            resultText = StartRiding(companion)
        EndIf
    ElseIf actionName == ACTION_DISMOUNT
        If !IsRideWanted() && !companion.IsOnMount()
            resultText = "You are not on a horse."
        Else
            isOk = true
            StopRiding(companion)
            resultText = "You get off your horse. It stays where it is. If you cannot get off, your next STATE tells you so."
        EndIf
    ElseIf actionName == ACTION_CALL_HORSE
        ; Without a target it is the horse of the companion, and if it has none, the horse of the player
        string callText = SKSE_HTTP.getString(commandHandle, KEY_COMMAND_TARGET, "")
        Actor calledHorse = GetOwnHorse()
        If callText != ""
            calledHorse = GetTargetForm(commandHandle) as Actor
        ElseIf !calledHorse
            calledHorse = GetPlayersHorse()
        EndIf
        ; Every horse runs to its owner, unless the detail names the other one
        string callDetail = SKSE_HTTP.getString(commandHandle, KEY_COMMAND_DETAIL, "")
        Actor callDestination = Game.GetPlayer()
        If callDetail == CALL_TO_COMPANION || (callDetail != CALL_TO_PLAYER && calledHorse && calledHorse == GetOwnHorse())
            callDestination = companion
        EndIf
        resultText = GetCallProblem(calledHorse, callText, callDestination)
        If resultText == ""
            isOk = true
            resultText = CallHorse(calledHorse, callDestination)
        EndIf
    ElseIf actionName == ACTION_RIDE_LOCK
        isOk = true
        If SKSE_HTTP.getString(commandHandle, KEY_COMMAND_DETAIL, "") == RIDE_LOCK_OFF
            _isRideLocked = false
            resultText = "From now on you mount when the player mounts, and dismount when the player dismounts."
        Else
            _isRideLocked = true
            resultText = "You keep to yourself now: you stay on your horse, or on foot, whatever the player does, until ride_lock off. mount and dismount still work."
        EndIf
    ElseIf actionName == ACTION_CAST_SPELL
        ; Casting changes nothing about where the companion walks either
        string spellText = SKSE_HTTP.getString(commandHandle, KEY_COMMAND_DETAIL, "")
        Spell wantedSpell = FindKnownSpell(companion, GetFormFromHalves(SKSE_HTTP.getInt(commandHandle, KEY_COMMAND_ITEM_HIGH, 0), SKSE_HTTP.getInt(commandHandle, KEY_COMMAND_ITEM_LOW, 0)), spellText)
        string spellTargetText = SKSE_HTTP.getString(commandHandle, KEY_COMMAND_TARGET, "")
        ObjectReference spellTarget = GetTargetForm(commandHandle) as ObjectReference
        If !wantedSpell
            resultText = "You do not know a spell '" + spellText + "'. STATE with inventory 'own' lists the spells you know. You learn one by reading its spell tome: equip on a tome in your inventory."
        ElseIf spellTargetText != "" && !spellTarget
            resultText = "There is nobody with the ref_id '" + spellTargetText + "' to cast it on. Take the ref_id from STATE, or leave the target out."
        ElseIf spellTarget && !spellTarget.Is3DLoaded()
            resultText = spellTarget.GetDisplayName() + " is too far away to cast a spell on."
        ElseIf _isCasting
            resultText = "You are still casting. Wait until that is over."
        Else
            resultText = StartCasting(companion, wantedSpell, spellTarget, SKSE_HTTP.getInt(commandHandle, KEY_COMMAND_SECONDS, 0))
            isOk = _isCastOk
        EndIf
    ElseIf actionName == ACTION_SHOOT
        ; A single arrow changes nothing about where the companion walks or rides either
        ObjectReference shootTarget = GetTargetForm(commandHandle) as ObjectReference
        resultText = GetTargetProblem(companion, shootTarget, SKSE_HTTP.getString(commandHandle, KEY_COMMAND_TARGET, ""), true)
        If resultText == ""
            resultText = GetShootProblem(companion)
        EndIf
        If resultText == ""
            isOk = true
            resultText = StartShooting(companion, shootTarget as Actor)
        EndIf
    ElseIf handOverValues.Length >= ValuesPerHandOver
        ; give or take with several items in one go
        resultText = DoHandOver(companion, actionName, handOverValues)
        isOk = _isHandOverOk
    ElseIf IsItemAction(actionName)
        ; What the companion does with its things changes nothing about where it walks or whom it fights
        Form item = GetTargetForm(commandHandle)
        resultText = GetItemProblem(companion, item, SKSE_HTTP.getString(commandHandle, KEY_COMMAND_TARGET, ""), actionName)
        If resultText == ""
            isOk = true
            resultText = DoItemCommand(companion, actionName, item, SKSE_HTTP.getInt(commandHandle, KEY_COMMAND_COUNT, 1))
        EndIf
    ElseIf actionName == ACTION_LOOK_AT
        ; Where the companion looks changes nothing about where it walks or whom it fights either.
        ; No target means: look around freely again
        string lookText = SKSE_HTTP.getString(commandHandle, KEY_COMMAND_TARGET, "")
        ObjectReference lookTarget = GetTargetForm(commandHandle) as ObjectReference
        If lookText != ""
            resultText = GetTargetProblem(companion, lookTarget, lookText, false)
        EndIf
        If resultText == ""
            isOk = true
            resultText = DoLookAt(companion, lookTarget)
        EndIf
    ElseIf actionName == ACTION_SAY
        ; The server has made the sound of what is to be said and has put it where the game looks for the sound
        ; of one of the two lines of this mod. Which one of the two is in the count of the command
        Topic sayTopic = GetSayTopic(SKSE_HTTP.getInt(commandHandle, KEY_COMMAND_COUNT, 1))
        If !sayTopic
            resultText = "The game mod is missing its lines for speaking. The mod has to be built and installed again."
        Else
            isOk = true
            ; The line of this mod carries "..." as its text. The plugin shows what is really said as its subtitle.
            ; If it cannot (an older DLL, or it does not listen to the subtitles), the text comes as a message instead
            string sayWords = SKSE_HTTP.getString(commandHandle, KEY_COMMAND_DETAIL, "")
            bool isSubtitleSet = false
            If _nativeVersion >= NativeVersionWithRays
                isSubtitleSet = KI_MCP_Gefaehrte_Native.SetSayText(companion, sayWords)
            EndIf
            If !isSubtitleSet && sayWords != ""
                Debug.Notification(companion.GetDisplayName() + ": " + sayWords)
            EndIf
            ; To another character the companion first stops, walks over if needed and turns, then it speaks.
            ; That runs beside the loop (see OnSayApproachRequested)
            string approachText = StartSayApproach(companion, commandHandle, sayTopic)
            If approachText != ""
                resultText = approachText
                Return MakeResult(commandHandle, isOk, resultText)
            EndIf
            ; First the eyes, then the words and the face. Turning the body and moving the hands only come
            ; if the companion really stands around: finding that out takes a moment (see IsStandingAround)
            string lookNote = StartSayLook(companion, commandHandle)
            companion.Say(sayTopic)
            ; To someone other than the player: the eyes are kept there for the whole sentence (see OnSayLookRequested)
            If _sayLookTarget && _sayLookTarget != Game.GetPlayer()
                _sayLookMs = SKSE_HTTP.getInt(commandHandle, KEY_COMMAND_SAY_MS, 0)
                SendModEvent(EVENT_SAY_LOOK, "", _sayNumber as float)
            EndIf
            bool isQuiet = SKSE_HTTP.getInt(commandHandle, KEY_COMMAND_QUIET, 0) != 0
            MakeSayNoise(companion, GetSayNoise(commandHandle))
            StartSayFace(companion, SKSE_HTTP.getInt(commandHandle, KEY_COMMAND_FACE, -1), isQuiet)
            StartListening(companion, _sayLookTarget as Actor, SKSE_HTTP.getInt(commandHandle, KEY_COMMAND_LISTENER_FACE, -1))
            If IsStandingAround(companion)
                TurnToSayTarget(companion)
                PlaySayAnimation(companion, commandHandle)
            EndIf
            If isQuiet
                resultText = "You say it quietly." + lookNote
            Else
                resultText = "You say it aloud." + lookNote
            EndIf
        EndIf
    ElseIf actionName == ACTION_SAY_TALK
        ; A long sentence: the server sends the next animation for the hands while the companion still speaks
        isOk = true
        If SKSE_HTTP.getInt(commandHandle, KEY_COMMAND_SAY_NUMBER, 0) == _sayNumber && IsStandingAround(companion)
            PlaySayAnimation(companion, commandHandle)
        EndIf
        resultText = "ok"
    ElseIf actionName == ACTION_SAY_END
        ; The sentence is over, the server knows how long its sound is
        isOk = true
        ; A sentence that waits for the companion to turn or walk over ends on its own (see OnSayApproachRequested)
        If SKSE_HTTP.getInt(commandHandle, KEY_COMMAND_SAY_NUMBER, 0) == _sayNumber && !_isSayDelayed
            ReleaseSay(companion)
        EndIf
        resultText = "ok"
    ElseIf actionName == ACTION_SHEATHE
        ; A follower draws its weapon whenever the player draws one. sheathe switches that off and puts the weapon away
        If companion.IsInCombat()
            resultText = "You are fighting, so your weapon stays in your hand. 'stand_down' ends the fight first."
        Else
            isOk = true
            SetDrawingWithPlayer(false)
            If companion.IsWeaponDrawn()
                companion.SheatheWeapon()
                resultText = "You put your weapon away. It stays away even when the player draws a weapon, until 'draw'. In a fight you draw it all the same."
            Else
                resultText = "Your weapon is put away already. It now stays away even when the player draws a weapon, until 'draw'. In a fight you draw it all the same."
            EndIf
        EndIf
    ElseIf actionName == ACTION_DRAW
        isOk = true
        SetDrawingWithPlayer(true)
        companion.DrawWeapon()
        resultText = "You draw your weapon. From now on you draw it and put it away together with the player again."
    ElseIf actionName == ACTION_OPEN || actionName == ACTION_CLOSE
        ; A door that only opens and closes (the door of a room, a gate). Without a target it is the door nearest to the companion
        string doorText = SKSE_HTTP.getString(commandHandle, KEY_COMMAND_TARGET, "")
        ObjectReference doorTarget = GetTargetForm(commandHandle) as ObjectReference
        If doorText == ""
            doorTarget = FindNearestDoor(companion)
        EndIf
        resultText = GetDoorProblem(companion, doorTarget, doorText, actionName == ACTION_OPEN)
        If resultText == ""
            isOk = true
            doorTarget.SetOpen(actionName == ACTION_OPEN)
            If actionName == ACTION_OPEN
                resultText = "You open the door."
            Else
                resultText = "You close the door."
            EndIf
        EndIf
    ElseIf actionName == ACTION_EXPRESSION
        ; The server knows the looks by name and sends the number of the game in the count (below 0 = the own face again)
        ; and how strong in percent where loot has the lower half of an item ID
        int mood = SKSE_HTTP.getInt(commandHandle, KEY_COMMAND_COUNT, -1)
        string moodName = SKSE_HTTP.getString(commandHandle, KEY_COMMAND_DETAIL, "")
        If mood < 0
            isOk = true
            companion.ClearExpressionOverride()
            _expressionName = ""
            _isSayFaceSet = false
            resultText = "Your face is your own again."
        ElseIf mood > HighestMood
            resultText = "The game has no look with the number " + mood + "."
        Else
            isOk = true
            int moodStrength = SKSE_HTTP.getInt(commandHandle, KEY_COMMAND_ITEM_LOW, 100)
            If moodStrength < 1 || moodStrength > 100
                moodStrength = 100
            EndIf
            companion.SetExpressionOverride(mood, moodStrength)
            _expressionName = moodName
            _isSayFaceSet = false
            resultText = "You look " + moodName + " now. Your face stays like this until 'expression' with 'none'."
        EndIf
    ElseIf actionName == ACTION_MOOD
        ; The server knows the moods by name and sends the rank in the faction of moods in the count (0 = no mood), the
        ; number of the look that goes with it in companion_face (below 0 = none), its name in companion_look and how
        ; strong it is in percent where loot has the lower half of an item ID
        isOk = GetMoodFaction() != None
        resultText = SetMood(companion, SKSE_HTTP.getInt(commandHandle, KEY_COMMAND_COUNT, 0), SKSE_HTTP.getString(commandHandle, KEY_COMMAND_DETAIL, ""), SKSE_HTTP.getInt(commandHandle, KEY_COMMAND_FACE, -1), SKSE_HTTP.getString(commandHandle, KEY_COMMAND_LOOK, ""), SKSE_HTTP.getInt(commandHandle, KEY_COMMAND_ITEM_LOW, 100))
    ElseIf actionName == ACTION_GESTURE
        ; The server knows the gestures by name and sends the ID of the animation, and for a gesture with a short name
        ; also the animation for sitting and the events. No ID at all means: end the gesture
        int gestureHigh = SKSE_HTTP.getInt(commandHandle, KEY_COMMAND_ITEM_HIGH, 0)
        int gestureLow = SKSE_HTTP.getInt(commandHandle, KEY_COMMAND_ITEM_LOW, 0)
        int sitGestureHigh = SKSE_HTTP.getInt(commandHandle, KEY_COMMAND_SIT_ITEM_HIGH, 0)
        int sitGestureLow = SKSE_HTTP.getInt(commandHandle, KEY_COMMAND_SIT_ITEM_LOW, 0)
        string gestureName = SKSE_HTTP.getString(commandHandle, KEY_COMMAND_DETAIL, "")
        bool hasStandGesture = gestureHigh != 0 || gestureLow != 0
        bool hasSitGesture = sitGestureHigh != 0 || sitGestureLow != 0
        bool isGestureSeated = companion.GetSitState() == SitStateSeated && !companion.IsOnMount()
        If !hasStandGesture && !hasSitGesture
            isOk = true
            resultText = EndGesture(companion)
        ElseIf !hasStandGesture && !isGestureSeated
            resultText = "You only do the gesture '" + gestureName + "' while you sit. Sit down first (sit)."
        Else
            Idle gestureIdle = GetFormFromHalves(gestureHigh, gestureLow) as Idle
            string gestureEvent = SKSE_HTTP.getString(commandHandle, KEY_COMMAND_TALK, "")
            string gestureStopEvent = SKSE_HTTP.getString(commandHandle, KEY_COMMAND_STOP_EVENT, "")
            bool isSitGesture = false
            If isGestureSeated && hasSitGesture
                gestureIdle = GetFormFromHalves(sitGestureHigh, sitGestureLow) as Idle
                gestureEvent = SKSE_HTTP.getString(commandHandle, KEY_COMMAND_SIT_EVENT, "")
                gestureStopEvent = SKSE_HTTP.getString(commandHandle, KEY_COMMAND_SIT_STOP_EVENT, "")
                isSitGesture = true
            ElseIf isGestureSeated
                ; An animation for standing, sent as an event to someone who sits, could tear it out of the seat
                gestureEvent = ""
            EndIf
            string gestureWay = PlayGesture(companion, gestureIdle, gestureEvent)
            If gestureWay == ""
                resultText = "The game did not play the gesture '" + gestureName + "'. Gestures work best while you stand around: not fighting, not walking."
            Else
                isOk = true
                resultText = "You do the gesture '" + gestureName + "'."
                If gestureWay == GestureWayEvent
                    resultText = resultText + " The game refused to play it the usual way, so its animation event was sent instead."
                EndIf
                If !isSitGesture && SKSE_HTTP.getInt(commandHandle, KEY_COMMAND_GESTURE_STATE, 0) != 0
                    ; A state like being drunk: it is no gesture that ends when the companion moves on
                    _stateStopEvent = gestureStopEvent
                    resultText = resultText + " It stays on, also while you walk, until 'gesture' with 'stop'."
                Else
                    _isGesturing = true
                    _isSitGesture = isSitGesture
                    _gestureStopEvent = gestureStopEvent
                    resultText = resultText + " If it goes on and on, 'gesture' with 'stop' ends it."
                EndIf
            EndIf
        EndIf
    ElseIf actionName == ACTION_FACE
        ; The companion turns to a target (also one far away, as long as it is in the same area) or to a point of the
        ; compass, which the server sends in degrees in the count (below 0 = it named none)
        string faceText = SKSE_HTTP.getString(commandHandle, KEY_COMMAND_TARGET, "")
        ObjectReference faceTarget = GetTargetForm(commandHandle) as ObjectReference
        int faceDegrees = SKSE_HTTP.getInt(commandHandle, KEY_COMMAND_COUNT, -1)
        If faceText != ""
            If !faceTarget
                resultText = "There is nothing with the ref_id '" + faceText + "'. Take the ref_id from STATE."
            ElseIf faceTarget == companion
                resultText = "That is you yourself."
            ElseIf !IsInSameArea(companion, faceTarget)
                resultText = faceTarget.GetDisplayName() + " is not in the area you are in, so there is no direction to it."
            EndIf
        ElseIf faceDegrees < 0
            resultText = "face needs a target or a direction."
        EndIf
        If resultText == "" && (IsWalking(companion) || companion.IsInCombat() || companion.GetSitState() != 0)
            resultText = "You cannot turn on the spot while you walk, fight or sit."
        EndIf
        If resultText == ""
            isOk = true
            resultText = DoFace(companion, faceTarget, faceDegrees, SKSE_HTTP.getString(commandHandle, KEY_COMMAND_DETAIL, ""))
        EndIf
    ElseIf actionName == ACTION_MOVE
        ; The server sends the direction in degrees in the count, 1 in the upper half of the item ID if it counts from
        ; where the companion faces (0 = from north), how far in meters in the lower half, and the words of the AI for the answer
        ObjectReference moveMarker = GetRoomMarker(companion)
        If !companion.Is3DLoaded()
            resultText = "You are not where the player is. 'follow' brings you back first."
        ElseIf !moveMarker
            resultText = "The game mod could not mark the spot to walk to."
        Else
            isOk = true
            resultText = StartMoving(companion, moveMarker, SKSE_HTTP.getInt(commandHandle, KEY_COMMAND_COUNT, 0), SKSE_HTTP.getInt(commandHandle, KEY_COMMAND_ITEM_HIGH, 0) != 0, SKSE_HTTP.getInt(commandHandle, KEY_COMMAND_ITEM_LOW, 0), SKSE_HTTP.getString(commandHandle, KEY_COMMAND_DETAIL, ""))
        EndIf
    ElseIf actionName == ACTION_PICK_UP
        ; A thing that lies around, or an arrow that was shot. Such an arrow is no item for the game, so the plugin
        ; tells whether the target is one, by its ID
        int pickHigh = SKSE_HTTP.getInt(commandHandle, KEY_COMMAND_TARGET_HIGH, 0)
        int pickLow = SKSE_HTTP.getInt(commandHandle, KEY_COMMAND_TARGET_LOW, 0)
        ObjectReference pickTarget = GetTargetForm(commandHandle) as ObjectReference
        string arrowName = ""
        If _nativeVersion >= NativeVersionWithRays
            arrowName = KI_MCP_Gefaehrte_Native.GetRestingArrowName(pickHigh, pickLow)
        EndIf
        int pickAllMeters = SKSE_HTTP.getInt(commandHandle, KEY_COMMAND_PICK_ALL, 0)
        int[] pickListValues = SKSE_HTTP.getIntArray(commandHandle, KEY_COMMAND_ITEMS)
        If pickAllMeters > 0
            ; Everything loose around the target, or around the companion
            resultText = StartCollecting(companion, pickTarget, SKSE_HTTP.getString(commandHandle, KEY_COMMAND_TARGET, ""), pickAllMeters, SKSE_HTTP.getString(commandHandle, KEY_COMMAND_PICK_FILTER, ""))
            isOk = _isPickListOk
        ElseIf pickListValues.Length >= ValuesPerPickUp
            ; Several things the AI named
            resultText = StartPickUpNamed(companion, pickListValues)
            isOk = _isPickListOk
        Else
            If arrowName == ""
                resultText = GetPickUpProblem(companion, pickTarget, SKSE_HTTP.getString(commandHandle, KEY_COMMAND_TARGET, ""))
            EndIf
            If resultText == ""
                isOk = true
                resultText = StartPickUp(companion, pickTarget, arrowName, pickHigh, pickLow)
            EndIf
        EndIf
    ElseIf actionName == ACTION_MAKE_ROOM
        ; The server sends the direction as a number in the count (see RoomDirection...), how far in meters where loot
        ; has the lower half of an item ID, and the name of the direction for the answer
        ObjectReference roomMarker = GetRoomMarker(companion)
        If !companion.Is3DLoaded()
            resultText = "You are not where the player is, so you are in nobody's way."
        ElseIf !roomMarker
            resultText = "The game mod could not mark the spot to walk to."
        Else
            isOk = true
            resultText = StartMakingRoom(companion, roomMarker, SKSE_HTTP.getInt(commandHandle, KEY_COMMAND_COUNT, 0), SKSE_HTTP.getInt(commandHandle, KEY_COMMAND_ITEM_LOW, 0), SKSE_HTTP.getString(commandHandle, KEY_COMMAND_DETAIL, ""))
        EndIf
    ElseIf actionName == ACTION_COVER
        resultText = GetHoldProblem(companion)
        If resultText == "" && _nativeVersion < NativeVersionWithCover
            resultText = "Looking for cover needs a newer plugin of the game mod (KI_MCP_Gefaehrte.dll, interface version " + NativeVersionWithCover + ") than the one that is installed."
        EndIf
        If resultText == ""
            resultText = StartCover(companion)
            isOk = _isCoverOk
        EndIf
    Else
        ; A character, or for move_to, enter, loot and sit also a thing in the world
        ObjectReference target = None
        Form lootItem = None
        string targetText = SKSE_HTTP.getString(commandHandle, KEY_COMMAND_TARGET, "")
        ; follow with a target means: follow that character instead of the player
        bool isLeaderNamed = actionName == ACTION_FOLLOW && targetText != ""
        bool isTrade = actionName == ACTION_BUY || actionName == ACTION_SELL
        Form tradeItem = None
        If isLeaderNamed || isTrade || actionName == ACTION_ATTACK || actionName == ACTION_MOVE_TO || actionName == ACTION_LEAD || actionName == ACTION_LOOT || actionName == ACTION_SIT || actionName == ACTION_SLEEP || actionName == ACTION_ENTER || actionName == ACTION_STORE
            target = GetTargetForm(commandHandle) as ObjectReference
            resultText = GetTargetProblem(companion, target, targetText, actionName == ACTION_ATTACK)
        EndIf
        If resultText == "" && isLeaderNamed
            If target == Game.GetPlayer()
                ; Following the player is what follow without a target does
                target = None
            Else
                resultText = GetLeaderProblem(target)
            EndIf
        EndIf
        If resultText == "" && actionName == ACTION_ENTER
            resultText = GetEnterProblem(target)
        EndIf
        If resultText == "" && actionName == ACTION_SIT
            resultText = GetSitProblem(target)
        EndIf
        If resultText == "" && actionName == ACTION_SLEEP
            resultText = GetSleepProblem(target)
        EndIf
        If resultText == "" && actionName == ACTION_LOOT
            int itemHigh = SKSE_HTTP.getInt(commandHandle, KEY_COMMAND_ITEM_HIGH, 0)
            int itemLow = SKSE_HTTP.getInt(commandHandle, KEY_COMMAND_ITEM_LOW, 0)
            lootItem = GetFormFromHalves(itemHigh, itemLow)
            resultText = GetLootProblem(target, lootItem, itemHigh != 0 || itemLow != 0)
        EndIf
        int[] storeValues
        If resultText == "" && actionName == ACTION_STORE
            ; The items come as a list of numbers, like those of give with several items
            storeValues = SKSE_HTTP.getIntArray(commandHandle, KEY_COMMAND_ITEMS)
            resultText = GetStoreProblem(companion, target, storeValues)
        EndIf
        int[] tradeValues
        If resultText == "" && isTrade
            ; Several items come as a list of numbers, like those of give and take
            tradeValues = SKSE_HTTP.getIntArray(commandHandle, KEY_COMMAND_ITEMS)
            If tradeValues.Length >= ValuesPerHandOver
                resultText = GetMerchantProblem(companion, target)
            Else
                tradeItem = GetFormFromHalves(SKSE_HTTP.getInt(commandHandle, KEY_COMMAND_ITEM_HIGH, 0), SKSE_HTTP.getInt(commandHandle, KEY_COMMAND_ITEM_LOW, 0))
                resultText = GetTradeProblem(companion, target, tradeItem, SKSE_HTTP.getInt(commandHandle, KEY_COMMAND_COUNT, 1), actionName == ACTION_BUY)
            EndIf
        EndIf
        ; attack with "hold": the companion stays where it stands and fights from there
        bool isHoldAttack = actionName == ACTION_ATTACK && SKSE_HTTP.getString(commandHandle, KEY_COMMAND_DETAIL, "") == ATTACK_HOLD
        If resultText == "" && isHoldAttack
            resultText = GetHoldProblem(companion)
        EndIf
        If resultText == ""
            isOk = true
            ; A loot that gets cut short had made the companion wait, although it was following the player
            bool followAgain = TakeFollowAgain()
            ; A new command ends what the one before started: the walk of move_to, loot and sit, and the retreat of flee
            EndWalk()
            If actionName != ACTION_FLEE
                StopFleeing()
            EndIf
            ; A fight does not end following someone: afterwards the companion goes on following that character
            If actionName != ACTION_ATTACK && actionName != ACTION_STAND_DOWN
                StopFollowingLeader()
            EndIf
            ; Staying where it is and ending a fight are no reasons to get up from a seat or to end a gesture
            If actionName != ACTION_WAIT && actionName != ACTION_STAND_DOWN
                StandUp()
                StopGesture(companion)
            EndIf
            If actionName == ACTION_LOOT
                resultText = StartLoot(companion, target, lootItem, followAgain)
            ElseIf actionName == ACTION_STORE
                resultText = StartStore(companion, target, storeValues, followAgain)
            ElseIf actionName == ACTION_SIT
                ; A loot that gets cut short had made the companion wait. Once it gets up again it should follow as before
                If followAgain
                    SetWaiting(companion, false)
                EndIf
                resultText = StartSitting(companion, target)
            ElseIf actionName == ACTION_SLEEP
                If followAgain
                    SetWaiting(companion, false)
                EndIf
                resultText = StartSleeping(companion, target)
            ElseIf actionName == ACTION_ENTER
                resultText = StartEntering(companion, target)
            ElseIf actionName == ACTION_MOVE_TO
                ; The count says how many meters in front of the target the companion stops (below 0 = the server named none)
                resultText = StartMoveTo(companion, target, SKSE_HTTP.getInt(commandHandle, KEY_COMMAND_COUNT, -1))
            ElseIf actionName == ACTION_LEAD
                resultText = StartLeading(companion, target, SKSE_HTTP.getInt(commandHandle, KEY_COMMAND_COUNT, -1))
            ElseIf isHoldAttack
                resultText = StartHoldAttack(companion, target as Actor)
            ElseIf isTrade
                _tradeValues = tradeValues
                resultText = StartTrade(companion, target as Actor, tradeItem, SKSE_HTTP.getInt(commandHandle, KEY_COMMAND_COUNT, 1), actionName == ACTION_BUY, followAgain)
                isOk = _isTradeOk
            Else
                If followAgain && actionName != ACTION_FOLLOW && actionName != ACTION_WAIT && actionName != ACTION_MOVE_TO
                    SetWaiting(companion, false)
                EndIf
                resultText = DoCommand(companion, actionName, target)
            EndIf
        EndIf
    EndIf

    ; A command that sends the companion somewhere ends holding a spot, unless it is the one that makes it hold one
    If isOk && _isHolding && IsHoldEndingAction(actionName)
        If actionName != ACTION_ATTACK || SKSE_HTTP.getString(commandHandle, KEY_COMMAND_DETAIL, "") != ATTACK_HOLD
            EndHold()
        EndIf
    EndIf

    ; An attack the AI asked for ends not fighting at all (passive with "full"): the switch is off again
    If isOk && actionName == ACTION_ATTACK && _isCalm
        ReleasePassive()
        resultText = resultText + " That ends 'passive full': you fight as always again."
    EndIf

    ; follow while the player rides: the companion rides along, unless it keeps to itself
    If isOk && actionName == ACTION_FOLLOW && !_hasLeader && !_isRideLocked && !IsRideWanted() && Game.GetPlayer().IsOnMount() && GetRideProblem(companion) == ""
        StartRiding(companion)
        resultText = resultText + " The player rides, so you mount your horse."
    EndIf

    ; run: the walk that was just started is run, and follow makes the companion run after the player
    If isOk && SKSE_HTTP.getInt(commandHandle, KEY_COMMAND_RUN, 0) != 0
        resultText = resultText + StartRunning(companion, actionName)
    EndIf

    Return MakeResult(commandHandle, isOk, resultText)
EndFunction

; The result of a command for the server
int Function MakeResult(int commandHandle, bool isOk, string resultText)
    int resultHandle = SKSE_HTTP.createDictionary()
    SKSE_HTTP.setString(resultHandle, KEY_COMMAND_ID, SKSE_HTTP.getString(commandHandle, KEY_COMMAND_ID, ""))
    SKSE_HTTP.setBool(resultHandle, KEY_RESULT_OK, isOk)
    If !SKSE_HTTP.setString(resultHandle, KEY_RESULT_MESSAGE, resultText)
        ; A name in the text was not valid UTF-8, so SKSE_HTTP stored nothing
        SKSE_HTTP.setString(resultHandle, KEY_RESULT_MESSAGE, "The game could not send the text of this result.")
    EndIf
    Return resultHandle
EndFunction

bool Function IsKnownAction(string actionName)
    If actionName == ACTION_LOOK_AT || actionName == ACTION_GESTURE || actionName == ACTION_SAY || actionName == ACTION_ENTER || actionName == ACTION_EXPRESSION || actionName == ACTION_MAKE_ROOM || actionName == ACTION_MOOD
        Return true
    EndIf
    If actionName == ACTION_FACE || actionName == ACTION_MOVE || actionName == ACTION_PICK_UP || actionName == ACTION_SAY_TALK || actionName == ACTION_SAY_END
        Return true
    EndIf
    If actionName == ACTION_SHEATHE || actionName == ACTION_DRAW || actionName == ACTION_OPEN || actionName == ACTION_CLOSE
        Return true
    EndIf
    If actionName == ACTION_SHOOT
        Return true
    EndIf
    If actionName == ACTION_CAST_SPELL || actionName == ACTION_CLAIM_HORSE || actionName == ACTION_MOUNT || actionName == ACTION_DISMOUNT || actionName == ACTION_RIDE_LOCK || actionName == ACTION_CALL_HORSE || actionName == ACTION_RENAME_HORSE
        Return true
    EndIf
    If actionName == ACTION_RELEASE_HORSE || actionName == ACTION_SNEAK || actionName == ACTION_PASSIVE || actionName == ACTION_COVER
        Return true
    EndIf
    If actionName == ACTION_LEAD || actionName == ACTION_AUTO_HEAL || actionName == ACTION_BUY || actionName == ACTION_SELL || actionName == ACTION_STORE
        Return true
    EndIf
    Return IsItemAction(actionName) || actionName == ACTION_FOLLOW || actionName == ACTION_WAIT || actionName == ACTION_ATTACK || actionName == ACTION_STAND_DOWN || actionName == ACTION_FLEE || actionName == ACTION_MOVE_TO || actionName == ACTION_LOOT || actionName == ACTION_SIT || actionName == ACTION_SLEEP
EndFunction

bool Function IsItemAction(string actionName)
    Return actionName == ACTION_EQUIP || actionName == ACTION_UNEQUIP || actionName == ACTION_GIVE || actionName == ACTION_TAKE || actionName == ACTION_FAVORITE || actionName == ACTION_DROP
EndFunction

; Does what the command says and returns the text for the AI. Only call this after the command was checked
string Function DoCommand(Actor companion, string actionName, ObjectReference target)
    If actionName == ACTION_FOLLOW
        If target
            ; GetLeaderProblem made sure that the target is a character
            Return StartFollowingLeader(companion, target as Actor)
        EndIf
        ReturnThroughDoor(companion)
        SetWaiting(companion, false)
        Return "You follow the player now."
    EndIf
    If actionName == ACTION_WAIT
        SetWaiting(companion, true)
        Return "You wait here now."
    EndIf
    If actionName == ACTION_ATTACK
        ; GetTargetProblem made sure that the target of an attack is a character
        companion.StartCombat(target as Actor)
        Return "You attack " + target.GetDisplayName() + " now."
    EndIf
    If actionName == ACTION_FLEE
        StartFleeing(companion)
        ; The game decides between fighting and running when a fight starts, so the running fight is ended
        If companion.IsInCombat()
            companion.StopCombat()
        EndIf
        Return "You retreat: you do not fight and you run from enemies. This holds until your next command."
    EndIf
    ; stand_down
    If companion.IsInCombat()
        companion.StopCombat()
        Return "You stop fighting. Whoever keeps attacking you or the player will pull you back into the fight."
    EndIf
    Return "You were not fighting."
EndFunction

; Whether the companion only waits because a command made it wait for a while, although it was following the player:
; a loot or pick_up that is still running (also while it kneels and takes the things), or a make_room. The command that asks takes over from there:
; it has to make the companion follow again, or leave it waiting on purpose
bool Function TakeFollowAgain()
    bool followAgain = ((_isLootWalk || _isLooting) && _followAfterLoot) || _isRoomHold
    _isRoomHold = false
    Return followAgain
EndFunction

; move_to: the companion walks to a character or a thing and waits there. Only call this after the command was checked.
; keepMeters: how far in front of the target it stops. Below 0 = as usual: a little away from a character
; (in a test it walked right into the Jarl), right up to a thing
string Function StartMoveTo(Actor companion, ObjectReference target, int keepMeters)
    ; Waiting comes first. A companion that follows would turn around to the player as soon as it has arrived
    SetWaiting(companion, true)
    If keepMeters < 0
        keepMeters = 0
        If target as Actor
            keepMeters = MoveToPersonMeters
        EndIf
    ElseIf keepMeters > MoveToHighestKeepMeters
        keepMeters = MoveToHighestKeepMeters
    EndIf
    ObjectReference stopMarker = None
    If keepMeters > 0
        stopMarker = GetRoomMarker(companion)
    EndIf
    If !stopMarker
        _walkTarget = target
        StartWalk()
        Return "You walk to " + target.GetDisplayName() + " and wait there. 'follow' brings you back to the player."
    EndIf
    ; The spot to stop at lies on the line from the target to the companion
    float keepUnits = keepMeters * GameUnitsPerMeter
    float awayX = companion.GetPositionX() - target.GetPositionX()
    float awayY = companion.GetPositionY() - target.GetPositionY()
    float apart = Math.sqrt(awayX * awayX + awayY * awayY)
    If apart <= keepUnits + MoveToNearEnoughUnits
        Return "You are within about " + keepMeters + " meters of " + target.GetDisplayName() + " already. You wait here. 'follow' brings you back to the player."
    EndIf
    stopMarker.MoveTo(target, awayX / apart * keepUnits, awayY / apart * keepUnits, 0.0, false)
    _walkShownTarget = target
    _walkKeepUnits = keepUnits
    _walkTarget = stopMarker
    StartWalk()
    Return "You walk to " + target.GetDisplayName() + ", stop about " + keepMeters + " meters in front, and wait there. 'follow' brings you back to the player."
EndFunction

; The server sends the ref_id of the target as a number as well, because Papyrus cannot read hex text.
; It comes in two halves of 16 bits, so that both are small positive numbers
Actor Function GetTargetActor(int commandHandle)
    Return GetTargetForm(commandHandle) as Actor
EndFunction

; The same for any target: a character (ref_id) or an item (its ID from the inventory)
Form Function GetTargetForm(int commandHandle)
    int highHalf = SKSE_HTTP.getInt(commandHandle, KEY_COMMAND_TARGET_HIGH, 0)
    int lowHalf = SKSE_HTTP.getInt(commandHandle, KEY_COMMAND_TARGET_LOW, 0)
    Return GetFormFromHalves(highHalf, lowHalf)
EndFunction

; Puts the two halves of an ID together again and looks up what has that ID (None = nothing, or both halves 0)
Form Function GetFormFromHalves(int highHalf, int lowHalf)
    int formId = Math.LogicalOr(Math.LeftShift(highHalf, 16), lowHalf)
    If formId == 0
        Return None
    EndIf
    ; GetFormEx also finds what the game created while running (those IDs start with FF)
    Return Game.GetFormEx(formId)
EndFunction

; ----------------------------------------------------------------- cast_spell
; A spell cast by a script (Spell.Cast) works at once: no movement, it comes out of the head of the character, and a
; spell that is held (flames) ran on for about seven seconds. So the companion casts like the game makes characters
; cast: it takes the spell into its right hand, raises its hands, and the SKSE plugin makes it do with that hand what
; the attack button does for the player. That costs magicka as it does for the player. Afterwards it holds again what
; it held before. All of that takes seconds, so the command only starts it (OnCastRequested).
; With an older plugin, in the saddle and on a seat the spell is cast the plain way, but a held one only as long as asked

; Whether the spell is one that is held as long as the hand stays up
bool Function IsHeldSpell(Spell candidate)
    MagicEffect mainEffect = candidate.GetNthEffectMagicEffect(candidate.GetCostliestEffectIndex())
    Return mainEffect && mainEffect.GetCastingType() == CastingTypeConcentration
EndFunction

; Starts the cast and returns the text for the AI. _isCastOk tells whether it was started.
; wantedSeconds: how long to hold a spell that is held (0 = CastHoldSeconds)
string Function StartCasting(Actor companion, Spell wantedSpell, ObjectReference spellTarget, int wantedSeconds)
    _isCastOk = false
    string spellName = wantedSpell.GetName()
    float holdSeconds = 0.0
    If IsHeldSpell(wantedSpell)
        holdSeconds = CastHoldSeconds
        If wantedSeconds > 0
            holdSeconds = wantedSeconds as float
        EndIf
        If holdSeconds > CastHoldLongestSeconds
            holdSeconds = CastHoldLongestSeconds
        EndIf
    EndIf
    bool isByHand = _nativeVersion >= NativeVersionWithActions && companion.Is3DLoaded() && !companion.IsOnMount() && companion.GetSitState() == 0 && !companion.IsSwimming()
    ; The spell costs the companion what it costs the player. For a spell that is held that is the cost per second.
    ; Cast by hand the game takes the magicka, otherwise the script does (see OnCastRequested)
    int cost = wantedSpell.GetEffectiveMagickaCost(companion)
    int magicka = companion.GetActorValue("Magicka") as int
    If magicka < cost
        Return "You do not have the magicka for " + spellName + ": it costs " + cost + ", you have " + magicka + ". It comes back by itself in a while."
    EndIf
    _isCastOk = true
    _castNumber += 1
    _isCasting = true
    _castSpell = wantedSpell
    _castTarget = spellTarget
    _castHoldSeconds = holdSeconds
    _isCastByHand = isByHand
    SendModEvent(EVENT_CAST, "", _castNumber as float)
    string castText = "You cast " + spellName
    If spellTarget
        castText = castText + " on " + spellTarget.GetDisplayName()
    EndIf
    castText = castText + "."
    If holdSeconds > 0.0
        castText = castText + " You hold it for about " + (holdSeconds as int) + " seconds."
    EndIf
    If isByHand
        Return castText + " You take it into your right hand for that and hold again what you held before afterwards. It costs you magicka."
    EndIf
    Return castText + " Without the movement of the hand: that needs you on your feet and the newest plugin of the game mod. It costs you magicka all the same."
EndFunction

; Raised by StartCasting. numArg is the number of the cast
Event OnCastRequested(string eventName, string strArg, float numArg, Form sender)
    int ownCastNumber = numArg as int
    If ownCastNumber != _castNumber
        Return
    EndIf
    Actor companion = GetCompanion()
    Spell castSpell = _castSpell
    ObjectReference castTarget = _castTarget
    float holdSeconds = _castHoldSeconds
    If companion && castSpell
        bool isDone = false
        If _isCastByHand
            isDone = CastByHand(companion, castSpell, castTarget, holdSeconds)
            If !isDone
                AddReport("The game did not let you cast " + castSpell.GetName() + " with your hand, so you cast it the plain way, without the movement.")
            EndIf
        EndIf
        If !isDone
            ; Cast this way the game takes no magicka, so the script does
            float plainCost = castSpell.GetEffectiveMagickaCost(companion) as float
            If holdSeconds > 0.0
                plainCost = plainCost * holdSeconds
            EndIf
            companion.DamageActorValue("Magicka", plainCost)
            castSpell.Cast(companion, castTarget)
            If holdSeconds > 0.0
                Utility.Wait(holdSeconds)
                companion.InterruptCast()
            EndIf
        EndIf
    EndIf
    If ownCastNumber == _castNumber
        _castSpell = None
        _castTarget = None
        _isCasting = false
    EndIf
EndEvent

; The companion takes the spell into its right hand, raises its hands, casts and puts back what it held.
; Returns false if the hand did not begin to cast: then nothing was cast
bool Function CastByHand(Actor companion, Spell castSpell, ObjectReference castTarget, float holdSeconds)
    bool wasDrawn = companion.IsWeaponDrawn()
    Form rightBefore = companion.GetEquippedObject(HandRight)
    Form leftBefore = companion.GetEquippedObject(HandLeft)
    ; The spell flies where the companion faces
    If castTarget && castTarget != companion && castTarget.Is3DLoaded() && IsHoldingStill(companion)
        TurnTo(companion, companion.GetAngleZ() + companion.GetHeadingAngle(castTarget))
    EndIf
    companion.EquipSpell(castSpell, HandRight)
    If !wasDrawn
        companion.DrawWeapon()
    EndIf
    float waited = 0.0
    While !companion.IsWeaponDrawn() && waited < CastDrawSeconds
        Utility.Wait(CastCheckSeconds)
        waited += CastCheckSeconds
    EndWhile
    Utility.Wait(CastReadySeconds)
    bool isStarted = false
    int stateBefore = KI_MCP_Gefaehrte_Native.GetHandCastState(companion)
    If companion.GetEquippedSpell(HandRight) == castSpell && KI_MCP_Gefaehrte_Native.StartHandCast(companion, castTarget)
        ; The plugin hands the cast to the game, which begins it a moment later. Whether it did shows at the hand
        waited = 0.0
        While !isStarted && waited < CastStartSeconds
            Utility.Wait(CastCheckSeconds)
            waited += CastCheckSeconds
            isStarted = KI_MCP_Gefaehrte_Native.GetHandCastState(companion) != stateBefore
        EndWhile
    EndIf
    If isStarted
        If holdSeconds > 0.0
            Utility.Wait(holdSeconds)
        Else
            Utility.Wait(castSpell.GetCastTime() + CastChargeExtraSeconds)
        EndIf
        KI_MCP_Gefaehrte_Native.EndHandCast(companion)
        If holdSeconds > 0.0
            ; A spell that is held must not run on if the game missed that the hand let go
            Utility.Wait(CastCheckSeconds)
            companion.InterruptCast()
        Else
            Utility.Wait(CastReleaseSeconds)
        EndIf
    EndIf
    ; Back into the hands what was there before
    If rightBefore != castSpell
        Spell rightSpell = rightBefore as Spell
        If rightSpell
            companion.EquipSpell(rightSpell, HandRight)
        Else
            companion.UnequipSpell(castSpell, HandRight)
            If rightBefore
                companion.EquipItem(rightBefore, false, true)
            EndIf
        EndIf
    EndIf
    If leftBefore && companion.GetEquippedObject(HandLeft) != leftBefore
        Spell leftSpell = leftBefore as Spell
        If leftSpell
            companion.EquipSpell(leftSpell, HandLeft)
        Else
            companion.EquipItem(leftBefore, false, true)
        EndIf
    EndIf
    If !wasDrawn && !companion.IsInCombat()
        companion.SheatheWeapon()
    EndIf
    Return isStarted
EndFunction

; ---------------------------------------------------------------------- shoot
; One arrow at a target, with the bow the companion holds, on foot or from the saddle (see ACTION_SHOOT).
; What the game brings for this, looked up in its files: the movements of a rider with a bow lie with those of all
; people (animations\horse_rider\patch\mc_bow_...), the rider's behavior knows drawing and letting go, and the
; action "right hand: attack" has a branch for whoever rides and holds a bow (MountedCombatRight in Update.esm),
; with no condition that keeps it to the player. The plugin triggers that action (StartAttack is "press the attack
; button", EndAttack is "let go of it").
; In the first test in the game the companion did not draw its bow that way, neither in the saddle nor on foot, and
; put the bow away at once. Why is not known. So a shot is tried in two ways now, and each try writes down what the
; game does meanwhile (see TryShot): the notes go out with the report and are read in the log of the server.
; In the next test the game let the companion draw and shoot from the saddle once 'sheathe' was off, but the arrow
; flew straight ahead and hit the player. So the plugin turns the arrow to the target (SetArrowTarget).
; The companion looks at its target; nothing else tells the game whom the arrow is for

; Returns why the companion cannot shoot now, or "" if it can
string Function GetShootProblem(Actor companion)
    If _nativeVersion < NativeVersionWithAttack
        Return "shoot needs the plugin of the game mod (KI_MCP_Gefaehrte.dll, interface version " + NativeVersionWithAttack + " or newer)."
    EndIf
    If _isShooting
        Return "You are still shooting. Wait until that arrow is gone."
    EndIf
    If _isCasting
        Return "You are casting. Wait until that is over."
    EndIf
    If _keepsWeaponAway
        Return "Your weapon is kept away (sheathe): the game would put your bow away again at once. Give 'draw' first, then shoot."
    EndIf
    If !companion.Is3DLoaded()
        Return "You are not where the player is."
    EndIf
    If companion.IsSwimming()
        Return "You are swimming."
    EndIf
    bool isRiding = companion.IsOnMount()
    If !isRiding && companion.IsInCombat()
        Return "You are fighting on foot: there the game shoots for you, and 'attack' with a target is the command for that. shoot is for a single arrow, above all from the saddle."
    EndIf
    int rightType = companion.GetEquippedItemType(HandRight)
    int leftType = companion.GetEquippedItemType(HandLeft)
    If rightType == EquippedTypeCrossbow || leftType == EquippedTypeCrossbow
        Return "You hold a crossbow. shoot only knows bows so far."
    EndIf
    If rightType != EquippedTypeBow && leftType != EquippedTypeBow
        Return "You hold no bow. Take one into your hands first: equip with the ID of a bow from your inventory."
    EndIf
    Return ""
EndFunction

; Starts the shot and returns the text for the AI. Only call this after the command was checked
string Function StartShooting(Actor companion, Actor shootTarget)
    _shootNumber += 1
    _isShooting = true
    _shootTarget = shootTarget
    SendModEvent(EVENT_SHOOT, "", _shootNumber as float)
    string placeText = "from where you stand"
    If companion.IsOnMount()
        placeText = "from the saddle"
    EndIf
    Return "You draw your bow and shoot one arrow at " + shootTarget.GetDisplayName() + " " + placeText + ". That takes a few seconds. You are told whether the game let you draw and let go: this command is new and still being tested."
EndFunction

; Raised by StartShooting. numArg is the number of the shot
Event OnShootRequested(string eventName, string strArg, float numArg, Form sender)
    int ownShootNumber = numArg as int
    If ownShootNumber != _shootNumber
        Return
    EndIf
    Actor companion = GetCompanion()
    Actor shootTarget = _shootTarget
    If companion && shootTarget
        ShootArrow(companion, shootTarget)
    EndIf
    If ownShootNumber == _shootNumber
        _shootTarget = None
        _isShooting = false
    EndIf
EndEvent

; The companion looks at the target, takes its bow into its hands, draws it and lets go. Tells the AI what came of it
Function ShootArrow(Actor companion, Actor shootTarget)
    string targetName = shootTarget.GetDisplayName()
    bool wasDrawn = companion.IsWeaponDrawn()
    bool isRiding = companion.IsOnMount()
    string saddleText = ""
    If isRiding
        saddleText = " in the saddle"
    EndIf
    companion.SetLookAt(shootTarget)
    ; On its feet it turns to the target, as for a spell. In the saddle the horse decides where it faces
    If !isRiding && shootTarget.Is3DLoaded() && IsHoldingStill(companion)
        TurnTo(companion, companion.GetAngleZ() + companion.GetHeadingAngle(shootTarget))
    EndIf
    If !TakeBowOut(companion)
        RestoreLook(companion)
        AddFailReport("You could not shoot at " + targetName + ": your bow did not come into your hands" + saddleText + " within a few seconds. Something keeps your weapons away (passive with 'full' does, and so does sheathe).")
        Return
    EndIf
    Utility.Wait(ShootReadySeconds)
    ; The plugin turns the arrow to the target once it has left the bow (else it flies straight ahead)
    bool canAim = _nativeVersion >= NativeVersionWithArrowAim
    If canAim
        KI_MCP_Gefaehrte_Native.SetArrowTarget(companion, shootTarget)
    EndIf
    ; The first way: what the attack button does for the player. With a bow in the hands that draws it
    string shotNotes = "by action: " + TryShot(companion, true)
    If !_isShotDrawn
        ; The second way, if the first did not get the bow drawn: the events of the animation themselves
        If TakeBowOut(companion)
            Utility.Wait(ShootReadySeconds)
            shotNotes = shotNotes + " | by event: " + TryShot(companion, false)
        Else
            shotNotes = shotNotes + " | by event: not tried, the bow did not come out again"
        EndIf
    EndIf
    bool isDrawn = _isShotDrawn
    bool isReleased = _isShotReleased
    If canAim
        shotNotes = shotNotes + " | aimed " + KI_MCP_Gefaehrte_Native.GetAimedArrowCount()
        If _nativeVersion >= NativeVersionWithArrowNotes
            shotNotes = shotNotes + " (" + KI_MCP_Gefaehrte_Native.GetArrowAimNotes() + ")"
        EndIf
        KI_MCP_Gefaehrte_Native.SetArrowTarget(companion, None)
    Else
        shotNotes = shotNotes + " | not aimed, plugin older than " + NativeVersionWithArrowAim
    EndIf
    RestoreLook(companion)
    If !wasDrawn && !companion.IsInCombat()
        companion.SheatheWeapon()
    EndIf
    shotNotes = " Notes for the builders of the mod, not to be read out: " + shotNotes + "."
    If isDrawn && isReleased
        AddReport("You drew your bow" + saddleText + " and let an arrow fly at " + targetName + ". Whether it hit, 'Events' or the player tell." + shotNotes)
    ElseIf isDrawn
        AddFailReport("You drew your bow" + saddleText + ", but the game did not show that you let go of it: whether an arrow flew at " + targetName + ", only the player can tell." + shotNotes)
    Else
        AddFailReport("The game did not let you draw your bow" + saddleText + ": no arrow was shot at " + targetName + ". Either you have no arrows on, or the game does not let you do this here." + shotNotes)
    EndIf
EndFunction

; Takes the weapon into the hands and waits for it. Returns whether it is there
bool Function TakeBowOut(Actor companion)
    If !companion.IsWeaponDrawn()
        companion.DrawWeapon()
    EndIf
    float waited = 0.0
    While !companion.IsWeaponDrawn() && waited < ShootDrawSeconds
        Utility.Wait(ShootCheckSeconds)
        waited += ShootCheckSeconds
    EndWhile
    Return companion.IsWeaponDrawn()
EndFunction

; One try at a shot: by the action of the attack button (isByAction), or by the events of the animation themselves.
; Every ShootCheckSeconds it looks at how far the game says the companion is with its bow ("state", see
; GetAttackState of the plugin: 8 = drawing, 9 = arrow on, 10 = drawn, 11 and 12 = letting go, 13 and 14 = after the
; shot), whether the weapon is still in its hands ("out") and whether the animation tells the bow as drawn ("drawn"),
; and writes down every change with the seconds since the try began. "action taken" is what the game said to the
; action: 1 = it took it, 0 = it refused it, -1 = it has not got to it yet.
; Returns what was written down, and sets _isShotDrawn and _isShotReleased
string Function TryShot(Actor companion, bool isByAction)
    _isShotDrawn = false
    _isShotReleased = false
    float startTime = Utility.GetCurrentRealTime()
    string shotNotes = "weapon out " + GetFlagText(companion.IsWeaponDrawn())
    If isByAction
        KI_MCP_Gefaehrte_Native.StartAttack(companion)
    Else
        Debug.SendAnimationEvent(companion, BowStartEvent)
    EndIf
    bool hasActionResult = !isByAction
    bool hasSample = false
    int lastState = 0
    bool wasOut = false
    bool wasGraphDrawn = false
    While !_isShotDrawn && Utility.GetCurrentRealTime() - startTime < ShootNockSeconds
        Utility.Wait(ShootCheckSeconds)
        If !hasActionResult
            hasActionResult = true
            shotNotes = shotNotes + ", action taken " + KI_MCP_Gefaehrte_Native.GetAttackActionResult()
        EndIf
        int attackState = KI_MCP_Gefaehrte_Native.GetAttackState(companion)
        bool isOut = companion.IsWeaponDrawn()
        bool isGraphDrawn = companion.GetAnimationVariableBool(BowDrawnVariable)
        If !hasSample || attackState != lastState || isOut != wasOut || isGraphDrawn != wasGraphDrawn
            hasSample = true
            lastState = attackState
            wasOut = isOut
            wasGraphDrawn = isGraphDrawn
            shotNotes = shotNotes + ", " + GetShotTimeText(startTime) + " state " + attackState + " out " + GetFlagText(isOut) + " drawn " + GetFlagText(isGraphDrawn)
        EndIf
        _isShotDrawn = attackState == AttackStateBowDrawn || isGraphDrawn
    EndWhile
    If _isShotDrawn
        Utility.Wait(ShootAimSeconds)
    EndIf
    ; Letting go: the game lets the arrow fly. Also done if the bow never showed as drawn, so that nothing stays
    ; half begun
    If isByAction
        KI_MCP_Gefaehrte_Native.EndAttack(companion)
    Else
        Debug.SendAnimationEvent(companion, BowReleaseEvent)
    EndIf
    shotNotes = shotNotes + "; let go at " + GetShotTimeText(startTime)
    bool hasReleaseResult = !isByAction
    float releaseTime = Utility.GetCurrentRealTime()
    While Utility.GetCurrentRealTime() - releaseTime < ShootReleaseSeconds
        Utility.Wait(ShootCheckSeconds)
        If !hasReleaseResult
            hasReleaseResult = true
            shotNotes = shotNotes + ", action taken " + KI_MCP_Gefaehrte_Native.GetAttackActionResult()
        EndIf
        int releaseState = KI_MCP_Gefaehrte_Native.GetAttackState(companion)
        bool isStillOut = companion.IsWeaponDrawn()
        If releaseState != lastState || isStillOut != wasOut
            lastState = releaseState
            wasOut = isStillOut
            shotNotes = shotNotes + ", " + GetShotTimeText(startTime) + " state " + releaseState + " out " + GetFlagText(isStillOut)
        EndIf
        If releaseState >= AttackStateBowReleasing && releaseState <= AttackStateBowFollowThrough
            _isShotReleased = true
        EndIf
    EndWhile
    Return shotNotes
EndFunction

; "1" for yes and "0" for no, for the notes of a shot
string Function GetFlagText(bool isSet)
    If isSet
        Return "1"
    EndIf
    Return "0"
EndFunction

; The seconds since startTime with one digit behind the point, for the notes of a shot
string Function GetShotTimeText(float startTime)
    int tenths = ((Utility.GetCurrentRealTime() - startTime) * 10.0) as int
    Return "" + (tenths / 10) + "." + (tenths % 10) + " s"
EndFunction

; ---------------------------------------------------------------------- items
; equip, unequip, give and take. The target is the ID of an item as the inventory in the state lists it

; Returns why the companion cannot do this with the item, or "" if it can
string Function GetItemProblem(Actor companion, Form item, string targetText, string actionName)
    If !item
        Return "There is no item with the ID '" + targetText + "'. Take the ID from the inventory in STATE."
    EndIf
    If item as ObjectReference
        Return "'" + targetText + "' is a character or a thing in the world, not an item. Take the ID from the inventory in STATE."
    EndIf
    If actionName == ACTION_TAKE
        If Game.GetPlayer().GetItemCount(item) <= 0
            Return "The player has no " + item.GetName() + "."
        EndIf
        Return ""
    EndIf
    If companion.GetItemCount(item) <= 0
        Return "You have no " + item.GetName() + "."
    EndIf
    If actionName == ACTION_UNEQUIP && !companion.IsEquipped(item)
        Return "You are not wearing or holding " + item.GetName() + "."
    EndIf
    If actionName == ACTION_DROP && companion.IsEquipped(item)
        Return "You wear or hold " + item.GetName() + ". Put it away first with unequip if you really want to drop it."
    EndIf
    If actionName == ACTION_FAVORITE && !(item as Weapon) && !(item as Armor) && !(item as Ammo)
        Return "Only weapons, shields, pieces of armor, arrows and bolts can be favorites, " + item.GetName() + " is none of them."
    EndIf
    Return ""
EndFunction

; Does what the command says and returns the text for the AI. Only call this after GetItemProblem found nothing.
; wantedCount is for give and take: how many, 0 = all
string Function DoItemCommand(Actor companion, string actionName, Form item, int wantedCount)
    string itemName = item.GetName()
    If actionName == ACTION_FAVORITE
        ; The count of the command is 1 for on and 0 for off here
        Return SetFavorite(companion, item, wantedCount != 0)
    EndIf
    If actionName == ACTION_EQUIP && item.GetType() == FormTypeBook
        ; A spell tome: the companion reads it and knows the spell from then on, as the player would. The tome is used up.
        ; The game does not do this for characters on its own: a tome given to a follower just lies in its inventory
        Spell taughtSpell = (item as Book).GetSpell()
        If taughtSpell
            If companion.HasSpell(taughtSpell)
                Return "You know the spell " + taughtSpell.GetName() + " already, so you keep " + itemName + "."
            EndIf
            ; The companion opens the tome and reads for a moment before it knows the spell
            If PlayReadAnimation(companion)
                Utility.Wait(TomeReadSeconds)
                If !_isSitGesture
                    StopGesture(companion)
                EndIf
            EndIf
            companion.AddSpell(taughtSpell, false)
            companion.RemoveItem(item, 1, true)
            Return "You read " + itemName + " and know the spell " + taughtSpell.GetName() + " now. The tome is used up. Cast the spell with cast_spell."
        EndIf
    EndIf
    If actionName == ACTION_EQUIP && (item as Weapon) && companion.IsEquipped(item)
        ; A weapon the companion holds already is put away and taken in hand anew. The game can keep a bow as held
        ; while the companion moves like someone without a weapon and boxes; this brings the two together again
        companion.UnequipItem(item, false, true)
        Utility.Wait(RegripSeconds)
        companion.EquipItem(item, false, true)
        CheckFavoriteGear(companion)
        Return "You take " + itemName + " in hand anew."
    EndIf
    If actionName == ACTION_EQUIP
        ; The last "true" keeps the game from showing a message. Equipping a potion or food means using it up
        companion.EquipItem(item, false, true)
        If item.GetType() == FormTypePotion
            PlayUseAnimation(companion, item as Potion)
            Return "You use " + itemName + "."
        EndIf
        If IsSwitchedBack(companion, item)
            Return "You equip " + itemName + ". It is not among your favorites, so you will switch back to a favorite by yourself. Mark it with favorite if you want to keep it on."
        EndIf
        Return "You equip " + itemName + "."
    EndIf
    If actionName == ACTION_UNEQUIP
        companion.UnequipItem(item, false, true)
        Return "You put " + itemName + " away."
    EndIf
    If actionName == ACTION_DROP
        int dropCount = companion.GetItemCount(item)
        If wantedCount > 0 && wantedCount < dropCount
            dropCount = wantedCount
        EndIf
        ; What the script moves itself is no news for the events of the plugin
        If _nativeVersion >= NativeVersionWithEvents
            KI_MCP_Gefaehrte_Native.SkipTransferEvents(true)
        EndIf
        companion.DropObject(item, dropCount)
        If _nativeVersion >= NativeVersionWithEvents
            KI_MCP_Gefaehrte_Native.SkipTransferEvents(false)
        EndIf
        Return "You drop " + dropCount + " " + itemName + ". It lies on the ground where you stand."
    EndIf

    Actor player = Game.GetPlayer()
    Actor giver = companion
    Actor receiver = player
    If actionName == ACTION_TAKE
        giver = player
        receiver = companion
    EndIf
    int count = giver.GetItemCount(item)
    If wantedCount > 0 && wantedCount < count
        count = wantedCount
    EndIf
    PlayHandOverAnimation(companion, actionName, player)
    ; What the script moves itself is no news for the events of the plugin
    If _nativeVersion >= NativeVersionWithEvents
        KI_MCP_Gefaehrte_Native.SkipTransferEvents(true)
    EndIf
    giver.RemoveItem(item, count, true, receiver)
    If _nativeVersion >= NativeVersionWithEvents
        KI_MCP_Gefaehrte_Native.SkipTransferEvents(false)
    EndIf
    If actionName == ACTION_TAKE
        Return "You take " + count + " " + itemName + " from the player."
    EndIf
    Return "You give " + count + " " + itemName + " to the player."
EndFunction

; give and take: the companion holds its hand out, if it stands next to the player and has its hands free
Function PlayHandOverAnimation(Actor companion, string actionName, Actor player)
    If !CanPlayTaskAnimation(companion) || !IsHoldingStill(companion) || companion.GetDistance(player) > HandOverUnits
        Return
    EndIf
    string handOverWay = ""
    If actionName == ACTION_TAKE
        handOverWay = PlayGesture(companion, Game.GetForm(TakeIdleFormId) as Idle, TakeEvent)
    Else
        handOverWay = PlayGesture(companion, Game.GetForm(GiveIdleFormId) as Idle, GiveEvent)
    EndIf
    If handOverWay != ""
        Utility.Wait(HandOverSeconds)
    EndIf
EndFunction

; Adds a text to a list of texts with commas between them
string Function AddToList(string listText, string entry)
    If listText == ""
        Return entry
    EndIf
    Return listText + ", " + entry
EndFunction

; give and take with several items in one command: one movement of the hand, then every item changes hands.
; handOverValues: ValuesPerHandOver numbers per item (see KEY_COMMAND_ITEMS). Returns the text for the AI, which
; names what changed hands and what did not. _isHandOverOk tells whether anything did
string Function DoHandOver(Actor companion, string actionName, int[] handOverValues)
    _isHandOverOk = false
    Actor player = Game.GetPlayer()
    Actor giver = companion
    Actor receiver = player
    If actionName == ACTION_TAKE
        giver = player
        receiver = companion
    EndIf
    ; drop: nobody receives anything, the items fall to the ground where the companion stands
    bool isDrop = actionName == ACTION_DROP
    If !isDrop
        PlayHandOverAnimation(companion, actionName, player)
    EndIf
    ; What the script moves itself is no news for the events of the plugin
    If _nativeVersion >= NativeVersionWithEvents
        KI_MCP_Gefaehrte_Native.SkipTransferEvents(true)
    EndIf
    string doneText = ""
    string failedText = ""
    int doneKinds = 0
    int place = 0
    int index = 0
    While index + ValuesPerHandOver <= handOverValues.Length
        place += 1
        Form item = GetFormFromHalves(handOverValues[index], handOverValues[index + 1])
        int wantedCount = handOverValues[index + 2]
        If !item || (item as ObjectReference)
            failedText = AddToList(failedText, "number " + place + " of your list (no such item)")
        Else
            int count = giver.GetItemCount(item)
            If count <= 0
                failedText = AddToList(failedText, item.GetName() + " (none there)")
            ElseIf isDrop && companion.IsEquipped(item)
                failedText = AddToList(failedText, item.GetName() + " (you wear or hold it, unequip it first)")
            Else
                If wantedCount > 0 && wantedCount < count
                    count = wantedCount
                EndIf
                If isDrop
                    companion.DropObject(item, count)
                Else
                    ; The "true" keeps the game from showing a message
                    giver.RemoveItem(item, count, true, receiver)
                EndIf
                doneKinds += 1
                If doneKinds <= HandOverNamedCount
                    doneText = AddToList(doneText, count + " " + item.GetName())
                EndIf
            EndIf
        EndIf
        index += ValuesPerHandOver
    EndWhile
    If _nativeVersion >= NativeVersionWithEvents
        KI_MCP_Gefaehrte_Native.SkipTransferEvents(false)
    EndIf
    _isHandOverOk = doneKinds > 0
    If doneKinds > HandOverNamedCount
        doneText = doneText + " and " + (doneKinds - HandOverNamedCount) + " more kinds of items"
    EndIf
    string handOverText = "Nothing changed hands."
    If isDrop
        handOverText = "Nothing was dropped."
    EndIf
    If doneKinds > 0 && actionName == ACTION_TAKE
        handOverText = "You take from the player: " + doneText + "."
    ElseIf doneKinds > 0 && isDrop
        handOverText = "You drop: " + doneText + ". It lies on the ground where you stand."
    ElseIf doneKinds > 0
        handOverText = "You give the player: " + doneText + "."
    EndIf
    If failedText != "" && isDrop
        handOverText = handOverText + " Not dropped: " + failedText + "."
    ElseIf failedText != ""
        handOverText = handOverText + " Not handed over: " + failedText + "."
    EndIf
    Return handOverText
EndFunction

; --------------------------------------------------------------- store
; The companion walks to a container (or a dead body) like loot does and puts items of its own into it

; Returns why the companion cannot put things into the target, or "" if it can
string Function GetStoreProblem(Actor companion, ObjectReference target, int[] storeValues)
    Actor targetActor = target as Actor
    If targetActor
        If !targetActor.IsDead()
            Return target.GetDisplayName() + " is alive. You can only store things in containers and dead bodies; give them to the player with give."
        EndIf
    ElseIf !IsContainer(target)
        Return target.GetDisplayName() + " is no targetContainer. Take one from 'Things' in STATE."
    ElseIf target.IsLocked()
        Return target.GetDisplayName() + " is locked."
    EndIf
    If storeValues.Length < ValuesPerHandOver
        Return "The command named no items to store."
    EndIf
    Return ""
EndFunction

; Sends the companion to the targetContainer. Only call this after GetStoreProblem found nothing.
; followAgain: a loot that this one replaces had already made a following companion wait
string Function StartStore(Actor companion, ObjectReference targetContainer, int[] storeValues, bool followAgain)
    _followAfterLoot = followAgain || !IsWaiting(companion)
    SetWaiting(companion, true)
    _isLootWalk = true
    _isStore = true
    _storeValues = storeValues
    _lootItem = None
    _walkTarget = targetContainer
    StartWalk()
    int kinds = storeValues.Length / ValuesPerHandOver
    Return "You walk to " + GetLootName(targetContainer) + " to put " + kinds + " kinds of items into it. Your next STATE tells you what went in."
EndFunction

; Called by FinishLoot when the walk of a store is over: the companion goes through the container and puts the
; items in. Returns the text for the AI; _isStoreOk tells whether anything went in
string Function DoStore(Actor companion, ObjectReference targetContainer, int[] storeValues)
    _isStoreOk = false
    string containerName = GetLootName(targetContainer)
    If targetContainer.IsDisabled()
        Return "You stored nothing: " + containerName + " is gone."
    EndIf
    If !(targetContainer as Actor) && targetContainer.IsLocked()
        Return "You stored nothing: " + containerName + " is locked."
    EndIf
    ; What the script moves itself is no news for the events of the plugin
    If _nativeVersion >= NativeVersionWithEvents
        KI_MCP_Gefaehrte_Native.SkipTransferEvents(true)
    EndIf
    string doneText = ""
    string failedText = ""
    int doneKinds = 0
    int place = 0
    int index = 0
    While index + ValuesPerHandOver <= storeValues.Length
        place += 1
        Form item = GetFormFromHalves(storeValues[index], storeValues[index + 1])
        int wantedCount = storeValues[index + 2]
        If !item || (item as ObjectReference)
            failedText = AddToList(failedText, "number " + place + " of your list (no such item)")
        Else
            int count = companion.GetItemCount(item)
            If count <= 0
                failedText = AddToList(failedText, item.GetName() + " (you have none)")
            ElseIf companion.IsEquipped(item)
                failedText = AddToList(failedText, item.GetName() + " (you wear or hold it, unequip it first)")
            Else
                If wantedCount > 0 && wantedCount < count
                    count = wantedCount
                EndIf
                ; The "true" keeps the game from showing a message
                companion.RemoveItem(item, count, true, targetContainer)
                doneKinds += 1
                If doneKinds <= HandOverNamedCount
                    doneText = AddToList(doneText, count + " " + item.GetName())
                EndIf
            EndIf
        EndIf
        index += ValuesPerHandOver
    EndWhile
    If _nativeVersion >= NativeVersionWithEvents
        KI_MCP_Gefaehrte_Native.SkipTransferEvents(false)
    EndIf
    _isStoreOk = doneKinds > 0
    If doneKinds > HandOverNamedCount
        doneText = doneText + " and " + (doneKinds - HandOverNamedCount) + " more kinds of items"
    EndIf
    string storeText = "Nothing went into " + containerName + "."
    If doneKinds > 0
        storeText = "You put into " + containerName + ": " + doneText + "."
    EndIf
    If failedText != ""
        storeText = storeText + " Not stored: " + failedText + "."
    EndIf
    Return storeText + " " + containerName + " now holds " + targetContainer.GetNumItems() + " kinds of items."
EndFunction

; The end of the walk of a store (see FinishLoot): through the targetContainer, items in, up again, report
Function FinishStore(Actor companion, ObjectReference targetContainer, int ownWalkNumber, bool hasArrived)
    int[] storeValues = _storeValues
    _storeValues = new int[1]
    bool isDown = StartLootAnimation(companion, targetContainer)
    If isDown
        Utility.Wait(LootKneelSeconds)
        If ownWalkNumber != _walkNumber
            ; A newer command has taken over meanwhile: the companion gets up and puts nothing in
            EndLootAnimation(companion, targetContainer, true)
            AddReport("You stepped back from " + GetLootName(targetContainer) + " without storing anything, because your next command came first.")
            Return
        EndIf
    EndIf
    string reportText = DoStore(companion, targetContainer, storeValues)
    If !hasArrived && !isDown
        reportText = reportText + " You did not get all the way there."
    EndIf
    If isDown
        If ownWalkNumber == _walkNumber
            Utility.Wait(LootAfterSeconds)
        EndIf
        EndLootAnimation(companion, targetContainer, ownWalkNumber != _walkNumber)
    EndIf
    If _isStoreOk
        AddReport(reportText)
    Else
        AddFailReport(reportText)
    EndIf
    If ownWalkNumber == _walkNumber
        If _followAfterLoot
            SetWaiting(companion, false)
        EndIf
        _isLooting = false
    EndIf
EndFunction

; --------------------------------------------------------------- favorites
; The game lets a follower hold and wear the strongest things it carries. The companion says which of its things it
; wants to fight in: its favorites. Everything else it carries is baggage

bool Function IsFavoriteItem(Actor owner, Form item)
    If !owner || !item || owner != _favoriteOwner || _favoriteItems.Length == 0
        Return false
    EndIf
    Return _favoriteItems.Find(item) >= 0
EndFunction

bool Function IsRangedWeapon(Weapon item)
    int weaponType = item.GetWeaponType()
    Return weaponType == WeaponTypeBow || weaponType == WeaponTypeCrossbow
EndFunction

; favorite: puts the mark on an item of the companion or takes it off. Returns the text for the AI
string Function SetFavorite(Actor companion, Form item, bool isOn)
    string itemName = item.GetName()
    If _favoriteOwner != companion || _favoriteItems.Length != FavoriteItemCount
        ; The first favorite ever, or another companion than before: the list starts empty
        _favoriteItems = Utility.CreateFormArray(FavoriteItemCount)
        _favoriteOwner = companion
    EndIf
    int place = _favoriteItems.Find(item)
    If !isOn
        If place < 0
            Return itemName + " is not among your favorites."
        EndIf
        _favoriteItems[place] = None
        UpdateFavoriteKinds()
        Return itemName + " is no favorite of yours any more."
    EndIf
    If place >= 0
        Return itemName + " is among your favorites already."
    EndIf
    place = _favoriteItems.Find(None)
    If place < 0
        ; All places are taken: one whose item the companion does not carry any more is given up
        int index = 0
        While index < _favoriteItems.Length && place < 0
            If companion.GetItemCount(_favoriteItems[index]) <= 0
                place = index
            EndIf
            index += 1
        EndWhile
    EndIf
    If place < 0
        Return "You have " + FavoriteItemCount + " favorites already. Take the mark off one of them first (favorite with 'off')."
    EndIf
    _favoriteItems[place] = item
    UpdateFavoriteKinds()
    CheckFavoriteGear(companion)
    Return itemName + " is among your favorites now. By yourself you only switch between your favorites from now on."
EndFunction

Function UpdateFavoriteKinds()
    _hasFavoriteWeapon = false
    _hasFavoriteArmor = false
    _hasFavoriteAmmo = false
    int index = 0
    While index < _favoriteItems.Length
        Form favorite = _favoriteItems[index]
        If favorite as Weapon
            _hasFavoriteWeapon = true
        ElseIf favorite as Armor
            _hasFavoriteArmor = true
        ElseIf favorite as Ammo
            _hasFavoriteAmmo = true
        EndIf
        index += 1
    EndWhile
EndFunction

; The favorite weapon the companion carries for close combat or for range: the one with the most damage.
; If it has none of that kind, any favorite weapon it carries
Weapon Function FindFavoriteWeapon(Actor companion, bool isRanged)
    Weapon best
    Weapon other
    int index = 0
    While index < _favoriteItems.Length
        Weapon candidate = _favoriteItems[index] as Weapon
        If candidate && companion.GetItemCount(candidate) > 0
            If IsRangedWeapon(candidate) == isRanged
                If !best || candidate.GetBaseDamage() > best.GetBaseDamage()
                    best = candidate
                EndIf
            ElseIf !other
                other = candidate
            EndIf
        EndIf
        index += 1
    EndWhile
    If best
        Return best
    EndIf
    Return other
EndFunction

; The favorite piece of armor the companion carries for this part of the body (a slot mask), or None
Armor Function FindFavoriteArmor(Actor companion, int slotMask)
    int index = 0
    While index < _favoriteItems.Length
        Armor candidate = _favoriteItems[index] as Armor
        If candidate && Math.LogicalAnd(candidate.GetSlotMask(), slotMask) != 0 && companion.GetItemCount(candidate) > 0
            Return candidate
        EndIf
        index += 1
    EndWhile
    Return None
EndFunction

; equip: whether the companion will put this item away again by itself, because it has a favorite in its place
bool Function IsSwitchedBack(Actor companion, Form item)
    If companion != _favoriteOwner || IsFavoriteItem(companion, item)
        Return false
    EndIf
    Weapon itemWeapon = item as Weapon
    If itemWeapon
        Return _hasFavoriteWeapon && itemWeapon.GetWeaponType() != WeaponTypeStaff
    EndIf
    Armor itemArmor = item as Armor
    If itemArmor && _hasFavoriteArmor
        Return FindFavoriteArmor(companion, itemArmor.GetSlotMask()) != None
    EndIf
    Return false
EndFunction

; Once a second (see OnFollowWatchRequested): if the game has handed the companion a weapon, a shield or a piece of
; armor that is no favorite, and the companion has a favorite in its place, it takes the favorite instead.
; The game has no switch that keeps a character from using an item (UnequipItem with abPreventEquip does not work
; for the weapons of characters), so this looks again and again. Staffs are left alone
Function CheckFavoriteGear(Actor companion)
    If !companion || companion != _favoriteOwner || (!_hasFavoriteWeapon && !_hasFavoriteArmor && !_hasFavoriteAmmo)
        Return
    EndIf
    If companion.IsDead() || !companion.Is3DLoaded()
        Return
    EndIf
    If _hasFavoriteWeapon || _hasFavoriteAmmo
        Weapon heldWeapon = companion.GetEquippedWeapon()
        If _hasFavoriteWeapon && heldWeapon && heldWeapon.GetWeaponType() != WeaponTypeStaff && !IsFavoriteItem(companion, heldWeapon)
            Weapon wantedWeapon = FindFavoriteWeapon(companion, IsRangedWeapon(heldWeapon))
            If wantedWeapon
                companion.EquipItem(wantedWeapon, false, true)
                heldWeapon = wantedWeapon
            EndIf
        EndIf
        If _hasFavoriteAmmo && heldWeapon && IsRangedWeapon(heldWeapon)
            CheckFavoriteAmmo(companion, heldWeapon.GetWeaponType() == WeaponTypeCrossbow)
        EndIf
    EndIf
    If _hasFavoriteArmor
        CheckFavoriteArmor(companion, SlotMaskShield)
        CheckFavoriteArmor(companion, SlotMaskBody)
        CheckFavoriteArmor(companion, SlotMaskHead)
        CheckFavoriteArmor(companion, SlotMaskHair)
        CheckFavoriteArmor(companion, SlotMaskCirclet)
        CheckFavoriteArmor(companion, SlotMaskHands)
        CheckFavoriteArmor(companion, SlotMaskFeet)
    EndIf
EndFunction

; The companion holds a bow or a crossbow: if it carries favorite ammunition for it and has none of that on, it
; takes the first one. Arrows go with a bow, bolts with a crossbow (only the plugin can tell them apart)
Function CheckFavoriteAmmo(Actor companion, bool isCrossbow)
    Form wantedAmmo = None
    int index = 0
    While index < _favoriteItems.Length
        Form candidate = _favoriteItems[index]
        If (candidate as Ammo) && companion.GetItemCount(candidate) > 0
            bool isFitting = true
            If _nativeVersion >= NativeVersionWithAmmoKind
                isFitting = (KI_MCP_Gefaehrte_Native.GetAmmoKind(candidate) == AmmoKindBolt) == isCrossbow
            EndIf
            If isFitting
                If companion.IsEquipped(candidate)
                    ; A favorite is on already
                    Return
                EndIf
                If !wantedAmmo
                    wantedAmmo = candidate
                EndIf
            EndIf
        EndIf
        index += 1
    EndWhile
    If wantedAmmo
        companion.EquipItem(wantedAmmo, false, true)
    EndIf
EndFunction

; A measurement for the companion that boxes although it holds its bow (to be taken out again once the cause is
; known): while it fights and the game has a bow or a crossbow in its hands, the state tells as "companion_hands"
; what the game has in the right and in the left hand (GetEquippedItemType), what the animation shows for the right
; and the left hand (iRightHandType, iLeftHandType), and whether the weapon is drawn
Function AddHandTypesToState(int stateHandle, Actor companion)
    If !companion || !companion.Is3DLoaded() || !companion.IsInCombat()
        Return
    EndIf
    int rightType = companion.GetEquippedItemType(1)
    int leftType = companion.GetEquippedItemType(0)
    If rightType != EquippedTypeBow && rightType != EquippedTypeCrossbow && leftType != EquippedTypeBow && leftType != EquippedTypeCrossbow
        Return
    EndIf
    int[] handValues = Utility.CreateIntArray(HandValueCount)
    handValues[0] = rightType
    handValues[1] = leftType
    handValues[2] = companion.GetAnimationVariableInt("iRightHandType")
    handValues[3] = companion.GetAnimationVariableInt("iLeftHandType")
    handValues[4] = ToNumber(companion.IsWeaponDrawn())
    SKSE_HTTP.setIntArray(stateHandle, "companion_hands", handValues)
EndFunction

Function CheckFavoriteArmor(Actor companion, int slotMask)
    Form worn = companion.GetWornForm(slotMask)
    If !worn || IsFavoriteItem(companion, worn)
        Return
    EndIf
    Armor wantedArmor = FindFavoriteArmor(companion, slotMask)
    If wantedArmor
        companion.EquipItem(wantedArmor, false, true)
    EndIf
EndFunction

; Whether a character or a thing is in the loaded area, so that the companion can walk to it or look at it
bool Function IsInReach(ObjectReference target)
    If target.Is3DLoaded()
        Return true
    EndIf
    If target as Actor
        Return false
    EndIf
    ; A map marker has no shape, so it never has a body in the world. It counts if the piece of the world it is in is loaded
    Cell targetCell = target.GetParentCell()
    If !targetCell
        Return false
    EndIf
    Return targetCell.IsAttached()
EndFunction

; ---------------------------------------------------------- look and gesture
; look_at: the companion keeps its eyes on a character or a thing until look_at without a target frees them again.
; gesture: the companion plays one of the animations the game has for characters (wave, bow, applaud ...)

; Only call this after the command was checked. No target = look around freely again
string Function DoLookAt(Actor companion, ObjectReference target)
    ; From here on the AI says where the eyes go, so the end of a sentence must not move them any more
    _sayLookTarget = None
    If !target
        _lookTarget = None
        RestoreLook(companion)
        If _hasLeader && _leader
            Return "You keep your eyes on " + _leader.GetDisplayName() + " again, whom you follow."
        EndIf
        Return "You look where you like again."
    EndIf
    companion.SetLookAt(target)
    _lookTarget = target
    ; The head only turns so far. If the target is further to the side and the companion stands around, the body turns as well
    float angle = companion.GetHeadingAngle(target)
    If (angle > LookTurnDegrees || angle < -LookTurnDegrees) && !IsWalking(companion) && !companion.IsInCombat() && companion.GetSitState() == 0
        TurnTo(companion, companion.GetAngleZ() + angle)
    EndIf
    Return "You look at " + target.GetDisplayName() + " now. 'look_at' without a target lets you look around freely again."
EndFunction

; ------------------------------------------------------------ say: eyes, face, hands
; While the companion speaks it looks at whom it speaks to, its face can take on a look and its hands move.
; All of that only lasts for the sentence: the server sends say_end when the sound is over (see ReleaseSay)

; Whether the companion could stand around: not walking somewhere, not running to catch up, not fighting, not sitting,
; and not moving as far as the game tells right away. (follow with run is looked at like any following: see IsStandingAround)
bool Function IsHoldingStill(Actor companion)
    If IsWalking(companion) || _runMode == RunModeWalk || _runMode == RunModeCatchUp || companion.IsInCombat() || companion.GetSitState() != 0
        Return false
    EndIf
    Return companion.GetAnimationVariableFloat(SpeedVariable) < StandingSpeedLimit
EndFunction

; Whether the companion stands around. Only then say turns its body and plays animations, whatever the manner:
; an animation for talking can stop a walking character on the spot, which made the companion fall behind.
; A companion that follows someone has to be close to them, and neither of the two may be moving.
; This call takes SayStillSampleSeconds, because it measures twice where the two are
bool Function IsStandingAround(Actor companion)
    If !IsHoldingStill(companion)
        Return false
    EndIf
    Actor guide = None
    If _hasLeader
        guide = _leader
    ElseIf !IsWaiting(companion)
        guide = Game.GetPlayer()
    EndIf
    float guideX = 0.0
    float guideY = 0.0
    If guide
        If companion.GetDistance(guide) > SayStillNearUnits
            Return false
        EndIf
        guideX = guide.GetPositionX()
        guideY = guide.GetPositionY()
    EndIf
    float ownX = companion.GetPositionX()
    float ownY = companion.GetPositionY()
    Utility.Wait(SayStillSampleSeconds)
    float movedX = companion.GetPositionX() - ownX
    float movedY = companion.GetPositionY() - ownY
    If movedX * movedX + movedY * movedY > SayStillMovedUnits * SayStillMovedUnits
        Return false
    EndIf
    If guide
        movedX = guide.GetPositionX() - guideX
        movedY = guide.GetPositionY() - guideY
        If movedX * movedX + movedY * movedY > SayStillMovedUnits * SayStillMovedUnits
            Return false
        EndIf
    EndIf
    Return IsHoldingStill(companion)
EndFunction

; say: makes the companion look at whom it speaks to. The target of the command is that character, no target means
; the player. A look_at of the AI that still holds stays if say names no target.
; Returns what to add to the result for the AI ("" = nothing)
string Function StartSayLook(Actor companion, int commandHandle)
    _isSayDelayed = false
    _sayNumber = SKSE_HTTP.getInt(commandHandle, KEY_COMMAND_SAY_NUMBER, 0)
    string lookText = SKSE_HTTP.getString(commandHandle, KEY_COMMAND_TARGET, "")
    ObjectReference lookTarget = GetTargetForm(commandHandle) as ObjectReference
    string lookNote = ""
    If lookText != "" && (!lookTarget || lookTarget == companion || !lookTarget.Is3DLoaded())
        lookNote = " But '" + lookText + "' is not around here, so you do not look at them while you speak."
        lookTarget = None
    EndIf
    If !lookTarget
        If _lookTarget
            ; The AI keeps the eyes on something on purpose. A sentence before this one may have moved them away
            If _sayLookTarget
                companion.SetLookAt(_lookTarget)
                _sayLookTarget = None
            EndIf
            Return lookNote
        EndIf
        lookTarget = Game.GetPlayer()
    EndIf
    companion.SetLookAt(lookTarget)
    _sayLookTarget = lookTarget
    Return lookNote
EndFunction

; say: the head only turns so far. If whom the companion speaks to is further to the side, the body turns as well.
; Only call this for a companion that stands around
Function TurnToSayTarget(Actor companion)
    ObjectReference lookTarget = _sayLookTarget
    If !lookTarget
        Return
    EndIf
    float angle = companion.GetHeadingAngle(lookTarget)
    If angle > LookTurnDegrees || angle < -LookTurnDegrees
        companion.SetAngle(companion.GetAngleX(), companion.GetAngleY(), companion.GetAngleZ() + angle)
    EndIf
EndFunction

; say: how much noise the sentence of this command makes for characters that listen for enemies: none in a low
; voice, more when it is called out
int Function GetSayNoise(int commandHandle)
    If SKSE_HTTP.getInt(commandHandle, KEY_COMMAND_QUIET, 0) != 0
        Return 0
    EndIf
    If SKSE_HTTP.getInt(commandHandle, KEY_COMMAND_LOUD, 0) != 0
        Return SayNoiseLoud
    EndIf
    Return SayNoiseNormal
EndFunction

; say: the game itself does not let characters hear what someone says. So that speaking can give the companion away,
; the script tells the game about the noise, as it does for a tripwire
Function MakeSayNoise(Actor companion, int noise)
    If noise > 0
        companion.CreateDetectionEvent(companion, noise)
    EndIf
EndFunction

; say: the look that goes with how the companion speaks (below 0 = none). A look the AI put on with expression stays.
; isQuiet: the companion speaks in a low voice, then the look is weaker
Function StartSayFace(Actor companion, int mood, bool isQuiet = false)
    If _expressionName != ""
        _isSayFaceSet = false
        Return
    EndIf
    If mood < 0 || mood > HighestMood
        If _isSayFaceSet
            _isSayFaceSet = false
            companion.ClearExpressionOverride()
        EndIf
        Return
    EndIf
    If isQuiet
        companion.SetExpressionOverride(mood, QuietMoodStrength)
    Else
        companion.SetExpressionOverride(mood, SayMoodStrength)
    EndIf
    _isSayFaceSet = true
EndFunction

; say and say_talk: plays the animation the server picked for the hands: an animation event of the game by its name,
; or an animation ("Idle") by its ID, sent where loot has the ID of an item.
; Only call this for a companion that stands around (see IsStandingAround)
Function PlaySayAnimation(Actor companion, int commandHandle)
    PlayTalkAnimation(companion, SKSE_HTTP.getString(commandHandle, KEY_COMMAND_TALK, ""), SKSE_HTTP.getInt(commandHandle, KEY_COMMAND_ITEM_HIGH, 0), SKSE_HTTP.getInt(commandHandle, KEY_COMMAND_ITEM_LOW, 0))
EndFunction

; The same with the animation given directly: the name of an animation event, or the two halves of the ID of an Idle
Function PlayTalkAnimation(Actor companion, string talkEvent, int idleHigh, int idleLow)
    If talkEvent == "" && idleHigh == 0 && idleLow == 0
        Return
    EndIf
    If _isGesturing || companion.IsWeaponDrawn()
        Return
    EndIf
    If talkEvent != ""
        Debug.SendAnimationEvent(companion, talkEvent)
        _isSayPoseHeld = true
    Else
        Idle talkIdle = GetFormFromHalves(idleHigh, idleLow) as Idle
        If talkIdle && companion.PlayIdle(talkIdle)
            _isSayPoseHeld = true
        EndIf
    EndIf
    If _isSayPoseHeld && !_isSayWatchRunning
        _isSayWatchRunning = true
        SendModEvent(EVENT_SAY_WATCH, "", _sayNumber as float)
    EndIf
EndFunction

; Raised by PlaySayAnimation. While the companion moves its hands for a sentence, this keeps looking whether it still
; stands around. As soon as it has to walk (whom it follows walks off, a fight, a new command), the animation is ended
; at once instead of at the end of the sentence, so that the companion never stays behind in a pose
Event OnSayWatchRequested(string eventName, string strArg, float numArg, Form sender)
    Actor companion = GetCompanion()
    While companion && _isSayPoseHeld
        ; This call is what takes the time between two looks
        If !IsStandingAround(companion) && _isSayPoseHeld
            _isSayPoseHeld = false
            If !_isGesturing
                Debug.SendAnimationEvent(companion, AnimationEventDefault)
            EndIf
        Else
            Utility.Wait(SayStillSampleSeconds)
        EndIf
    EndWhile
    _isSayWatchRunning = false
EndEvent

; Whether the companion is on a walk. A plain walk of move_to counts as done once the companion stands close to where
; it was to stop: then the walk is ended here. The walks of loot, enter, pick_up, sit and make_room still have
; something to do at their end, so they only end on their own
bool Function IsWalking(Actor companion)
    ObjectReference walkTarget = _walkTarget
    If !walkTarget
        Return false
    EndIf
    If _isLootWalk || _isEnterWalk || _isRoomWalk || _isMoveWalk || _isPickUp || _isSitWalk || _runMode == RunModeWalk
        Return true
    EndIf
    If companion.GetDistance(walkTarget) > WalkArrivedUnits || companion.GetAnimationVariableFloat(SpeedVariable) >= StandingSpeedLimit
        Return true
    EndIf
    ; Arrived. What is still running of the walk finds a new number when it comes back and stays silent
    EndWalk()
    Return false
EndFunction

; say: if the companion speaks to a character other than the player, and neither fights, sits, walks somewhere nor
; follows someone else, the sentence is handed to OnSayApproachRequested: the companion stops, walks over if needed,
; turns and only then speaks. Returns the text for the AI, or "" if the sentence is to be spoken right away as always
string Function StartSayApproach(Actor companion, int commandHandle, Topic sayTopic)
    Actor target = GetTargetForm(commandHandle) as Actor
    If !target || target == Game.GetPlayer() || target == companion || target.IsDead() || !target.Is3DLoaded() || !companion.Is3DLoaded()
        Return ""
    EndIf
    If companion.IsInCombat() || companion.GetSitState() != 0 || IsWalking(companion) || _hasLeader
        Return ""
    EndIf
    _sayNumber = SKSE_HTTP.getInt(commandHandle, KEY_COMMAND_SAY_NUMBER, 0)
    _isSayDelayed = true
    _sayApproachTarget = target
    _sayApproachTopic = sayTopic
    _sayApproachMood = SKSE_HTTP.getInt(commandHandle, KEY_COMMAND_FACE, -1)
    _sayApproachListenerMood = SKSE_HTTP.getInt(commandHandle, KEY_COMMAND_LISTENER_FACE, -1)
    _isSayApproachQuiet = SKSE_HTTP.getInt(commandHandle, KEY_COMMAND_QUIET, 0) != 0
    _sayApproachNoise = GetSayNoise(commandHandle)
    _sayApproachTalk = SKSE_HTTP.getString(commandHandle, KEY_COMMAND_TALK, "")
    _sayApproachIdleHigh = SKSE_HTTP.getInt(commandHandle, KEY_COMMAND_ITEM_HIGH, 0)
    _sayApproachIdleLow = SKSE_HTTP.getInt(commandHandle, KEY_COMMAND_ITEM_LOW, 0)
    _sayApproachMs = SKSE_HTTP.getInt(commandHandle, KEY_COMMAND_SAY_MS, 0)
    _isSayApproachFollowing = !IsWaiting(companion)
    SendModEvent(EVENT_SAY_APPROACH, "", _sayNumber as float)
    If companion.GetDistance(target) > SayApproachUnits
        Return "You go over to " + target.GetDisplayName() + " and say it there."
    EndIf
    Return "You stop, turn to " + target.GetDisplayName() + " and say it."
EndFunction

; Raised by StartSayApproach. numArg is the number of the sentence: a newer sentence or command makes this one give up
Event OnSayApproachRequested(string eventName, string strArg, float numArg, Form sender)
    int ownNumber = numArg as int
    Actor companion = GetCompanion()
    Actor target = _sayApproachTarget
    If !companion || !target || ownNumber != _sayNumber
        Return
    EndIf
    bool wasFollowing = _isSayApproachFollowing
    ; Stop. A companion that follows the player waits for the moment
    If wasFollowing
        SetWaiting(companion, true)
        Utility.Wait(SayStopSeconds)
    EndIf
    If ownNumber != _sayNumber
        Return
    EndIf
    ; Too far away to talk: walk over as move_to does, and stop a little in front
    If companion.GetDistance(target) > SayApproachUnits
        EndWalk()
        StartMoveTo(companion, target, MoveToPersonMeters)
        ObjectReference walkTarget = _walkTarget
        float waited = 0.0
        While walkTarget && _walkTarget == walkTarget && waited < SayApproachSeconds && ownNumber == _sayNumber
            Utility.Wait(SayApproachCheckSeconds)
            waited += SayApproachCheckSeconds
            IsWalking(companion)
        EndWhile
        If ownNumber != _sayNumber
            ; A newer command took over. It has ended the walk already if it needed to
            Return
        EndIf
        If walkTarget && _walkTarget == walkTarget
            ; Did not get there in time: the companion speaks from where it is
            EndWalk()
        EndIf
    EndIf
    ; Turn the whole body to whom it speaks to, look at them and speak
    float angle = companion.GetHeadingAngle(target)
    If angle > SayTurnDegrees || angle < -SayTurnDegrees
        companion.SetAngle(companion.GetAngleX(), companion.GetAngleY(), companion.GetAngleZ() + angle)
    EndIf
    companion.SetLookAt(target, true)
    _sayLookTarget = target
    companion.Say(_sayApproachTopic)
    HoldTalkLook(companion, target)
    MakeSayNoise(companion, _sayApproachNoise)
    StartSayFace(companion, _sayApproachMood, _isSayApproachQuiet)
    StartListening(companion, target as Actor, _sayApproachListenerMood)
    PlayTalkAnimation(companion, _sayApproachTalk, _sayApproachIdleHigh, _sayApproachIdleLow)
    ; The server's say_end came too early for this sentence, so the end is waited for here.
    ; The game turns a character that speaks towards the player (Say of Skyrim knows nobody else to speak to).
    ; So for the whole sentence the script keeps looking and turns the companion back to whom it speaks to
    float sentenceSeconds = (_sayApproachMs as float) / 1000.0 + SayEndExtraSeconds
    float spokenSeconds = 0.0
    While spokenSeconds < sentenceSeconds && ownNumber == _sayNumber
        Utility.Wait(SayFaceCheckSeconds)
        spokenSeconds += SayFaceCheckSeconds
        If ownNumber == _sayNumber
            HoldTalkLook(companion, target)
        EndIf
        If ownNumber == _sayNumber && !_walkTarget && !companion.IsInCombat() && companion.GetSitState() == 0
            angle = companion.GetHeadingAngle(target)
            If angle > SayTurnDegrees || angle < -SayTurnDegrees
                companion.SetAngle(companion.GetAngleX(), companion.GetAngleY(), companion.GetAngleZ() + angle)
                companion.SetLookAt(target, true)
            EndIf
        EndIf
    EndWhile
    If ownNumber != _sayNumber
        Return
    EndIf
    _isSayDelayed = false
    ReleaseSay(companion)
    If wasFollowing && IsWaiting(companion) && !_walkTarget
        SetWaiting(companion, false)
    EndIf
EndEvent

; say to a character: that character keeps its eyes on the companion while the companion speaks to it, and its face
; takes on the look the server picked for how the companion speaks (mood below 0 = its face stays as it is).
; Only the head and the face: the character goes on with what it is doing. Not the player, and nobody who is dead,
; asleep or fighting
Function StartListening(Actor companion, Actor listener, int mood)
    StopListening()
    If !listener || listener == companion || listener == Game.GetPlayer()
        Return
    EndIf
    If listener.IsDead() || listener.IsInCombat() || !listener.Is3DLoaded() || listener.GetSleepState() != 0
        Return
    EndIf
    listener.SetLookAt(companion)
    _sayListener = listener
    ; The whole body only turns if the listener really stands. Someone who walks, sits or works keeps at it and
    ; only turns the head. The game has no turn for other characters that scripts could start, so this is a jolt
    If IsStandingIdle(listener)
        float offDegrees = listener.GetHeadingAngle(companion)
        If offDegrees > ListenerTurnDegrees || offDegrees < -ListenerTurnDegrees
            listener.SetAngle(listener.GetAngleX(), listener.GetAngleY(), listener.GetAngleZ() + offDegrees)
        EndIf
    EndIf
    If mood >= 0 && mood <= HighestMood
        listener.SetExpressionOverride(mood, ListenerMoodStrength)
        _isListenerFaceSet = true
    EndIf
EndFunction

; Whether a character stands around with nothing to do: not riding, not sitting or using furniture, not in a
; scene, not talking to the player, and not on its way somewhere
bool Function IsStandingIdle(Actor someone)
    If someone.IsOnMount() || someone.GetSitState() != 0 || someone.GetFurnitureReference()
        Return false
    EndIf
    If someone.GetCurrentScene() || someone.IsInDialogueWithPlayer()
        Return false
    EndIf
    Return someone.GetAnimationVariableFloat(SpeedVariable) < StandingSpeedLimit
EndFunction

; The sentence is over: the eyes and the face of whom the companion spoke to are its own again
Function StopListening()
    Actor listener = _sayListener
    _sayListener = None
    If listener
        listener.ClearLookAt()
        If _isListenerFaceSet
            listener.ClearExpressionOverride()
        EndIf
    EndIf
    _isListenerFaceSet = false
EndFunction

; Why the target of a command is not really there, as the text for the AI, or "" if it is there or the command names
; no target in the world. The plugin tells (see GetAbsenceReason there). The horse commands are left out: the own
; horse may stand far away. So is mount with the own horse as its target: in a test the horse stood at a stable far
; away, the game had not loaded it, and mount was refused although StartRiding brings such a horse. A horse that is
; not the companion's own has to be there: nobody takes a horse that nobody sees
string Function GetAbsentTargetText(int commandHandle, string actionName)
    If _nativeVersion < NativeVersionWithPresence
        Return ""
    EndIf
    If actionName == ACTION_CALL_HORSE || actionName == ACTION_RENAME_HORSE || actionName == ACTION_RELEASE_HORSE
        Return ""
    EndIf
    If SKSE_HTTP.getInt(commandHandle, KEY_COMMAND_TARGET_HIGH, 0) == 0 && SKSE_HTTP.getInt(commandHandle, KEY_COMMAND_TARGET_LOW, 0) == 0
        Return ""
    EndIf
    ObjectReference namedTarget = GetTargetForm(commandHandle) as ObjectReference
    If !namedTarget
        Return ""
    EndIf
    If actionName == ACTION_MOUNT && namedTarget == GetClaimedHorse()
        Return ""
    EndIf
    string absence = KI_MCP_Gefaehrte_Native.GetAbsenceReason(namedTarget, Game.GetPlayer())
    If absence == ""
        Return ""
    EndIf
    Return namedTarget.GetDisplayName() + " " + absence + ". Nobody can see it there, so you cannot do anything with it. Do not speak of it to the player as if it stood there."
EndFunction

; The sentence is over: the eyes go back to what look_at holds (or are free again), the face is the companion's own
; again, and it stands normally again, because some of the animations for talking stay as a pose otherwise
Function ReleaseSay(Actor companion)
    StopListening()
    If _sayLookTarget
        _sayLookTarget = None
        HoldTalkLook(companion, None)
        RestoreLook(companion)
    EndIf
    If _isSayFaceSet
        _isSayFaceSet = false
        companion.ClearExpressionOverride()
    EndIf
    If _isSayPoseHeld
        _isSayPoseHeld = false
        If !_isGesturing && IsHoldingStill(companion)
            Debug.SendAnimationEvent(companion, AnimationEventDefault)
        EndIf
    EndIf
EndFunction

; Where the eyes of the companion go when nothing special holds them: to what look_at holds, else to whom it
; follows because of follow with a target, else wherever the game lets it look
Function RestoreLook(Actor companion)
    If _lookTarget
        companion.SetLookAt(_lookTarget)
    ElseIf _hasLeader && _leader
        companion.SetLookAt(_leader)
    Else
        companion.ClearLookAt()
    EndIf
EndFunction

; say: tells the game whom the companion looks at while it speaks (None = nobody in particular any more). Without
; this the game makes a character that speaks look at the player, whatever SetLookAt says. Needs the newer plugin
Function HoldTalkLook(Actor companion, ObjectReference talkTarget)
    If _nativeVersion >= NativeVersionWithTalkTarget
        KI_MCP_Gefaehrte_Native.SetTalkTarget(companion, talkTarget)
    EndIf
EndFunction

; Raised by say to someone other than the player, if the companion does not stop for it. numArg is the number of
; the sentence. For the length of the sentence the eyes are kept on whom it speaks to: the game only puts the
; player in their place once the line really starts, which is a moment after the script told it to speak.
; A companion that stands also turns its body there
Event OnSayLookRequested(string eventName, string strArg, float numArg, Form sender)
    int ownNumber = numArg as int
    Actor companion = GetCompanion()
    ObjectReference talkTarget = _sayLookTarget
    If !companion || !talkTarget || ownNumber != _sayNumber
        Return
    EndIf
    float sentenceSeconds = SayLookDefaultSeconds
    If _sayLookMs > 0
        sentenceSeconds = (_sayLookMs as float) / 1000.0 + SayEndExtraSeconds
    EndIf
    float spokenSeconds = 0.0
    While spokenSeconds < sentenceSeconds && ownNumber == _sayNumber && _sayLookTarget == talkTarget
        HoldTalkLook(companion, talkTarget)
        If !_walkTarget && !_hasLeader && !companion.IsInCombat() && companion.GetSitState() == 0 && !companion.IsOnMount()
            If companion.GetAnimationVariableFloat(SpeedVariable) < StandingSpeedLimit
                float angle = companion.GetHeadingAngle(talkTarget)
                If angle > SayTurnDegrees || angle < -SayTurnDegrees
                    companion.SetAngle(companion.GetAngleX(), companion.GetAngleY(), companion.GetAngleZ() + angle)
                    companion.SetLookAt(talkTarget)
                EndIf
            EndIf
        EndIf
        Utility.Wait(SayFaceCheckSeconds)
        spokenSeconds += SayFaceCheckSeconds
    EndWhile
EndEvent

; One of the two lines the companion can speak for say: line 2 is the second one, every other number the first
Topic Function GetSayTopic(int lineNumber)
    ; The quest of the lines starts with the game. In a save from before it existed it may not be running yet
    Quest sayQuest = Game.GetFormFromFile(SayQuestFormId, OwnPluginFile) as Quest
    If sayQuest && !sayQuest.IsRunning()
        sayQuest.Start()
    EndIf
    If lineNumber == 2
        Return Game.GetFormFromFile(SayTopicTwoFormId, OwnPluginFile) as Topic
    EndIf
    Return Game.GetFormFromFile(SayTopicOneFormId, OwnPluginFile) as Topic
EndFunction

; sheathe and draw: switches on or off that followers draw their weapons when the player draws one.
; That is a setting of the game for all followers, and the companion is the one follower there is
Function SetDrawingWithPlayer(bool shouldDraw)
    If shouldDraw
        If _drawWithPlayerUnits > 0.0
            Game.SetGameSettingFloat(DrawWithPlayerSetting, _drawWithPlayerUnits)
        Else
            Game.SetGameSettingFloat(DrawWithPlayerSetting, DrawWithPlayerUnits)
        EndIf
    Else
        ; Another mod may have set its own distance, so what was there is kept for draw
        float unitsBefore = Game.GetGameSettingFloat(DrawWithPlayerSetting)
        If unitsBefore > 0.0
            _drawWithPlayerUnits = unitsBefore
        EndIf
        Game.SetGameSettingFloat(DrawWithPlayerSetting, 0.0)
    EndIf
    _keepsWeaponAway = !shouldDraw
EndFunction

; open and close without a target: the door nearest to the companion in the cell it stands in, or None
ObjectReference Function FindNearestDoor(Actor companion)
    Cell ownCell = companion.GetParentCell()
    If !ownCell
        Return None
    EndIf
    ObjectReference nearestDoor = None
    float nearestDistance = 0.0
    int doorCount = ownCell.GetNumRefs(FormTypeDoor)
    int doorIndex = 0
    While doorIndex < doorCount
        ObjectReference candidate = ownCell.GetNthRef(doorIndex, FormTypeDoor)
        If candidate && !candidate.IsDisabled()
            float candidateDistance = candidate.GetDistance(companion)
            If !nearestDoor || candidateDistance < nearestDistance
                nearestDoor = candidate
                nearestDistance = candidateDistance
            EndIf
        EndIf
        doorIndex += 1
    EndWhile
    Return nearestDoor
EndFunction

; Returns why the companion cannot open (shouldOpen) or close this door, or "" if it can.
; doorText is the ref_id the AI named, "" if it named none and the nearest door was looked up
string Function GetDoorProblem(Actor companion, ObjectReference doorRef, string doorText, bool shouldOpen)
    If !doorRef
        If doorText == ""
            Return "There is no door in the part of the world you stand in. Walk closer to the door first, or name it by its ref_id."
        EndIf
        Return "There is nothing with the ref_id '" + doorText + "'."
    EndIf
    Form baseForm = doorRef.GetBaseObject()
    If !baseForm || baseForm.GetType() != FormTypeDoor
        Return doorRef.GetDisplayName() + " is not a door."
    EndIf
    If !companion.Is3DLoaded() || !doorRef.Is3DLoaded()
        Return "That door is not where you are."
    EndIf
    ; A door into another area is gone through, it has nothing that swings open
    If _nativeVersion >= NativeVersionWithDoors && KI_MCP_Gefaehrte_Native.GetDoorDestination(doorRef)
        Return "That door leads into another place (ref_id " + GetRefIdText(doorRef) + "). 'enter' takes you through it."
    EndIf
    float doorDistance = doorRef.GetDistance(companion)
    If doorDistance > DoorReachMeters * GameUnitsPerMeter
        Return "The door is " + ToMeters(doorDistance) + " meters away from you, too far to reach. Walk to it first: move_to with the target " + GetRefIdText(doorRef) + ". Then try again."
    EndIf
    int openState = doorRef.GetOpenState()
    bool isOpen = openState == OpenStateOpen || openState == OpenStateOpening
    If shouldOpen && isOpen
        Return "That door is open already."
    EndIf
    If !shouldOpen && !isOpen
        Return "That door is closed already."
    EndIf
    If shouldOpen && doorRef.IsLocked()
        Return "That door is locked."
    EndIf
    Return ""
EndFunction

; The ref ID of something the way the AI names it: eight hex digits
string Function GetRefIdText(ObjectReference target)
    string hexDigits = "0123456789ABCDEF"
    int idNumber = target.GetFormID()
    string idText = ""
    int bitShift = 28
    While bitShift >= 0
        idText += StringUtil.Substring(hexDigits, Math.LogicalAnd(Math.RightShift(idNumber, bitShift), 15), 1)
        bitShift -= 4
    EndWhile
    Return idText
EndFunction

; Ends a gesture that may still be running
Function StopGesture(Actor companion)
    If _isGesturing
        _isGesturing = false
        If _isSitGesture
            ; The default state would tear a sitting companion out of its seat. An animation for sitting is only
            ; ended by its own event, if the game has one
            If _gestureStopEvent != ""
                Debug.SendAnimationEvent(companion, _gestureStopEvent)
            EndIf
        Else
            Debug.SendAnimationEvent(companion, AnimationEventDefault)
        EndIf
        _isSitGesture = false
        _gestureStopEvent = ""
    EndIf
EndFunction

; gesture with stop: ends the gesture that plays, and a state like being drunk
string Function EndGesture(Actor companion)
    ; A state like being drunk is ended whenever the companion stands, also if the script does not know of one:
    ; an earlier stop may have failed in the game while the script took the state for ended
    bool isSeated = companion.GetSitState() == SitStateSeated && !companion.IsOnMount()
    If _stateStopEvent != "" || !isSeated
        ; First the animation of the game that ends the state, as its start was played, then its event as well.
        ; The default state only comes after a moment, and only if a gesture plays too: sent in the same breath
        ; it kept the state from ending
        bool wasStateOn = _stateStopEvent != ""
        _stateStopEvent = ""
        Idle stopIdle = Game.GetForm(DrunkStopIdleFormId) as Idle
        If stopIdle
            companion.PlayIdle(stopIdle)
        EndIf
        Utility.Wait(StateStopSeconds)
        Debug.SendAnimationEvent(companion, DrunkStopEvent)
        ; And the animation that stops what goes on loosely, in case the state is still on
        Utility.Wait(StateStopSeconds)
        Idle looseStopIdle = Game.GetForm(LooseStopIdleFormId) as Idle
        If !looseStopIdle || !companion.PlayIdle(looseStopIdle)
            Debug.SendAnimationEvent(companion, LooseStopEvent)
        EndIf
        If wasStateOn && !_isGesturing
            Return "You stop it and move normally again. If you still sway, say so: then the game did not end it."
        EndIf
        Utility.Wait(StateStopSeconds)
    EndIf
    If companion.GetSitState() == SitStateSeated && !companion.IsOnMount()
        ; Never the default state while sitting (see StopGesture)
        If _isGesturing && _gestureStopEvent != ""
            Debug.SendAnimationEvent(companion, _gestureStopEvent)
        EndIf
        _isGesturing = false
        _isSitGesture = false
        _gestureStopEvent = ""
        Return "You sit normally again, as far as the game lets a gesture be ended while you sit."
    EndIf
    _isGesturing = true
    _isSitGesture = false
    StopGesture(companion)
    Return "You stand normally again."
EndFunction

; Plays an animation: by its entry in the game, and if the game refuses that, by sending its event.
; Returns how it got played (GestureWayIdle or GestureWayEvent), or "" if it did not
string Function PlayGesture(Actor companion, Idle gestureIdle, string gestureEvent)
    If gestureIdle && companion.PlayIdle(gestureIdle)
        Return GestureWayIdle
    EndIf
    If gestureEvent != ""
        Debug.SendAnimationEvent(companion, gestureEvent)
        Return GestureWayEvent
    EndIf
    Return ""
EndFunction

; equip on a drink or on food: the companion plays the animation for it, standing or on a chair, unless it is
; fighting, walking somewhere or riding. Drinks and potions are told by the sound of using them, poisons get none
Function PlayUseAnimation(Actor companion, Potion usedItem)
    If !usedItem || usedItem.IsPoison() || companion.IsInCombat() || companion.IsOnMount() || _walkTarget
        Return
    EndIf
    bool isSeated = companion.GetSitState() == SitStateSeated
    SoundDescriptor useSound = usedItem.GetUseSound()
    bool isDrink = useSound && useSound.GetFormID() == DrinkSoundFormId
    If !isDrink && !usedItem.IsFood()
        Return
    EndIf
    int useIdleId = IdleEatFormId
    string useEvent = IdleEatEvent
    string useStopEvent = ""
    If isDrink && isSeated
        useIdleId = ChairDrinkFormId
        useEvent = ChairDrinkEvent
    ElseIf isDrink && usedItem.IsFood()
        useIdleId = IdleDrinkFormId
        useEvent = IdleDrinkEvent
    ElseIf isDrink
        useIdleId = IdleDrinkPotionFormId
        useEvent = IdleDrinkPotionEvent
    ElseIf isSeated
        useIdleId = ChairEatFormId
        useEvent = ChairEatEvent
        useStopEvent = ChairEatStopEvent
    EndIf
    If PlayGesture(companion, Game.GetForm(useIdleId) as Idle, useEvent) != ""
        _isGesturing = true
        _isSitGesture = isSeated
        _gestureStopEvent = useStopEvent
    EndIf
EndFunction

; Returns why the companion cannot attack the target (isAttack), walk to it or look at it, or "" if it can.
; The target of an attack has to be a character, a walk and a look can also go to a thing in the world
string Function GetTargetProblem(Actor companion, ObjectReference target, string targetText, bool isAttack)
    If !target
        Return "There is nothing with the ref_id '" + targetText + "'. Take the ref_id from 'Nearby' in STATE."
    EndIf
    If target == companion
        Return "That is you yourself."
    EndIf
    Actor targetActor = target as Actor
    If isAttack && !targetActor
        Return target.GetDisplayName() + " is not a character."
    EndIf
    If isAttack && targetActor == Game.GetPlayer()
        Return "That is the player. You do not attack the player."
    EndIf
    If !IsInReach(target)
        Return target.GetDisplayName() + " is too far away."
    EndIf
    If isAttack && targetActor.IsDead()
        Return target.GetDisplayName() + " is already dead."
    EndIf
    Return ""
EndFunction

; --------------------------------------------------------------------- leader
; follow with a target: the companion follows another character than the player, until the next command that
; sends it somewhere else. Like sitting, this takes a package of the game: this mod has a quest
; (KI_MCP_Gefaehrte_LeadQuest) with two aliases. Whoever is put into "Walker" gets a package that follows
; whoever is in "Leader". Emptying the aliases ends it, and the companion follows the player or waits as before

Quest Function GetLeadQuest()
    If !_leadQuest
        _leadQuest = Game.GetFormFromFile(LeadQuestFormId, OwnPluginFile) as Quest
    EndIf
    ; The quest starts with the game. In a save from before it existed it may not be running yet
    If _leadQuest && !_leadQuest.IsRunning()
        _leadQuest.Start()
    EndIf
    Return _leadQuest
EndFunction

; One of the two aliases of that quest (LeadAliasWalker or LeadAliasLeader), or None if the quest is missing
ReferenceAlias Function GetLeadAlias(int aliasId)
    Quest leadQuest = GetLeadQuest()
    If !leadQuest
        Return None
    EndIf
    Return leadQuest.GetAlias(aliasId) as ReferenceAlias
EndFunction

; Returns why the companion cannot follow the target, or "" if it can
string Function GetLeaderProblem(ObjectReference target)
    Actor leader = target as Actor
    If !leader
        Return target.GetDisplayName() + " is not a character. You can only follow characters."
    EndIf
    If leader.IsDead()
        Return target.GetDisplayName() + " is dead."
    EndIf
    If !GetLeadAlias(LeadAliasWalker) || !GetLeadAlias(LeadAliasLeader)
        Return "The game mod is missing its quest for following someone. The mod has to be built and installed again."
    EndIf
    Return ""
EndFunction

; Only call this after the command was checked
string Function StartFollowingLeader(Actor companion, Actor leader)
    GetLeadAlias(LeadAliasLeader).ForceRefTo(leader)
    GetLeadAlias(LeadAliasWalker).ForceRefTo(companion)
    ; Without this the companion only notices its new package when the game next rethinks what it does
    companion.EvaluatePackage()
    _leader = leader
    _hasLeader = true
    ; The companion keeps its eyes on whom it follows, unless look_at holds them or a sentence does at the moment
    If !_sayLookTarget
        RestoreLook(companion)
    EndIf
    Return "You follow " + leader.GetDisplayName() + " now, wherever that character goes, and keep your eyes on them. 'follow' without a target brings you back to the player."
EndFunction

; Empties the aliases of that quest. Whoever was the walker loses the package
Function StopFollowingLeader()
    If !_hasLeader
        Return
    EndIf
    _hasLeader = false
    _leader = None
    ReferenceAlias walkerAlias = GetLeadAlias(LeadAliasWalker)
    ReferenceAlias leaderAlias = GetLeadAlias(LeadAliasLeader)
    If !walkerAlias || !leaderAlias
        Return
    EndIf
    Actor walker = walkerAlias.GetActorReference()
    walkerAlias.Clear()
    leaderAlias.Clear()
    If walker
        walker.EvaluatePackage()
        ; The eyes are free again, or back on what look_at holds. A sentence that is being spoken ends its look itself
        If !_sayLookTarget
            RestoreLook(walker)
        EndIf
    EndIf
EndFunction

; ---------------------------------------------------------------------- enter
; enter: the companion walks to a door that leads into another area (a building, a cave, out of town) and goes
; through it on its own. It waits on the other side. The player stays where they are, so the game does not load
; what is behind the door: the companion is there, but only the SKSE plugin can tell what the game keeps of that place.
; A script cannot make a character use a door, so the plugin tells where the door leads and the script puts the companion there

; Returns why the companion cannot go through the target, or "" if it can
string Function GetEnterProblem(ObjectReference doorRef)
    Form baseForm = doorRef.GetBaseObject()
    If !baseForm || baseForm.GetType() != FormTypeDoor
        Return doorRef.GetDisplayName() + " is not a door. Take the ref_id from 'Doors' in STATE."
    EndIf
    If _nativeVersion < NativeVersionWithDoors
        Return "Going through doors needs the newest plugin of the game mod (KI_MCP_Gefaehrte.dll, interface version 7)."
    EndIf
    If doorRef.IsLocked()
        Return "That door is locked."
    EndIf
    If !KI_MCP_Gefaehrte_Native.GetDoorDestination(doorRef)
        Return "That door does not lead into another area. Take the ref_id from 'Doors' in STATE."
    EndIf
    Return ""
EndFunction

; Sends the companion to the door. Only call this after the command was checked
string Function StartEntering(Actor companion, ObjectReference doorRef)
    ; Waiting comes first, as for move_to: the companion is to stay on the other side
    SetWaiting(companion, true)
    _isEnterWalk = true
    _walkTarget = doorRef
    StartWalk()
    Return "You walk to the door and go through it. Your next STATE tells you where you are then. You wait there until 'follow'."
EndFunction

; Called when the walk to the door is over: puts the companion where someone stands who has gone through that door
Function FinishEntering(Actor companion, ObjectReference doorRef)
    ObjectReference destination = KI_MCP_Gefaehrte_Native.GetDoorDestination(doorRef)
    float[] arrival = KI_MCP_Gefaehrte_Native.GetDoorArrival(doorRef)
    If !destination || arrival.Length < 4
        AddFailReport("You could not go through the door: the game does not tell where it leads.")
        Return
    EndIf
    ; The plugin gives the place of arrival as seen from the door on the other side, and the direction faced there
    companion.MoveTo(destination, arrival[0], arrival[1], arrival[2], false)
    companion.SetAngle(0.0, 0.0, arrival[3])
    _entryDoor = doorRef
    string placeName = ""
    Cell destinationCell = destination.GetParentCell()
    If destinationCell
        placeName = destinationCell.GetName()
    EndIf
    If placeName == ""
        placeName = "the other side"
    Else
        placeName = "'" + placeName + "'"
    EndIf
    AddReport("You went through the door and wait in " + placeName + ". The player is not there, so you only see what the game still knows of the place: ask STATE with around 'you'. 'follow' brings you back out to the player.")
EndFunction

; follow: a companion that went through a door on its own comes back out of that door, if the player is still near it.
; Otherwise it finds its way like every follower of the game
Function ReturnThroughDoor(Actor companion)
    ObjectReference doorRef = _entryDoor
    _entryDoor = None
    If doorRef && !companion.Is3DLoaded() && doorRef.Is3DLoaded()
        companion.MoveTo(doorRef)
    EndIf
EndFunction

; ------------------------------------------------------------------ make room
; make_room: the companion steps a few meters away from the player or to the side, because it stands in the way.
; Whether it waits or follows (the player or someone else) stays as it is. The walk leads to a marker nobody sees,
; which this mod puts where the companion should go. It runs like the walk of move_to (see StartWalk)

; The marker the companion walks to. It is made once and kept
ObjectReference Function GetRoomMarker(Actor companion)
    If !_roomMarker
        Form markerBase = Game.GetForm(XMarkerFormId)
        If markerBase
            _roomMarker = companion.PlaceAtMe(markerBase)
        EndIf
    EndIf
    Return _roomMarker
EndFunction

; Sends the companion out of the way. Only call this after the command was checked
string Function StartMakingRoom(Actor companion, ObjectReference roomMarker, int directionCode, int meters, string directionName)
    ; A loot that gets cut short had made the companion wait, although it was following the player
    bool followAgain = TakeFollowAgain()
    ; As for every command that makes the companion walk: the walk before ends, and the companion gets up
    EndWalk()
    StandUp()
    StopGesture(companion)
    ; The game pulls a companion that follows back to its place while it walks: in a test it only turned on the spot.
    ; So it waits for the walk and for a while after it, and follows again then (see EndRoomHold)
    If followAgain || !IsWaiting(companion)
        SetWaiting(companion, true)
        _isRoomHold = true
    EndIf

    ; The direction away from the player as a step of the length 1 (x grows to the east, y to the north)
    Actor player = Game.GetPlayer()
    float awayX = companion.GetPositionX() - player.GetPositionX()
    float awayY = companion.GetPositionY() - player.GetPositionY()
    float apart = Math.sqrt(awayX * awayX + awayY * awayY)
    If apart < 1.0
        ; Both stand on the same spot. Then away is where the player faces
        awayX = Math.sin(player.GetAngleZ())
        awayY = Math.cos(player.GetAngleZ())
    Else
        awayX = awayX / apart
        awayY = awayY / apart
    EndIf
    float stepX = awayX
    float stepY = awayY
    If directionCode == RoomDirectionRight
        ; A quarter turn to the right of that direction: to the right for the player who looks at the companion
        stepX = awayY
        stepY = 0.0 - awayX
    ElseIf directionCode == RoomDirectionLeft
        stepX = 0.0 - awayY
        stepY = awayX
    EndIf
    If meters < 1 || meters > RoomHighestMeters
        meters = RoomDefaultMeters
    EndIf
    _roomStepX = stepX
    _roomStepY = stepY
    _roomUnits = meters * GameUnitsPerMeter
    _roomTryCount = 0
    StartMarkerWalk(companion, roomMarker, stepX, stepY, _roomUnits)
    string afterText = " If the way is blocked you try another side yourself, and your next STATE tells you. Apart from that you wait or follow as before."
    If directionCode == RoomDirectionLeft || directionCode == RoomDirectionRight
        Return "You set off to step about " + meters + " meters to the " + directionName + ", as the player sees it." + afterText
    EndIf
    Return "You set off to step back about " + meters + " meters, away from the player." + afterText
EndFunction

; make_room: the way was blocked. Sends the companion another way and returns true, or returns false if it has tried
; every other direction it tries on its own
bool Function TryOtherRoomDirection(Actor companion, ObjectReference roomMarker)
    If _roomTryCount >= RoomOtherTries
        Return false
    EndIf
    _roomTryCount += 1
    float turnedX = 0.0 - _roomStepX
    float turnedY = 0.0 - _roomStepY
    If _roomTryCount == 1
        ; A quarter turn to the left of where it was sent. The try after that is the opposite of this one
        turnedX = 0.0 - _roomStepY
        turnedY = _roomStepX
    EndIf
    _roomStepX = turnedX
    _roomStepY = turnedY
    ; What is still running of the try before finds a new number and stays silent
    _walkNumber += 1
    StartMarkerWalk(companion, roomMarker, _roomStepX, _roomStepY, _roomUnits)
    Return true
EndFunction

; make_room: a companion that only waits because of it follows the player again, after standing at the new spot
; for a while if stayFirst. A newer command that came in the meantime has the last word
Function EndRoomHold(Actor companion, int ownWalkNumber, bool stayFirst)
    If !_isRoomHold
        Return
    EndIf
    If stayFirst
        Utility.Wait(RoomHoldSeconds)
    EndIf
    If ownWalkNumber != _walkNumber || !_isRoomHold
        Return
    EndIf
    _isRoomHold = false
    SetWaiting(companion, false)
EndFunction

; Puts the marker stepUnits away from the companion, in the direction of the step (stepX to the east, stepY to the
; north, together of the length 1), and starts the walk to it
Function StartMarkerWalk(Actor companion, ObjectReference roomMarker, float stepX, float stepY, float stepUnits)
    _roomStartX = companion.GetPositionX()
    _roomStartY = companion.GetPositionY()
    roomMarker.MoveTo(companion, stepX * stepUnits, stepY * stepUnits, 0.0, false)
    ; The marker now is at the height of the companion. Where the ground is not level it hangs in the air there or
    ; sticks in the ground, and the game may find no way to it. So it is put onto the ground, if the plugin can tell where that is
    If _nativeVersion >= NativeVersionWithLook
        float markerX = roomMarker.GetPositionX()
        float markerY = roomMarker.GetPositionY()
        float groundHeight = KI_MCP_Gefaehrte_Native.GetGroundHeight(companion, markerX, markerY)
        If groundHeight > GroundHeightLowest
            roomMarker.SetPosition(markerX, markerY, groundHeight)
        EndIf
    EndIf
    _isRoomWalk = true
    _walkTarget = roomMarker
    StartWalk()
EndFunction

; ----------------------------------------------------------------------- move
; move: the companion walks a number of meters in a direction and waits there, like move_to without a target.
; It walks to the same marker make_room uses. Only call this after the command was checked.
; degrees: the direction, counted clockwise from north, or from where the companion faces if isFromFacing
string Function StartMoving(Actor companion, ObjectReference roomMarker, int degrees, bool isFromFacing, int meters, string directionWords)
    ; As for move_to: what the command before started ends, and the companion stays where the walk takes it
    TakeFollowAgain()
    EndWalk()
    StopFleeing()
    StopFollowingLeader()
    StandUp()
    StopGesture(companion)
    SetWaiting(companion, true)
    float heading = degrees
    If isFromFacing
        heading = heading + companion.GetAngleZ()
    EndIf
    If meters < 1 || meters > MoveHighestMeters
        meters = MoveDefaultMeters
    EndIf
    _isMoveWalk = true
    _moveWantedUnits = meters * GameUnitsPerMeter
    StartMarkerWalk(companion, roomMarker, Math.sin(heading), Math.cos(heading), _moveWantedUnits)
    Return "You walk about " + meters + " meters " + directionWords + " and wait there. Your next STATE tells you if you did not get that far. 'follow' brings you back to the player."
EndFunction

; ----------------------------------------------------------------------- face
; face: the companion turns its whole body to a target or to a point of the compass. Unlike look_at the target may be
; far away, because only the direction to it counts

; Whether the direction from the companion to the target means something: both are outdoors, or both in the same room.
; The game does not tell the place of a target outdoors that is not loaded any better than this
bool Function IsInSameArea(Actor companion, ObjectReference target)
    Cell ownCell = companion.GetParentCell()
    Cell targetCell = target.GetParentCell()
    If ownCell && ownCell.IsInterior()
        Return targetCell == ownCell
    EndIf
    Return !targetCell || !targetCell.IsInterior()
EndFunction

; Only call this after the command was checked. No target = the direction of the compass in degrees
string Function DoFace(Actor companion, ObjectReference target, int degrees, string directionWords)
    float heading = degrees
    If target
        heading = companion.GetAngleZ() + companion.GetHeadingAngle(target)
    EndIf
    ; This only comes back when the companion has turned
    string turnNote = ""
    If !TurnTo(companion, heading)
        turnNote = " The game did not play the turn, so you were turned at once."
    EndIf
    If target
        Return "You have turned to face " + target.GetDisplayName() + "." + turnNote
    EndIf
    Return "You have turned to face " + directionWords + "." + turnNote
EndFunction

ReferenceAlias Function GetTurnAlias(int aliasId)
    If !_turnQuest
        _turnQuest = Game.GetFormFromFile(TurnQuestFormId, OwnPluginFile) as Quest
    EndIf
    If !_turnQuest
        Return None
    EndIf
    If !_turnQuest.IsRunning()
        _turnQuest.Start()
    EndIf
    Return _turnQuest.GetAlias(aliasId) as ReferenceAlias
EndFunction

; How many degrees the companion still has to turn to face this heading, from -180 (to the left) to 180 (to the right)
float Function GetTurnLeft(Actor companion, float heading)
    float turnLeft = heading - companion.GetAngleZ()
    While turnLeft > 180.0
        turnLeft -= 360.0
    EndWhile
    While turnLeft < -180.0
        turnLeft += 360.0
    EndWhile
    Return turnLeft
EndFunction

; Turns the companion to a heading (degrees, clockwise from north) and only comes back when it faces there.
; With the turn animation of the game where that works (see XMarkerHeadingFormId): returns true then, also for a
; turn so small that nobody sees a jump. Returns false if the companion had to be turned at once: in the saddle,
; with a plugin of the mod that has no turn quest, or when the game did not play the turn
bool Function TurnTo(Actor companion, float heading)
    float turnLeft = GetTurnLeft(companion, heading)
    If turnLeft <= TurnSmallDegrees && turnLeft >= -TurnSmallDegrees
        companion.SetAngle(companion.GetAngleX(), companion.GetAngleY(), heading)
        Return true
    EndIf
    ReferenceAlias turnerAlias = GetTurnAlias(TurnAliasTurner)
    ReferenceAlias headingAlias = GetTurnAlias(TurnAliasHeading)
    If !_turnMarker
        Form markerBase = Game.GetForm(XMarkerHeadingFormId)
        If markerBase
            _turnMarker = companion.PlaceAtMe(markerBase)
        EndIf
    EndIf
    ; The travel package of the turn quest has no "ride": it would take a rider off its horse
    If !turnerAlias || !headingAlias || !_turnMarker || companion.IsOnMount() || IsRideWanted()
        companion.SetAngle(companion.GetAngleX(), companion.GetAngleY(), heading)
        Return false
    EndIf
    _turnMarker.MoveTo(companion)
    _turnMarker.SetAngle(0.0, 0.0, heading)
    headingAlias.ForceRefTo(_turnMarker)
    turnerAlias.ForceRefTo(companion)
    companion.EvaluatePackage()
    _isTurning = true
    float startLeft = Math.abs(turnLeft)
    float waitedSeconds = 0.0
    bool isDone = false
    bool isGivenUp = false
    While !isDone && !isGivenUp
        Utility.Wait(TurnCheckSeconds)
        waitedSeconds += TurnCheckSeconds
        float nowLeft = Math.abs(GetTurnLeft(companion, heading))
        If nowLeft <= TurnDoneDegrees
            isDone = true
        ElseIf waitedSeconds >= TurnLongestSeconds
            isGivenUp = true
        ElseIf waitedSeconds >= TurnStartSeconds && startLeft - nowLeft < TurnProgressDegrees
            isGivenUp = true
        EndIf
    EndWhile
    turnerAlias.Clear()
    companion.EvaluatePackage()
    _isTurning = false
    If isGivenUp
        companion.SetAngle(companion.GetAngleX(), companion.GetAngleY(), heading)
        Return false
    EndIf
    Return true
EndFunction

; -------------------------------------------------------------------- pick up
; pick_up: the companion walks to a thing that lies around and takes it. The walk is the one of loot, with its watch:
; a companion that does not get going takes the thing from where it stands, and afterwards it follows or waits as before

; Whether this is a thing someone can pick up and carry
bool Function IsLooseItem(ObjectReference target)
    Form baseForm = target.GetBaseObject()
    If !baseForm
        Return false
    EndIf
    int kindOfThing = baseForm.GetType()
    If kindOfThing == FormTypeWeapon || kindOfThing == FormTypeArmor || kindOfThing == FormTypeAmmo || kindOfThing == FormTypePotion || kindOfThing == FormTypeLight
        Return true
    EndIf
    Return kindOfThing == FormTypeScroll || kindOfThing == FormTypeBook || kindOfThing == FormTypeIngredient || kindOfThing == FormTypeMisc || kindOfThing == FormTypeKey || kindOfThing == FormTypeSoulGem
EndFunction

; Returns why the companion cannot pick the target up, or "" if it can. Not for arrows that were shot
string Function GetPickUpProblem(Actor companion, ObjectReference target, string targetText)
    If !target
        Return "There is nothing with the ref_id '" + targetText + "'. Take the ref_id of an item from 'Things' in STATE (argument 'things')."
    EndIf
    If target as Actor
        Return target.GetDisplayName() + " is a character, not a thing to pick up."
    EndIf
    If IsContainer(target)
        Return target.GetDisplayName() + " is a container. Use 'loot' to take what is in it."
    EndIf
    If !IsLooseItem(target)
        Return target.GetDisplayName() + " is nothing you can pick up."
    EndIf
    If target.IsDisabled() || !IsInReach(target)
        Return target.GetDisplayName() + " is not there any more, or too far away."
    EndIf
    Return ""
EndFunction

; Sends the companion to the thing. Only call this after the command was checked.
; arrowName: not empty = the thing is an arrow that was shot, with the halves of its ID
string Function StartPickUp(Actor companion, ObjectReference itemRef, string arrowName, int arrowHigh, int arrowLow)
    ; A loot that gets cut short had made the companion wait, although it was following the player
    bool followAgain = TakeFollowAgain()
    EndWalk()
    StopFleeing()
    StopFollowingLeader()
    StandUp()
    StopGesture(companion)
    If !itemRef
        ; An arrow the script cannot get hold of as a thing to walk to. The companion takes it from where it stands
        If followAgain
            SetWaiting(companion, false)
        EndIf
        If KI_MCP_Gefaehrte_Native.TakeRestingArrow(companion, arrowHigh, arrowLow) == ""
            Return "You took nothing: the arrow is not there any more."
        EndIf
        Return "You pick up " + arrowName + " from where you stand."
    EndIf
    string itemName = arrowName
    _pickUpHigh = 0
    _pickUpLow = 0
    If arrowName != ""
        _pickUpHigh = arrowHigh
        _pickUpLow = arrowLow
    Else
        itemName = itemRef.GetDisplayName()
    EndIf
    ; Afterwards the companion does again what it did before: follow the player or wait
    _followAfterLoot = followAgain || !IsWaiting(companion)
    SetWaiting(companion, true)
    _isLootWalk = true
    _isPickUp = true
    _lootItem = None
    _walkTarget = itemRef
    StartWalk()
    Return "You walk to " + itemName + " to pick it up. Your next STATE tells you whether you got it."
EndFunction

; Called when the walk to the thing is over (see FinishLoot)
Function FinishPickUp(Actor companion, ObjectReference itemRef)
    ; The companion bends down for the thing, if it stands next to it. It gets the thing either way
    If itemRef && !itemRef.IsDisabled() && CanPlayTaskAnimation(companion) && companion.GetDistance(itemRef) <= LootAnimationUnits
        If PlayGesture(companion, Game.GetForm(PickUpIdleFormId) as Idle, PickUpEvent) != ""
            Utility.Wait(PickUpSeconds)
        EndIf
    EndIf
    If _pickUpHigh != 0 || _pickUpLow != 0
        string arrowName = KI_MCP_Gefaehrte_Native.TakeRestingArrow(companion, _pickUpHigh, _pickUpLow)
        _pickUpHigh = 0
        _pickUpLow = 0
        If arrowName == ""
            AddFailReport("You took nothing: the arrow was not there any more.")
        Else
            AddReport("You picked up " + arrowName + ".")
        EndIf
        Return
    EndIf
    If !itemRef || itemRef.IsDisabled()
        AddFailReport("You took nothing: the thing was not there any more.")
        Return
    EndIf
    string itemName = itemRef.GetDisplayName()
    ; Given a thing of the world instead of a kind of item, the game moves that very thing into the inventory.
    ; The "true" keeps it from showing a message
    companion.AddItem(itemRef, 1, true)
    AddReport("You picked up " + itemName + ".")
EndFunction

; pick_up with several things the AI named (see ValuesPerPickUp). What cannot be picked up is left out and told.
; Returns the text for the AI, _isPickListOk tells whether the companion set off
string Function StartPickUpNamed(Actor companion, int[] pickListValues)
    _isPickListOk = false
    ObjectReference[] namedItems = new ObjectReference[30]
    int namedCount = 0
    int refusedCount = 0
    string firstProblem = ""
    string namedProblem = ""
    ObjectReference namedItem
    int valuePlace = 0
    While valuePlace + 1 < pickListValues.Length && namedCount < PickUpMaxItems
        namedItem = GetFormFromHalves(pickListValues[valuePlace], pickListValues[valuePlace + 1]) as ObjectReference
        If namedItem
            namedProblem = GetPickUpProblem(companion, namedItem, "")
        Else
            namedProblem = "Number " + (valuePlace / ValuesPerPickUp + 1) + " of your list is no thing the game has here. Take the ref_ids from 'Things' in STATE."
        EndIf
        If namedProblem == ""
            namedItems[namedCount] = namedItem
            namedCount += 1
        Else
            refusedCount += 1
            If firstProblem == ""
                firstProblem = namedProblem
            EndIf
        EndIf
        valuePlace += ValuesPerPickUp
    EndWhile
    If namedCount == 0
        Return "You took nothing. " + firstProblem
    EndIf
    string leftOutNote = ""
    If refusedCount == 1
        leftOutNote = " One of your list you leave out: " + firstProblem
    ElseIf refusedCount > 1
        leftOutNote = " " + refusedCount + " of your list you leave out. The first of them: " + firstProblem
    EndIf
    Return StartPickUpList(companion, namedItems, leftOutNote)
EndFunction

; pick_up with 'all': everything loose within radiusMeters around the center (nothing = around the companion) that
; is free to take, of the kind filterName ("" = everything). The plugin finds the things (see FindLooseItems there).
; Returns the text for the AI, _isPickListOk tells whether the companion set off
string Function StartCollecting(Actor companion, ObjectReference center, string centerText, int radiusMeters, string filterName)
    _isPickListOk = false
    If _nativeVersion < NativeVersionWithCollecting
        Return "Picking up everything around needs the newest plugin of the game mod (KI_MCP_Gefaehrte.dll, interface version 23). Name the things one by one instead."
    EndIf
    If centerText != "" && !center
        Return "There is nothing with the ref_id '" + centerText + "'. Leave the target out to pick up what lies around you."
    EndIf
    string aroundText = "around you"
    If center
        If center.IsDisabled() || !center.Is3DLoaded()
            Return center.GetDisplayName() + " is not there any more, or too far away."
        EndIf
        aroundText = "around " + center.GetDisplayName()
    EndIf
    string kindText = ""
    If filterName == PICK_FILTER_NO_CLUTTER
        kindText = " that is no clutter"
    ElseIf filterName != ""
        kindText = " of the kind '" + filterName + "'"
    EndIf
    ObjectReference[] foundItems = KI_MCP_Gefaehrte_Native.FindLooseItems(companion, center, radiusMeters, filterName, PickUpMaxItems)
    int[] leftOutNumbers = KI_MCP_Gefaehrte_Native.GetLooseItemNumbers()
    int ownedCount = 0
    int moreCount = 0
    If leftOutNumbers.Length >= 2
        ownedCount = leftOutNumbers[0]
        moreCount = leftOutNumbers[1]
    EndIf
    If ownedCount < 0
        Return "The game cannot be searched for loose things here. Name the things one by one instead."
    EndIf
    string leftOutNote = ""
    If ownedCount == 1
        leftOutNote = " One thing there belongs to someone, you leave it."
    ElseIf ownedCount > 1
        leftOutNote = " " + ownedCount + " things there belong to someone, you leave them."
    EndIf
    If foundItems.Length == 0
        Return "You took nothing: there is nothing loose" + kindText + " within " + radiusMeters + " meters " + aroundText + " that is free to take." + leftOutNote
    EndIf
    If moreCount > 0
        leftOutNote = leftOutNote + " There are " + moreCount + " more things than you take in one go: send the command again afterwards."
    EndIf
    Return StartPickUpList(companion, foundItems, leftOutNote)
EndFunction

; Sets the companion off to pick up every thing of the list, the nearest first. note: what is added to the answer.
; Returns the text for the AI, _isPickListOk tells whether the companion set off
string Function StartPickUpList(Actor companion, ObjectReference[] listedItems, string note)
    bool followAgain = TakeFollowAgain()
    ; This also ends a list that is still being picked up, and tells what it got
    EndWalk()
    StopFleeing()
    StopFollowingLeader()
    StandUp()
    StopGesture(companion)
    _isPickListOk = false
    _pickItems = listedItems
    _pickTakenCount = 0
    _pickMissedCount = 0
    _pickKindCount = 0
    _pickNames = new string[12]
    _pickNameCounts = new int[12]
    int wantedCount = 0
    int listPlace = 0
    While listPlace < listedItems.Length
        If listedItems[listPlace]
            wantedCount += 1
        EndIf
        listPlace += 1
    EndWhile
    ObjectReference firstItem = GetNearestPickItem(companion)
    If !firstItem
        If followAgain
            SetWaiting(companion, false)
        EndIf
        Return "You took nothing: none of these things is there any more." + note
    EndIf
    _isPickList = true
    _pickUpHigh = 0
    _pickUpLow = 0
    _followAfterLoot = followAgain || !IsWaiting(companion)
    SetWaiting(companion, true)
    _isLootWalk = true
    _isPickUp = true
    _lootItem = None
    _walkTarget = firstItem
    StartWalk()
    _isPickListOk = true
    If wantedCount == 1
        Return "You walk to " + firstItem.GetDisplayName() + " to pick it up. Your next STATE tells you whether you got it." + note
    EndIf
    Return "You set off to pick up " + wantedCount + " things, the nearest first: " + firstItem.GetDisplayName() + ". Your next STATE tells you what you got." + note
EndFunction

; The thing of the list that lies nearest to the companion, or None if nothing is left. What is gone in the
; meantime (someone else took it) is struck off the list and counted
ObjectReference Function GetNearestPickItem(Actor companion)
    ObjectReference nearestItem
    ObjectReference listedItem
    float nearestUnits = 0.0
    float listedUnits = 0.0
    int listPlace = 0
    While listPlace < _pickItems.Length
        listedItem = _pickItems[listPlace]
        If listedItem
            If listedItem.IsDisabled() || !listedItem.Is3DLoaded()
                _pickItems[listPlace] = None
                _pickMissedCount += 1
            Else
                listedUnits = companion.GetDistance(listedItem)
                If !nearestItem || listedUnits < nearestUnits
                    nearestItem = listedItem
                    nearestUnits = listedUnits
                EndIf
            EndIf
        EndIf
        listPlace += 1
    EndWhile
    Return nearestItem
EndFunction

; Called when a walk to a thing of the list is over (see FinishLoot). The companion bends down once and takes that
; thing and every other one of the list that lies within PickUpReachUnits of it. Then it walks on to the nearest of
; the rest, or tells what it got. As with a single thing, how close it got is not checked for the thing it walked to
Function FinishPickUpList(Actor companion, ObjectReference pileItem, int ownWalkNumber)
    If pileItem && !pileItem.IsDisabled() && CanPlayTaskAnimation(companion) && companion.GetDistance(pileItem) <= LootAnimationUnits
        If PlayGesture(companion, Game.GetForm(PickUpIdleFormId) as Idle, PickUpEvent) != ""
            Utility.Wait(PickUpSeconds)
        EndIf
    EndIf
    If ownWalkNumber != _walkNumber || !_isPickList
        ; A newer command has taken over while the companion bent down. It has told what was picked up so far
        Return
    EndIf
    ObjectReference listedItem
    bool isInPile = false
    int listPlace = 0
    While listPlace < _pickItems.Length
        listedItem = _pickItems[listPlace]
        If listedItem
            isInPile = listedItem == pileItem
            If !isInPile && pileItem && !listedItem.IsDisabled() && listedItem.Is3DLoaded()
                isInPile = listedItem.GetDistance(pileItem) <= PickUpReachUnits
            EndIf
            If isInPile
                _pickItems[listPlace] = None
                TakeListedItem(companion, listedItem)
            EndIf
        EndIf
        listPlace += 1
    EndWhile
    If ownWalkNumber != _walkNumber || !_isPickList
        Return
    EndIf
    ObjectReference nextItem = GetNearestPickItem(companion)
    If nextItem
        _isLootWalk = true
        _isPickUp = true
        _lootItem = None
        _walkTarget = nextItem
        StartWalk()
        Return
    EndIf
    ReportPickList(false)
    If _followAfterLoot
        SetWaiting(companion, false)
    EndIf
    _isLooting = false
EndFunction

; Moves one thing of the list into the inventory of the companion and keeps its name for the answer
Function TakeListedItem(Actor companion, ObjectReference listedItem)
    If listedItem.IsDisabled() || !listedItem.Is3DLoaded()
        _pickMissedCount += 1
        Return
    EndIf
    string itemName = listedItem.GetDisplayName()
    ; See FinishPickUp for what AddItem does with a thing of the world
    companion.AddItem(listedItem, 1, true)
    _pickTakenCount += 1
    int kindPlace = 0
    While kindPlace < _pickKindCount
        If _pickNames[kindPlace] == itemName
            _pickNameCounts[kindPlace] = _pickNameCounts[kindPlace] + 1
            Return
        EndIf
        kindPlace += 1
    EndWhile
    If _pickKindCount < _pickNames.Length
        _pickNames[_pickKindCount] = itemName
        _pickNameCounts[_pickKindCount] = 1
        _pickKindCount += 1
    EndIf
EndFunction

; Ends a pick_up with several things and tells the AI with its next state what became of it. wasCut: a newer
; command came before the companion was done
Function ReportPickList(bool wasCut)
    If !_isPickList
        Return
    EndIf
    _isPickList = false
    int leftCount = 0
    int listPlace = 0
    While listPlace < _pickItems.Length
        If _pickItems[listPlace]
            leftCount += 1
            _pickItems[listPlace] = None
        EndIf
        listPlace += 1
    EndWhile
    If wasCut && _pickTakenCount == 0 && _pickMissedCount == 0
        ; Nothing happened yet. A single pick_up that is cut short says nothing either
        Return
    EndIf
    string doneText = ""
    int namedTotal = 0
    int kindPlace = 0
    While kindPlace < _pickKindCount
        If _pickNameCounts[kindPlace] > 1
            doneText = AddToList(doneText, _pickNameCounts[kindPlace] + " " + _pickNames[kindPlace])
        Else
            doneText = AddToList(doneText, _pickNames[kindPlace])
        EndIf
        namedTotal += _pickNameCounts[kindPlace]
        kindPlace += 1
    EndWhile
    If _pickTakenCount > namedTotal
        doneText = doneText + " and " + (_pickTakenCount - namedTotal) + " more things"
    EndIf
    string listText = "You took nothing."
    If _pickTakenCount == 1
        listText = "You picked up " + doneText + "."
    ElseIf _pickTakenCount > 1
        listText = "You picked up " + _pickTakenCount + " things: " + doneText + "."
    EndIf
    If _pickMissedCount == 1
        listText = listText + " One thing was not there any more."
    ElseIf _pickMissedCount > 1
        listText = listText + " " + _pickMissedCount + " things were not there any more."
    EndIf
    If wasCut && leftCount > 0
        listText = listText + " " + leftCount + " you left where they lie, because your next command came first."
    EndIf
    If _pickTakenCount > 0 || wasCut
        AddReport(listText)
    Else
        AddFailReport(listText)
    EndIf
EndFunction

; ----------------------------------------------------------------------- loot
; loot: the companion walks to a dead character or to a container (a chest, a barrel ...) and takes what is in it:
; one kind of item or everything. The walk takes time, so the command only starts it.
; What came of it goes out with the next state (_report)

; How the texts for the AI call what is looted: "the body of Bandit" or "Chest"
string Function GetLootName(ObjectReference target)
    If target as Actor
        Return "the body of " + target.GetDisplayName()
    EndIf
    Return target.GetDisplayName()
EndFunction

; Returns why the companion cannot loot the target, or "" if it can.
; isItemNamed: the command names one item (None = it named something that is no item), otherwise everything is meant
string Function GetLootProblem(ObjectReference target, Form item, bool isItemNamed)
    Actor targetActor = target as Actor
    If targetActor
        If !targetActor.IsDead()
            Return target.GetDisplayName() + " is alive. You can only loot the dead and containers."
        EndIf
    ElseIf !IsContainer(target)
        Return target.GetDisplayName() + " is neither a dead character nor a container."
    ElseIf target.IsLocked()
        Return target.GetDisplayName() + " is locked."
    EndIf
    If isItemNamed
        If !item || (item as ObjectReference)
            Return "The ID in 'detail' is not an item. Take it from the list STATE gives you for this body or container (argument 'corpse')."
        EndIf
        If target.GetItemCount(item) <= 0
            Return "There is no " + item.GetName() + " in " + GetLootName(target) + "."
        EndIf
    ElseIf targetActor && target.GetNumItems() == 0
        ; Only asked for bodies: the game may not have filled a container nobody has opened yet
        Return "The body of " + target.GetDisplayName() + " carries nothing."
    EndIf
    Return ""
EndFunction

; Sends the companion to the body or container. Only call this after the command was checked.
; followAgain: a loot that this one replaces had already made a following companion wait
string Function StartLoot(Actor companion, ObjectReference corpse, Form item, bool followAgain)
    ; Afterwards the companion does again what it did before: follow the player or wait
    _followAfterLoot = followAgain || !IsWaiting(companion)
    ; Waiting comes first, as for move_to
    SetWaiting(companion, true)
    _isLootWalk = true
    _lootItem = item
    _walkTarget = corpse
    StartWalk()
    string what = "everything in it"
    If corpse as Actor
        what = "everything it carries"
    EndIf
    If item
        what = item.GetName()
    EndIf
    Return "You walk to " + GetLootName(corpse) + " to take " + what + ". Your next STATE tells you what you got."
EndFunction

; Called when the walk to the body or container is over. The companion takes the things wherever it stands then:
; how close it got is not checked, because measuring that kept failing in the game although it stood next to the body
Function FinishLoot(Actor companion, ObjectReference corpse, Form item, int ownWalkNumber, bool hasArrived)
    If _isStore
        ; The walk led to a container to put things into (see store)
        _isStore = false
        FinishStore(companion, corpse, ownWalkNumber, hasArrived)
        Return
    EndIf
    If _isTrade
        ; The walk led to a merchant (see buy and sell)
        _isTrade = false
        FinishTrade(companion)
        If ownWalkNumber == _walkNumber
            If _followAfterLoot
                SetWaiting(companion, false)
            EndIf
            _isLooting = false
        EndIf
        Return
    EndIf
    If _isPickUp
        ; The walk led to a thing that lies around (see pick_up)
        _isPickUp = false
        If _isPickList
            ; One of several things: the walk may go on to the next one (see FinishPickUpList)
            FinishPickUpList(companion, corpse, ownWalkNumber)
            Return
        EndIf
        FinishPickUp(companion, corpse)
        If ownWalkNumber == _walkNumber
            If _followAfterLoot
                SetWaiting(companion, false)
            EndIf
            _isLooting = false
        EndIf
        Return
    EndIf
    ; The companion kneels down at the body or goes through the container, and only then takes the things.
    ; If the game does not play that, or the companion did not get close, it takes them standing as before
    bool isDown = StartLootAnimation(companion, corpse)
    If isDown
        Utility.Wait(LootKneelSeconds)
        If ownWalkNumber != _walkNumber
            ; A newer command has taken over while the companion was kneeling down: it gets up and takes nothing
            EndLootAnimation(companion, corpse, true)
            AddReport("You got up from " + GetLootName(corpse) + " without taking anything, because your next command came first.")
            Return
        EndIf
    EndIf
    string lootName = GetLootName(corpse)
    string reportText = ""
    bool hasLooted = true
    If corpse.IsDisabled()
        hasLooted = false
        reportText = "You took nothing: " + lootName + " is gone."
    ElseIf item
        int count = corpse.GetItemCount(item)
        If count > 0
            ; The "true" keeps the game from showing a message
            corpse.RemoveItem(item, count, true, companion)
            reportText = "You took " + count + " " + item.GetName() + " from " + lootName + "."
        Else
            hasLooted = false
            reportText = "There was no " + item.GetName() + " in " + lootName + " any more."
        EndIf
    Else
        int kindCount = corpse.GetNumItems()
        ; The last "false": things that belong to a quest stay where they are
        corpse.RemoveAllItems(companion, false, false)
        If kindCount > 0
            reportText = "You took everything from " + lootName + ": " + kindCount + " kinds of items."
        Else
            reportText = "You went through " + lootName + ". The game listed nothing in it."
        EndIf
    EndIf
    If !hasArrived && !isDown
        reportText = reportText + " You did not get all the way there."
    EndIf
    If isDown
        ; A moment longer over the things, then up again. A newer command makes it get up at once
        If ownWalkNumber == _walkNumber
            Utility.Wait(LootAfterSeconds)
        EndIf
        EndLootAnimation(companion, corpse, ownWalkNumber != _walkNumber)
    EndIf
    ; What became of it is told while the companion still counts as busy (see OnWalkRequested for why)
    If hasLooted
        AddReport(reportText)
    Else
        AddFailReport(reportText)
    EndIf
    ; A newer command has the last word on following and waiting
    If ownWalkNumber == _walkNumber
        If _followAfterLoot
            SetWaiting(companion, false)
        EndIf
        _isLooting = false
    EndIf
EndFunction

; Whether the companion can play an animation for what it does with its hands: it stands on its feet in the loaded
; area and neither fights, rides, sits, swims nor sneaks
bool Function CanPlayTaskAnimation(Actor companion)
    If companion.IsDead() || !companion.Is3DLoaded() || companion.IsInCombat() || companion.IsOnMount()
        Return false
    EndIf
    Return companion.GetSitState() == 0 && !companion.IsSneaking() && !companion.IsSwimming()
EndFunction

; loot: the companion kneels down at a body, or goes through a container. Returns whether an animation was
; started: then EndLootAnimation has to follow. Not if the companion did not get close to what it loots
bool Function StartLootAnimation(Actor companion, ObjectReference corpse)
    If !corpse || corpse.IsDisabled() || !CanPlayTaskAnimation(companion)
        Return false
    EndIf
    If companion.GetDistance(corpse) > LootAnimationUnits + GetHalfSize(corpse)
        Return false
    EndIf
    int searchIdleId = SearchChestIdleFormId
    string searchEvent = SearchChestEvent
    If corpse as Actor
        searchIdleId = SearchBodyIdleFormId
        searchEvent = SearchBodyEvent
    EndIf
    Return PlayGesture(companion, Game.GetForm(searchIdleId) as Idle, searchEvent) != ""
EndFunction

; loot: the companion gets up again. First the animation of the game for getting up, and if the game refuses
; that, its event. isQuick: a newer command is waiting, so the companion is put on its feet at once
Function EndLootAnimation(Actor companion, ObjectReference corpse, bool isQuick)
    If isQuick
        Debug.SendAnimationEvent(companion, AnimationEventDefault)
        Return
    EndIf
    int exitIdleId = SearchChestExitIdleFormId
    If corpse as Actor
        exitIdleId = KneelExitIdleFormId
    EndIf
    Idle exitIdle = Game.GetForm(exitIdleId) as Idle
    If !exitIdle || !companion.PlayIdle(exitIdle)
        Debug.SendAnimationEvent(companion, KneelExitEvent)
    EndIf
    Utility.Wait(LootStandUpSeconds)
    ; In case the game played neither: the companion must not stay on its knees
    Debug.SendAnimationEvent(companion, AnimationEventDefault)
EndFunction

; A report about something that did not work out. The server gets the count with every request: commands that
; wait for what failed are dropped (see command_chain.py of the server)
Function AddFailReport(string reportText)
    _failNumber += 1
    AddReport(reportText)
EndFunction

; Whether the companion is in the middle of something that takes time: a walk (also to a seat, a body, a door), walking
; over to someone to speak, getting on its horse, or riding somewhere. The server lets the next command of a chain
; wait until this is over
bool Function IsBusy()
    If _walkTarget || _isSayDelayed || _isMounting || _isDismounting || _isTurning || _isLooting || _isCasting || _isShooting || _isLeading
        Return true
    EndIf
    If !_rideTarget
        Return false
    EndIf
    Actor companion = GetCompanion()
    If !companion || !IsRideWanted()
        Return false
    EndIf
    ; The watch over the ride takes the target away when the companion has arrived (see OnRideWatchRequested)
    Return true
EndFunction

; Keeps a text for the AI until the next state goes out
Function AddReport(string reportText)
    If _report == ""
        _report = reportText
    Else
        _report = _report + " " + reportText
    EndIf
EndFunction

; ------------------------------------------------------------------------ sit
; sit: the companion walks to a piece of furniture and uses it (sits down on a chair or a bench).
; A script cannot seat a character: activating the furniture for it did nothing in the game. Only a package
; of the game can do that. So this mod has a second quest (KI_MCP_Gefaehrte_SitQuest) with two aliases:
; whoever is put into "Sitter" gets a package that walks to whatever is in "Seat" and uses it.
; Emptying the aliases gets the companion up again

Quest Function GetSitQuest()
    If !_sitQuest
        _sitQuest = Game.GetFormFromFile(SitQuestFormId, OwnPluginFile) as Quest
    EndIf
    ; The quest starts with the game. In a save from before it existed it may not be running yet
    If _sitQuest && !_sitQuest.IsRunning()
        _sitQuest.Start()
    EndIf
    Return _sitQuest
EndFunction

; One of the two aliases of the sit quest (SitAliasSitter or SitAliasSeat), or None if the quest is missing
ReferenceAlias Function GetSitAlias(int aliasId)
    Quest sitQuest = GetSitQuest()
    If !sitQuest
        Return None
    EndIf
    Return sitQuest.GetAlias(aliasId) as ReferenceAlias
EndFunction

; Returns why the companion cannot sit on the target, or "" if it can
string Function GetSitProblem(ObjectReference seat)
    Form baseForm = seat.GetBaseObject()
    If !baseForm || baseForm.GetType() != FormTypeFurniture
        Return seat.GetDisplayName() + " is nothing to sit on. Take the ref_id of a seat from 'Things' in STATE (argument 'things')."
    EndIf
    If seat.IsFurnitureInUse()
        Return seat.GetDisplayName() + " is taken."
    EndIf
    If !GetSitAlias(SitAliasSitter) || !GetSitAlias(SitAliasSeat)
        Return "The game mod is missing its sit quest, so you cannot sit down. The mod has to be built and installed again."
    EndIf
    Return ""
EndFunction

; Sends the companion to the seat. Only call this after the command was checked.
; The companion does not have to be told to wait: the package of the sit quest comes before following the player
string Function StartSitting(Actor companion, ObjectReference seat)
    GetSitAlias(SitAliasSeat).ForceRefTo(seat)
    GetSitAlias(SitAliasSitter).ForceRefTo(companion)
    ; Without this the companion only notices its new package when the game next rethinks what it does
    companion.EvaluatePackage()
    _seat = seat
    _isSeatBed = false
    _isSitWalk = true
    _walkTarget = seat
    SendModEvent(EVENT_SIT, "", _walkNumber as float)
    Return "You walk to " + seat.GetDisplayName() + " and sit down. Your next STATE tells you whether you sit. 'follow' makes you get up and come along again."
EndFunction

; Raised by StartSitting. numArg is the number of the command that asked for it.
; Looks every second whether the companion sits, and gives up after SitTimeoutSeconds
Event OnSitRequested(string eventName, string strArg, float numArg, Form sender)
    int ownWalkNumber = numArg as int
    Actor companion = GetCompanion()
    ObjectReference seat = _walkTarget
    If ownWalkNumber != _walkNumber || !companion || !seat
        Return
    EndIf
    float waitedSeconds = 0.0
    bool isSeated = false
    ; In a bed the companion is there once it sleeps (see the command sleep)
    bool isBed = _isSeatBed
    float timeoutSeconds = SitTimeoutSeconds
    If isBed
        timeoutSeconds = SleepTimeoutSeconds
    EndIf
    While !isSeated && waitedSeconds < timeoutSeconds
        Utility.Wait(SitCheckSeconds)
        waitedSeconds += SitCheckSeconds
        If ownWalkNumber != _walkNumber
            ; A newer command has taken over in the meantime
            Return
        EndIf
        If isBed
            isSeated = companion.GetSleepState() == SleepStateAsleep
        Else
            isSeated = companion.GetSitState() == SitStateSeated
        EndIf
    EndWhile
    _walkTarget = None
    _isSitWalk = false
    If !isSeated
        ReleaseSeat()
        If isBed
            AddFailReport("You could not lie down in " + seat.GetDisplayName() + ": you did not get there in time, or the game would not let you use it (a bed that belongs to someone else can be the reason).")
        Else
            AddFailReport("You could not sit down on " + seat.GetDisplayName() + ": you did not get there in time, or the game would not let you use it.")
        EndIf
    ElseIf isBed
        AddReport("You lie in " + seat.GetDisplayName() + " and sleep. 'follow' gets you up again.")
    EndIf
EndEvent

; Gets the companion up from the seat it took because of sit
Function StandUp()
    If _seat
        ReleaseSeat()
    EndIf
EndFunction

; sleep: the quest whose package lays the companion down (see SleepQuestFormId)
ReferenceAlias Function GetSleepAlias(int aliasId)
    If !_sleepQuest
        _sleepQuest = Game.GetFormFromFile(SleepQuestFormId, OwnPluginFile) as Quest
    EndIf
    If !_sleepQuest
        Return None
    EndIf
    If !_sleepQuest.IsRunning()
        _sleepQuest.Start()
    EndIf
    Return _sleepQuest.GetAlias(aliasId) as ReferenceAlias
EndFunction

; Returns why the companion cannot sleep in the target, or "" if it can
string Function GetSleepProblem(ObjectReference bed)
    If _nativeVersion < NativeVersionWithSleep
        Return "Sleeping needs a newer plugin of the game mod (KI_MCP_Gefaehrte.dll, interface version " + NativeVersionWithSleep + ") than the one that is installed."
    EndIf
    Form baseForm = bed.GetBaseObject()
    If !baseForm || baseForm.GetType() != FormTypeFurniture || !KI_MCP_Gefaehrte_Native.IsBed(bed)
        Return bed.GetDisplayName() + " is no bed. Take the ref_id of a bed from 'Things' in STATE (argument 'things')."
    EndIf
    If bed.IsFurnitureInUse()
        Return bed.GetDisplayName() + " is taken."
    EndIf
    If !GetSleepAlias(SleepAliasSleeper) || !GetSleepAlias(SleepAliasBed)
        Return "The game mod is missing its sleep quest, so you cannot lie down. The mod has to be built and installed again."
    EndIf
    Return ""
EndFunction

; Sends the companion to the bed. Only call this after the command was checked. Works like StartSitting, with the
; quest for sleeping: the bed counts as the seat the companion took, so whatever gets it up from a seat gets it out of bed
string Function StartSleeping(Actor companion, ObjectReference bed)
    GetSleepAlias(SleepAliasBed).ForceRefTo(bed)
    GetSleepAlias(SleepAliasSleeper).ForceRefTo(companion)
    companion.EvaluatePackage()
    _seat = bed
    _isSeatBed = true
    _isSitWalk = true
    _walkTarget = bed
    SendModEvent(EVENT_SIT, "", _walkNumber as float)
    Return "You walk to " + bed.GetDisplayName() + " and lie down to sleep. You are told once you sleep, or if you could not lie down. 'follow' gets you up and makes you come along again."
EndFunction

; Empties the aliases of the sit quest and of the sleep quest. Whoever was the sitter or the sleeper loses the
; package and gets up
Function ReleaseSeat()
    _seat = None
    If _isSeatBed
        _isSeatBed = false
        ReferenceAlias sleeperAlias = GetSleepAlias(SleepAliasSleeper)
        ReferenceAlias bedAlias = GetSleepAlias(SleepAliasBed)
        If sleeperAlias && bedAlias
            Actor sleeper = sleeperAlias.GetActorReference()
            sleeperAlias.Clear()
            bedAlias.Clear()
            If sleeper
                sleeper.EvaluatePackage()
            EndIf
        EndIf
    EndIf
    ReferenceAlias sitterAlias = GetSitAlias(SitAliasSitter)
    ReferenceAlias seatAlias = GetSitAlias(SitAliasSeat)
    If !sitterAlias || !seatAlias
        Return
    EndIf
    Actor sitter = sitterAlias.GetActorReference()
    sitterAlias.Clear()
    seatAlias.Clear()
    If sitter
        sitter.EvaluatePackage()
    EndIf
EndFunction

; ----------------------------------------------------------------------- ride
; A character only stays on a horse while a package of the game lets it ride. So a companion that is to ride is put
; into the alias "Rider" of the horse quest: its package follows the player with "Ride Horse?" switched on, and the
; game lets the companion get on a horse it owns. Getting off: out of the alias, and Dismount.
; The companion mounts and dismounts when the player does (the follow watch sees the player change), unless
; ride_lock is on. mount and dismount of the AI always work

ReferenceAlias Function GetHorseAlias(int aliasId)
    If !_horseQuest
        _horseQuest = Game.GetFormFromFile(HorseQuestFormId, OwnPluginFile) as Quest
    EndIf
    If !_horseQuest
        Return None
    EndIf
    ; The quest starts with the game. In a save from before it existed it may not be running yet
    If !_horseQuest.IsRunning()
        _horseQuest.Start()
    EndIf
    Return _horseQuest.GetAlias(aliasId) as ReferenceAlias
EndFunction

; The horse of the companion, or None if it has none (any more)
Actor Function GetOwnHorse()
    ReferenceAlias horseAlias = GetHorseAlias(HorseAliasHorse)
    If !horseAlias
        Return None
    EndIf
    Actor ownHorse = horseAlias.GetActorReference()
    If ownHorse && ownHorse.IsDead()
        Return None
    EndIf
    Return ownHorse
EndFunction

; Whether the companion is to sit on its horse: it is in the alias that lets it ride
bool Function IsRideWanted()
    ReferenceAlias riderAlias = GetHorseAlias(HorseAliasRider)
    Return riderAlias && riderAlias.GetActorReference() != None
EndFunction

; Whether this command is something the companion can only do on foot
bool Function IsOnFootAction(string actionName, int commandHandle)
    If actionName == ACTION_ENTER || actionName == ACTION_LOOT || actionName == ACTION_SIT || actionName == ACTION_SLEEP || actionName == ACTION_PICK_UP
        Return true
    EndIf
    If actionName == ACTION_LEAD || actionName == ACTION_BUY || actionName == ACTION_SELL || actionName == ACTION_STORE
        Return true
    EndIf
    Return actionName == ACTION_MAKE_ROOM || actionName == ACTION_OPEN || actionName == ACTION_CLOSE
EndFunction

ReferenceAlias Function GetRideWalkAlias(int aliasId)
    If !_rideWalkQuest
        _rideWalkQuest = Game.GetFormFromFile(RideWalkQuestFormId, OwnPluginFile) as Quest
    EndIf
    If !_rideWalkQuest
        Return None
    EndIf
    If !_rideWalkQuest.IsRunning()
        _rideWalkQuest.Start()
    EndIf
    Return _rideWalkQuest.GetAlias(aliasId) as ReferenceAlias
EndFunction

ReferenceAlias Function GetRideCalmAlias(int aliasId)
    If !_rideCalmQuest
        _rideCalmQuest = Game.GetFormFromFile(RideCalmQuestFormId, OwnPluginFile) as Quest
    EndIf
    If !_rideCalmQuest
        Return None
    EndIf
    If !_rideCalmQuest.IsRunning()
        _rideCalmQuest.Start()
    EndIf
    Return _rideCalmQuest.GetAlias(aliasId) as ReferenceAlias
EndFunction

; passive with "full" in the saddle (see RideCalmQuestFormId): puts the companion into the alias whose riding package
; ignores fights, or takes it out again. It is in there while it does not fight at all, is to ride, and rides after
; the player (not to a target, not after someone else, not waiting in the saddle, not getting off). Called once a
; second by the follow watch and at once where one of these changes. Costs no question to the game while the
; companion fights as always
Function UpdateRideCalm(Actor companion)
    bool isWanted = companion && _isCalm && _passiveActor == companion && !_isDismounting && !_isRideHolding && !_rideLeader && !_rideTarget && IsRideWanted()
    If isWanted == _isRideCalm
        Return
    EndIf
    If !isWanted
        EndRideCalm()
        Return
    EndIf
    ReferenceAlias calmRider = GetRideCalmAlias(RideCalmAliasRider)
    ReferenceAlias calmLeader = GetRideCalmAlias(RideCalmAliasLeader)
    If !calmRider || !calmLeader
        ; A plugin file of the mod from before this quest
        Return
    EndIf
    calmLeader.ForceRefTo(Game.GetPlayer())
    calmRider.ForceRefTo(companion)
    _isRideCalm = true
    companion.EvaluatePackage()
EndFunction

; Takes the companion out of the riding package that ignores fights
Function EndRideCalm()
    If !_isRideCalm
        Return
    EndIf
    _isRideCalm = false
    ReferenceAlias calmRider = GetRideCalmAlias(RideCalmAliasRider)
    ReferenceAlias calmLeader = GetRideCalmAlias(RideCalmAliasLeader)
    If !calmRider || !calmLeader
        Return
    EndIf
    Actor calmedRider = calmRider.GetActorReference()
    calmRider.Clear()
    calmLeader.Clear()
    If calmedRider
        calmedRider.EvaluatePackage()
    EndIf
EndFunction

; The marker for a spot the companion rides to or waits at in the saddle (its own, the walks have theirs)
ObjectReference Function GetRideMarker(Actor companion)
    If !_rideMarker
        Form markerBase = Game.GetForm(XMarkerFormId)
        If markerBase
            _rideMarker = companion.PlaceAtMe(markerBase)
        EndIf
    EndIf
    Return _rideMarker
EndFunction

ReferenceAlias Function GetRideTravelAlias(int aliasId)
    If !_rideTravelQuest
        _rideTravelQuest = Game.GetFormFromFile(RideTravelQuestFormId, OwnPluginFile) as Quest
    EndIf
    If !_rideTravelQuest
        Return None
    EndIf
    If !_rideTravelQuest.IsRunning()
        _rideTravelQuest.Start()
    EndIf
    Return _rideTravelQuest.GetAlias(aliasId) as ReferenceAlias
EndFunction

; Ends the ride to a thing or a spot: the companion is taken out of the travel packages
Function ClearRideTravel()
    ReferenceAlias travelRider = GetRideTravelAlias(RideTravelAliasRider)
    ReferenceAlias travelWalker = GetRideTravelAlias(RideTravelAliasWalker)
    If travelRider
        travelRider.Clear()
    EndIf
    If travelWalker
        travelWalker.Clear()
    EndIf
EndFunction

; Lets the companion ride to a thing or a spot. Returns false if the plugin of the mod has no quest for that (yet)
bool Function SetRideTravel(Actor companion, ObjectReference destination, bool isSlow)
    ReferenceAlias travelRider = GetRideTravelAlias(RideTravelAliasRider)
    ReferenceAlias travelWalker = GetRideTravelAlias(RideTravelAliasWalker)
    ReferenceAlias travelTarget = GetRideTravelAlias(RideTravelAliasTarget)
    If !travelRider || !travelWalker || !travelTarget
        Return false
    EndIf
    travelTarget.ForceRefTo(destination)
    If isSlow
        travelRider.Clear()
        travelWalker.ForceRefTo(companion)
    Else
        travelWalker.Clear()
        travelRider.ForceRefTo(companion)
    EndIf
    Return true
EndFunction

; The companion stays where it is, in the saddle: a travel package to a marker at its own spot holds it there, the
; same kind of package that takes it to a thing and keeps it there. (Putting its own horse into the alias "Leader"
; of the riding package did not hold it in the game: it rode after the player all the same.)
Function HoldRide(Actor companion)
    If !_rideHoldMarker
        Form markerBase = Game.GetForm(XMarkerFormId)
        If markerBase
            _rideHoldMarker = companion.PlaceAtMe(markerBase)
        EndIf
    EndIf
    SetRidePace(companion, None, false)
    If _rideHoldMarker
        _rideHoldMarker.MoveTo(companion)
        If !SetRideTravel(companion, _rideHoldMarker, false)
            ClearRideTravel()
        EndIf
    Else
        ClearRideTravel()
    EndIf
    _rideTarget = None
    _rideLeader = None
    _isRideHolding = true
    companion.EvaluatePackage()
EndFunction

; Raised by DoRideMove while the companion rides to a target. numArg is the number of the ride: a newer ride, getting
; off or mounting again makes this watch give up. When the companion is close to the target it stops there in the saddle
Event OnRideWatchRequested(string eventName, string strArg, float numArg, Form sender)
    int ownWatchNumber = numArg as int
    float waitedSeconds = 0.0
    float stillSeconds = 0.0
    float lastX = 0.0
    float lastY = 0.0
    bool hasLastSpot = false
    While ownWatchNumber == _rideWatchNumber && _rideTarget
        Utility.Wait(RideWatchSeconds)
        waitedSeconds += RideWatchSeconds
        Actor companion = GetCompanion()
        If ownWatchNumber != _rideWatchNumber || !_rideTarget || !companion || !IsRideWanted()
            Return
        EndIf
        float movedX = companion.GetPositionX() - lastX
        float movedY = companion.GetPositionY() - lastY
        If hasLastSpot && Math.sqrt(movedX * movedX + movedY * movedY) < RideStillUnits
            stillSeconds += RideWatchSeconds
        Else
            stillSeconds = 0.0
        EndIf
        lastX = companion.GetPositionX()
        lastY = companion.GetPositionY()
        hasLastSpot = true
        ; The riding package stops a good way behind a character it follows, a travel package goes right up to a thing
        float holdUnits = RideHoldUnits
        If _rideTarget as Actor
            holdUnits = RideArrivedUnits
        EndIf
        If companion.GetDistance(_rideTarget) <= holdUnits
            HoldRide(companion)
            Return
        EndIf
        If stillSeconds >= RideStillSeconds && waitedSeconds >= RideStartSeconds
            int metersLeft = ToMeters(companion.GetDistance(_rideTarget))
            HoldRide(companion)
            AddReport("You have ridden as close as your horse gets: about " + metersLeft + " meters are left. You wait there in the saddle.")
            Return
        EndIf
        If waitedSeconds >= RideWatchLongestSeconds
            HoldRide(companion)
            AddFailReport("You did not get to where you wanted to ride. You wait in the saddle where you are now.")
            Return
        EndIf
    EndWhile
EndEvent

; Raised by StopRiding while the companion still sits. The game does not always let a character get off when it is
; told to: it stays in the saddle, the more often the longer it rode. So the script looks again and again, tells it
; again, and resets its mind in between, which gets a follower off that hangs in the saddle. If nothing helps, the AI
; is told, instead of believing that it got off. numArg is the number of the dismount: mounting again ends this
Event OnDismountHelpRequested(string eventName, string strArg, float numArg, Form sender)
    int ownNumber = numArg as int
    int tryNumber = 0
    bool isOver = false
    While !isOver && tryNumber < DismountTryCount
        Utility.Wait(DismountHelpSeconds)
        Actor rider = GetCompanion()
        If ownNumber != _dismountNumber
            ; A newer dismount or a mount has taken over, and with it the word about being busy
            Return
        EndIf
        If !rider || !rider.IsOnMount()
            isOver = true
        Else
            tryNumber += 1
            ; Mounting again would have ended this watch. So if the companion is still in the alias that lets it
            ; ride, taking it out did not hold, and it is taken out again
            ReferenceAlias riderAlias = GetHorseAlias(HorseAliasRider)
            If riderAlias && riderAlias.GetActorReference()
                riderAlias.Clear()
            EndIf
            If tryNumber == DismountResetTry
                rider.ResetAI()
                Utility.Wait(DismountResetSeconds)
            EndIf
            rider.Dismount()
            rider.EvaluatePackage()
        EndIf
    EndWhile
    If !isOver
        Utility.Wait(DismountHelpSeconds)
        Actor stuckRider = GetCompanion()
        If ownNumber != _dismountNumber
            Return
        EndIf
        If stuckRider && stuckRider.IsOnMount()
            AddFailReport("You are still in the saddle: you could not get off your horse, although the game mod tried several times. Tell the player. Another mod that lets followers ride may be holding you there.")
        EndIf
    EndIf
    _isDismounting = false
EndEvent

; How fast the rider goes: without isSlow the riding package sets the pace (it runs). With it the companion is also
; in the alias of the second quest, whose package has no fixed speed
Function SetRidePace(Actor companion, ObjectReference rideTarget, bool isSlow)
    ReferenceAlias walkRider = GetRideWalkAlias(RideWalkAliasRider)
    ReferenceAlias walkLeader = GetRideWalkAlias(RideWalkAliasLeader)
    If !walkRider || !walkLeader
        Return
    EndIf
    If isSlow && rideTarget
        walkLeader.ForceRefTo(rideTarget)
        walkRider.ForceRefTo(companion)
    Else
        walkRider.Clear()
    EndIf
EndFunction

; move_to, move, wait and follow for a companion that sits on its horse: it rides to the target or the spot and waits
; there in the saddle, stops where it is, or rides after the player or after another character.
; Returns the text for the AI and sets _isRideMoveOk
string Function DoRideMove(Actor companion, string actionName, int commandHandle)
    _isRideMoveOk = false
    ReferenceAlias leaderAlias = GetHorseAlias(HorseAliasLeader)
    If !leaderAlias
        Return "The game mod is missing its quest for riding. The mod has to be built and installed again."
    EndIf
    Actor player = Game.GetPlayer()
    string targetText = SKSE_HTTP.getString(commandHandle, KEY_COMMAND_TARGET, "")
    ; Without run the companion does not gallop to where it rides
    bool isSlow = SKSE_HTTP.getInt(commandHandle, KEY_COMMAND_RUN, 0) == 0
    ObjectReference rideTarget = None
    ObjectReference newRideTarget = None
    Actor newRideLeader = None
    bool isHolding = true
    string doneText = ""
    If actionName == ACTION_FOLLOW
        rideTarget = player
        isHolding = false
        isSlow = false
        doneText = "You ride after the player again."
        If targetText != ""
            ObjectReference namedLeader = GetTargetForm(commandHandle) as ObjectReference
            string leaderProblem = GetTargetProblem(companion, namedLeader, targetText, false)
            If leaderProblem == "" && namedLeader != player
                leaderProblem = GetLeaderProblem(namedLeader)
            EndIf
            If leaderProblem != ""
                Return leaderProblem
            EndIf
            If namedLeader != player
                rideTarget = namedLeader
                newRideLeader = namedLeader as Actor
                doneText = "You ride after " + namedLeader.GetDisplayName() + " now, wherever that character goes. 'follow' without a target brings you back to the player."
            EndIf
        EndIf
    ElseIf actionName == ACTION_WAIT
        doneText = "You stop here and wait in the saddle. 'follow' makes you ride after the player again, dismount gets you off."
    ElseIf actionName == ACTION_MOVE_TO
        rideTarget = GetTargetForm(commandHandle) as ObjectReference
        string targetProblem = GetTargetProblem(companion, rideTarget, targetText, false)
        If targetProblem != ""
            Return targetProblem
        EndIf
        newRideTarget = rideTarget
        ; A place on the map has no name the game could tell here
        string rideName = rideTarget.GetDisplayName()
        If rideName == ""
            rideName = "the place"
        EndIf
        doneText = "You ride to " + rideName + " and wait in the saddle a few meters in front of it. 'follow' makes you ride after the player again."
    Else
        ; move: the direction in degrees in the count, 1 in the upper half of the item ID if it counts from where the
        ; companion faces, the meters in the lower half, and the words of the AI in the detail (as for a move on foot)
        rideTarget = GetRideMarker(companion)
        If !rideTarget
            Return "The game mod could not mark the spot to ride to."
        EndIf
        float heading = SKSE_HTTP.getInt(commandHandle, KEY_COMMAND_COUNT, 0)
        If SKSE_HTTP.getInt(commandHandle, KEY_COMMAND_ITEM_HIGH, 0) != 0
            heading = heading + companion.GetAngleZ()
        EndIf
        int meters = SKSE_HTTP.getInt(commandHandle, KEY_COMMAND_ITEM_LOW, 0)
        If meters < 1 || meters > MoveHighestMeters
            meters = MoveDefaultMeters
        EndIf
        float rideUnits = meters * GameUnitsPerMeter
        rideTarget.MoveTo(companion, Math.sin(heading) * rideUnits, Math.cos(heading) * rideUnits, 0.0, false)
        ; As for a walk: the marker is put onto the ground, if the plugin can tell where that is
        If _nativeVersion >= NativeVersionWithLook
            float markerX = rideTarget.GetPositionX()
            float markerY = rideTarget.GetPositionY()
            float groundHeight = KI_MCP_Gefaehrte_Native.GetGroundHeight(companion, markerX, markerY)
            If groundHeight > GroundHeightLowest
                rideTarget.SetPosition(markerX, markerY, groundHeight)
            EndIf
        EndIf
        newRideTarget = rideTarget
        doneText = "You ride about " + meters + " meters " + SKSE_HTTP.getString(commandHandle, KEY_COMMAND_DETAIL, "") + " and wait there in the saddle. 'follow' makes you ride after the player again."
    EndIf
    ; What was going on ends, as for every command that sends the companion somewhere
    StopFleeing()
    StopGesture(companion)
    SetWaiting(companion, false)
    ; A ride that was going on is over, and so is the watch over it
    _rideWatchNumber += 1
    If actionName == ACTION_WAIT
        HoldRide(companion)
    ElseIf rideTarget as Actor
        ; After the player or another character, or to a character: the riding package follows it
        ClearRideTravel()
        _rideTarget = newRideTarget
        _rideLeader = newRideLeader
        _isRideHolding = isHolding
        leaderAlias.ForceRefTo(rideTarget)
        SetRidePace(companion, rideTarget, isSlow)
        companion.EvaluatePackage()
    Else
        ; To a thing or a spot: the riding package cannot follow that, a travel package takes the rider there.
        ; Behind it the riding package holds the rider where it is, in case the travel package ends
        If !SetRideTravel(companion, rideTarget, isSlow)
            Return "The game mod is missing its quest for riding to a spot. The mod has to be built and installed again."
        EndIf
        SetRidePace(companion, None, false)
        Actor ownHorse = GetOwnHorse()
        If ownHorse
            leaderAlias.ForceRefTo(ownHorse)
        EndIf
        _rideTarget = newRideTarget
        _rideLeader = None
        _isRideHolding = true
        companion.EvaluatePackage()
    EndIf
    If _rideTarget
        SendModEvent(EVENT_RIDE_WATCH, "", _rideWatchNumber as float)
    EndIf
    UpdateRideCalm(companion)
    _isRideMoveOk = true
    Return doneText
EndFunction

; Whether the game calls this animal a horse. The keyword sits on the race of the animal
bool Function IsHorse(Actor animal)
    If animal.HasKeywordString(HorseKeyword)
        Return true
    EndIf
    Race animalRace = animal.GetRace()
    Return animalRace && animalRace.HasKeywordString(HorseKeyword)
EndFunction

ReferenceAlias Function GetPlayerHorseAlias()
    If !_playerHorseQuest
        _playerHorseQuest = Game.GetFormFromFile(PlayerHorseQuestFormId, OwnPluginFile) as Quest
    EndIf
    If !_playerHorseQuest
        Return None
    EndIf
    If !_playerHorseQuest.IsRunning()
        _playerHorseQuest.Start()
    EndIf
    Return _playerHorseQuest.GetAlias(PlayerHorseAliasHorse) as ReferenceAlias
EndFunction

ReferenceAlias Function GetHorseCallAlias(int aliasId)
    If !_horseCallQuest
        _horseCallQuest = Game.GetFormFromFile(HorseCallQuestFormId, OwnPluginFile) as Quest
    EndIf
    If !_horseCallQuest
        Return None
    EndIf
    If !_horseCallQuest.IsRunning()
        _horseCallQuest.Start()
    EndIf
    Return _horseCallQuest.GetAlias(aliasId) as ReferenceAlias
EndFunction

; The horse of the player as the game mod knows it, or None if the player has ridden none yet (or it is dead)
Actor Function GetPlayersHorse()
    ReferenceAlias horseAlias = GetPlayerHorseAlias()
    If !horseAlias
        Return None
    EndIf
    Actor playersHorse = horseAlias.GetActorReference()
    If playersHorse && playersHorse.IsDead()
        Return None
    EndIf
    Return playersHorse
EndFunction

; Called by the follow watch every second. The game itself remembers which horse the player rode last. That horse
; is kept in the alias "PlayersHorse", whose package makes it stay where it is left. A ride on the horse of the
; companion does not count: the player's own horse stays the player's
Function UpdatePlayersHorse()
    ReferenceAlias horseAlias = GetPlayerHorseAlias()
    If !horseAlias
        Return
    EndIf
    Actor lastHorse = Game.GetPlayersLastRiddenHorse()
    If !lastHorse || lastHorse.IsDead() || lastHorse == GetOwnHorse() || !IsHorse(lastHorse)
        Return
    EndIf
    If horseAlias.GetActorReference() != lastHorse
        horseAlias.ForceRefTo(lastHorse)
        lastHorse.EvaluatePackage()
    EndIf
EndFunction

; Returns why this horse cannot be called to the player, or "" if it can.
; horseText is the target the AI named, empty if it named none
string Function GetCallProblem(Actor horse, string horseText, Actor destination)
    If !horse
        If horseText == ""
            Return "There is no horse to call: you have none (claim_horse makes one yours), and the player has not ridden one yet."
        EndIf
        Return "There is no animal with the ref_id '" + horseText + "'. Your horse and the horse of the player are in STATE with their ref_ids."
    EndIf
    If horse.IsDead()
        Return horse.GetDisplayName() + " is dead."
    EndIf
    If horse != GetOwnHorse() && horse != GetPlayersHorse()
        Return horse.GetDisplayName() + " is neither your horse nor the horse of the player, so it does not come when called. claim_horse makes a horse yours."
    EndIf
    If horse.IsBeingRidden()
        Return horse.GetDisplayName() + " is being ridden."
    EndIf
    If !GetHorseCallAlias(HorseCallAliasHorse) || !GetHorseCallAlias(HorseCallAliasTarget)
        Return "The game mod is missing its quest for calling a horse. The mod has to be built and installed again."
    EndIf
    Cell destinationCell = destination.GetParentCell()
    If destinationCell && destinationCell.IsInterior()
        Return "A horse cannot come indoors, and that is where it would have to run to."
    EndIf
    Return ""
EndFunction

; Only call this after GetCallProblem said that it can be done. The horse runs to the player and stays there
string Function CallHorse(Actor horse, Actor destination)
    ; A call that is still running is over: the quest of the game mod can only make one horse run at a time
    string endedCallNote = ""
    ReferenceAlias runningAlias = GetHorseCallAlias(HorseCallAliasHorse)
    If runningAlias
        Actor runningHorse = runningAlias.GetActorReference()
        If runningHorse && runningHorse != horse
            endedCallNote = " " + runningHorse.GetDisplayName() + ", which was called before, stops where it is now: only one horse can be called at a time."
        EndIf
    EndIf
    EndHorseCall()
    string destinationWords = "you"
    If destination == Game.GetPlayer()
        destinationWords = "the player"
    EndIf
    If !horse.Is3DLoaded()
        ; Too far away to walk: the horse is put to the right of whom it is to come to, facing the same way
        float sideAngle = destination.GetAngleZ() + 90.0
        horse.MoveTo(destination, HorseCallBesideUnits * Math.sin(sideAngle), HorseCallBesideUnits * Math.cos(sideAngle), 0.0, true)
        horse.EvaluatePackage()
        Return horse.GetDisplayName() + " was too far away to run and is brought next to " + destinationWords + ". It stays there." + endedCallNote
    EndIf
    If horse.GetDistance(destination) <= HorseCallDoneUnits
        Return horse.GetDisplayName() + " is with " + destinationWords + " already." + endedCallNote
    EndIf
    _horseCallTarget = destination
    GetHorseCallAlias(HorseCallAliasTarget).ForceRefTo(destination)
    GetHorseCallAlias(HorseCallAliasHorse).ForceRefTo(horse)
    horse.EvaluatePackage()
    SendModEvent(EVENT_HORSE_CALL, "", _horseCallNumber as float)
    Return horse.GetDisplayName() + " runs to " + destinationWords + " and stays there." + endedCallNote
EndFunction

; Whom the called horse runs to: the companion or the player
Actor Function GetHorseCallTarget()
    If _horseCallTarget
        Return _horseCallTarget
    EndIf
    Return Game.GetPlayer()
EndFunction

; ---------------------------------------------------------------- horse names
; A name the game mod gave a horse hangs on the horse in the game and is saved with it. It is remembered here as well,
; because it is not known whether a quest of the game (the one for horses bought at a stable) writes its own name
; over it again. KeepHorseName gives a horse its name back if it has another one

Function RememberHorseName(Actor horse, string newName)
    If !_namedHorses || _namedHorses.Length != NamedHorseCount
        _namedHorses = Utility.CreateFormArray(NamedHorseCount)
        _horseNames = Utility.CreateStringArray(NamedHorseCount)
        _nextNamedHorsePlace = 0
    EndIf
    int place = _namedHorses.Find(horse)
    If place < 0
        place = _namedHorses.Find(None)
    EndIf
    If place < 0
        ; All places are taken: the next one in turn is given up
        place = _nextNamedHorsePlace
        _nextNamedHorsePlace = (_nextNamedHorsePlace + 1) % NamedHorseCount
    EndIf
    _namedHorses[place] = horse
    _horseNames[place] = newName
EndFunction

Function KeepHorseName(Actor horse)
    If !horse || !_namedHorses || _namedHorses.Length != NamedHorseCount
        Return
    EndIf
    int place = _namedHorses.Find(horse)
    If place >= 0 && _horseNames[place] != "" && horse.GetDisplayName() != _horseNames[place]
        horse.SetDisplayName(_horseNames[place], true)
    EndIf
EndFunction

; After a save was loaded: every renamed horse gets its name back if it lost it
Function KeepHorseNames()
    If !_namedHorses || _namedHorses.Length != NamedHorseCount
        Return
    EndIf
    int place = 0
    While place < NamedHorseCount
        KeepHorseName(_namedHorses[place] as Actor)
        place += 1
    EndWhile
EndFunction

; Takes the called horse out of the alias that makes it run. Its package for staying takes over again
Function EndHorseCall()
    _horseCallNumber += 1
    ReferenceAlias calledAlias = GetHorseCallAlias(HorseCallAliasHorse)
    If !calledAlias
        Return
    EndIf
    Actor calledHorse = calledAlias.GetActorReference()
    calledAlias.Clear()
    If calledHorse
        calledHorse.EvaluatePackage()
    EndIf
EndFunction

; Raised by CallHorse. Watches the called horse until it is with the player, and ends the call
; when it arrived, when someone got on it, or when it takes too long
Event OnHorseCallRequested(string eventName, string strArg, float numArg, Form sender)
    int ownCallNumber = numArg as int
    int secondsLeft = HorseCallMaxSeconds
    While ownCallNumber == _horseCallNumber && secondsLeft > 0
        Utility.Wait(HorseCallWatchSeconds)
        secondsLeft -= 1
        If ownCallNumber == _horseCallNumber
            ReferenceAlias calledAlias = GetHorseCallAlias(HorseCallAliasHorse)
            Actor calledHorse = None
            If calledAlias
                calledHorse = calledAlias.GetActorReference()
            EndIf
            If !calledHorse || calledHorse.IsDead() || calledHorse.IsBeingRidden() || !calledHorse.Is3DLoaded() || calledHorse.GetDistance(GetHorseCallTarget()) <= HorseCallDoneUnits
                EndHorseCall()
                Return
            EndIf
        EndIf
    EndWhile
    If ownCallNumber == _horseCallNumber
        string lateName = "The called horse"
        ReferenceAlias lateAlias = GetHorseCallAlias(HorseCallAliasHorse)
        If lateAlias && lateAlias.GetActorReference()
            lateName = lateAlias.GetActorReference().GetDisplayName()
        EndIf
        EndHorseCall()
        AddReport(lateName + " did not arrive in time and stays where it is now.")
    EndIf
EndEvent

; The horse of the player. "player_horse": its form ID, how far it is from the player in meters (-1 = not in the
; loaded area) and the angle from where the player faces in degrees (negative = left). "player_horse_name": its name.
; "horse_called": the form ID of the horse that runs to the player at the moment. Each is left out if there is none
Function AddPlayerHorseToState(int stateHandle, Actor player)
    ReferenceAlias calledAlias = GetHorseCallAlias(HorseCallAliasHorse)
    If calledAlias && calledAlias.GetActorReference()
        SKSE_HTTP.setInt(stateHandle, "horse_called", calledAlias.GetActorReference().GetFormID())
    EndIf
    Actor playersHorse = GetPlayersHorse()
    If !playersHorse
        Return
    EndIf
    KeepHorseName(playersHorse)
    int[] horseValues = new int[3]
    horseValues[1] = -1
    ; The plugin answers this in one go (see NativeVersionWithQuickState)
    int[] horseNumbers
    If _nativeVersion >= NativeVersionWithQuickState
        horseNumbers = KI_MCP_Gefaehrte_Native.GetActorNumbers(playersHorse, player)
    EndIf
    If horseNumbers.Length >= ActorNumberCount
        horseValues[0] = horseNumbers[0]
        If horseNumbers[9] != 0
            horseValues[1] = horseNumbers[10]
            horseValues[2] = horseNumbers[11]
        EndIf
    Else
        horseValues[0] = playersHorse.GetFormID()
        If playersHorse.Is3DLoaded()
            horseValues[1] = ToMeters(playersHorse.GetDistance(player))
            horseValues[2] = player.GetHeadingAngle(playersHorse) as int
        EndIf
    EndIf
    SKSE_HTTP.setIntArray(stateHandle, "player_horse", horseValues)
    SetStringSafely(stateHandle, "player_horse_name", playersHorse.GetDisplayName())
EndFunction

; Returns why the companion cannot take this as its horse, or "" if it can
string Function GetHorseProblem(Actor horse, string horseText)
    If !horse
        Return "There is no animal with the ref_id '" + horseText + "'. Take the ref_id of the horse from 'Nearby' in STATE."
    EndIf
    If horse.IsDead()
        Return horse.GetDisplayName() + " is dead."
    EndIf
    If !IsHorse(horse)
        Return horse.GetDisplayName() + " is not a horse."
    EndIf
    If !GetHorseAlias(HorseAliasHorse) || !GetHorseAlias(HorseAliasRider) || !GetHorseAlias(HorseAliasLeader)
        Return "The game mod is missing its quest for riding. The mod has to be built and installed again."
    EndIf
    Return ""
EndFunction

; The horse in the alias of the companion, also if it is dead (GetOwnHorse leaves a dead one out)
Actor Function GetClaimedHorse()
    ReferenceAlias horseAlias = GetHorseAlias(HorseAliasHorse)
    If !horseAlias
        Return None
    EndIf
    Return horseAlias.GetActorReference()
EndFunction

Faction Function GetHorseFaction()
    If !_horseFaction
        _horseFaction = Game.GetFormFromFile(HorseFactionFormId, OwnPluginFile) as Faction
    EndIf
    Return _horseFaction
EndFunction

; mood: the faction whose rank tells the mood (None with a plugin from before it)
Faction Function GetMoodFaction()
    If !_moodFaction
        _moodFaction = Game.GetFormFromFile(MoodFactionFormId, OwnPluginFile) as Faction
    EndIf
    Return _moodFaction
EndFunction

; Whether the companion is in a mood: it has a rank above 0 in the faction of moods
bool Function IsInMood(Actor companion)
    Faction moodFaction = GetMoodFaction()
    Return moodFaction && companion.GetFactionRank(moodFaction) > 0
EndFunction

; mood: puts the companion into the mood with this rank (0 or below = no mood) and the look of the mood on its face
; (look below 0 = none). Returns the text for the AI
string Function SetMood(Actor companion, int rank, string moodName, int look, string lookName, int lookStrength)
    Faction moodFaction = GetMoodFaction()
    If !moodFaction
        Return "The plugin of the game mod (KI_MCP_Gefaehrte.esp) is older than the command mood. Build and install the mod again."
    EndIf
    ; The look of the mood before comes off, unless the AI put another one on with expression since
    If _moodLookName != "" && _expressionName == _moodLookName
        companion.ClearExpressionOverride()
        _expressionName = ""
        _isSayFaceSet = false
    EndIf
    _moodLookName = ""
    If rank <= 0
        companion.RemoveFromFaction(moodFaction)
        _moodName = ""
        Return "You walk, stand and look as usual again."
    EndIf
    If !companion.IsInFaction(moodFaction)
        companion.AddToFaction(moodFaction)
    EndIf
    companion.SetFactionRank(moodFaction, rank)
    _moodName = moodName
    If look >= 0 && look <= HighestMood && lookName != ""
        If lookStrength < 1 || lookStrength > 100
            lookStrength = 100
        EndIf
        companion.SetExpressionOverride(look, lookStrength)
        _expressionName = lookName
        _moodLookName = lookName
        _isSayFaceSet = false
    EndIf
    Return "You are " + moodName + " now: your walk, your stance and your face show it until 'mood' with 'none'. With your weapon drawn, while you sneak or in the saddle you move as always."
EndFunction

; claim_horse: a horse that belongs to someone else is not taken. For the game that would be a stolen horse
string Function GetClaimProblem(Actor companion, Actor horse)
    If horse == GetClaimedHorse()
        Return ""
    EndIf
    Actor player = Game.GetPlayer()
    ActorBase owner = horse.GetActorOwner()
    Faction ownerFaction = horse.GetFactionOwner()
    bool isOfSomeoneElse = false
    If owner
        isOfSomeoneElse = owner != player.GetActorBase() && owner != companion.GetActorBase()
    ElseIf ownerFaction
        isOfSomeoneElse = !player.IsInFaction(ownerFaction)
    EndIf
    If isOfSomeoneElse
        Return horse.GetDisplayName() + " belongs to someone else, taking it would be stealing. Take a horse of the player's, or one that belongs to nobody."
    EndIf
    Return ""
EndFunction

; Makes the horse belong to the player and the companion together (see HorseFactionFormId). With an older plugin
; of the mod, which has no such faction, it belongs to the companion alone as before
Function ShareHorse(Actor companion, Actor horse)
    Faction horseFaction = GetHorseFaction()
    If !horseFaction
        horse.SetActorOwner(companion.GetActorBase())
        Return
    EndIf
    Actor player = Game.GetPlayer()
    If !player.IsInFaction(horseFaction)
        player.AddToFaction(horseFaction)
    EndIf
    If !companion.IsInFaction(horseFaction)
        companion.AddToFaction(horseFaction)
    EndIf
    horse.SetFactionOwner(horseFaction)
EndFunction

; After loading: a horse that was taken before the mod had its faction belonged to the companion alone, and the
; game called it stealing when the player got on. It is shared from now on
Function KeepHorseOwner()
    Actor companion = GetCompanion()
    Actor ownHorse = GetOwnHorse()
    If companion && ownHorse && GetHorseFaction() && ownHorse.GetActorOwner() == companion.GetActorBase()
        ShareHorse(companion, ownHorse)
    EndIf
EndFunction

; Only call this after the command was checked. The horse belongs to the companion and the player from now on:
; the game lets a character ride a horse it owns. The horse the companion had before is given back
string Function ClaimHorse(Actor companion, Actor horse)
    Actor horseBefore = GetClaimedHorse()
    If horseBefore == horse
        ShareHorse(companion, horse)
        Return horse.GetDisplayName() + " is your horse already. Get on with mount."
    EndIf
    string releasedText = ""
    If horseBefore
        releasedText = " " + ReleaseHorse(companion, horseBefore)
    EndIf
    ; A horse is either the companion's or the player's
    ReferenceAlias playerHorseAlias = GetPlayerHorseAlias()
    If playerHorseAlias && playerHorseAlias.GetActorReference() == horse
        playerHorseAlias.Clear()
    EndIf
    ; Whom it belonged to until now, for release_horse. A horse the companion took before the mod noted that
    ; belongs to the companion itself, and whose it was before is not known
    _horseOwnerBefore = horse.GetActorOwner()
    _horseFactionBefore = horse.GetFactionOwner()
    _isHorseOwnerKnown = _horseOwnerBefore != companion.GetActorBase()
    If !_isHorseOwnerKnown
        _horseOwnerBefore = None
    EndIf
    GetHorseAlias(HorseAliasHorse).ForceRefTo(horse)
    ShareHorse(companion, horse)
    horse.EvaluatePackage()
    Return horse.GetDisplayName() + " is your horse now, and the player can still ride it. Get on with mount. When the player mounts or dismounts, you do the same, unless you switch that off with ride_lock. release_horse gives it back." + releasedText
EndFunction

; release_horse, and claim_horse for the horse the companion had before: the horse is no longer the companion's and
; belongs to whom it belonged before again. Returns the text for the AI
string Function ReleaseHorse(Actor companion, Actor horse)
    string horseName = horse.GetDisplayName()
    ReferenceAlias horseAlias = GetHorseAlias(HorseAliasHorse)
    bool isOwnHorse = horseAlias && horseAlias.GetActorReference() == horse
    Faction playerFaction = Game.GetForm(PlayerFactionFormId) as Faction
    string ownerText = ""
    If isOwnHorse
        If IsRideWanted() || companion.IsOnMount()
            StopRiding(companion)
        EndIf
        ReferenceAlias calledAlias = GetHorseCallAlias(HorseCallAliasHorse)
        If calledAlias && calledAlias.GetActorReference() == horse
            EndHorseCall()
        EndIf
        horseAlias.Clear()
    EndIf
    If isOwnHorse && _isHorseOwnerKnown && _horseOwnerBefore
        horse.SetActorOwner(_horseOwnerBefore)
        ownerText = "It belongs to " + _horseOwnerBefore.GetName() + " again."
    ElseIf isOwnHorse && _isHorseOwnerKnown && _horseFactionBefore
        horse.SetFactionOwner(_horseFactionBefore)
        If _horseFactionBefore == playerFaction
            ownerText = "It belongs to the player again."
        Else
            ownerText = "It belongs to whom it belonged before again."
        EndIf
    ElseIf isOwnHorse && _isHorseOwnerKnown
        ownerText = "It belonged to nobody before, so the player and you can still ride it."
    Else
        ; Taken before the mod noted whose a horse was: the player gets it, as if it was bought
        If playerFaction
            horse.SetFactionOwner(playerFaction)
        EndIf
        ownerText = "The game mod had not noted whom it belonged to before, so it belongs to the player now."
    EndIf
    If isOwnHorse
        _isHorseOwnerKnown = false
        _horseOwnerBefore = None
        _horseFactionBefore = None
    EndIf
    horse.EvaluatePackage()
    Return horseName + " is not your horse any more. " + ownerText
EndFunction

; Returns why the companion cannot mount its horse now, or "" if it can
string Function GetRideProblem(Actor companion)
    If !GetHorseAlias(HorseAliasHorse) || !GetHorseAlias(HorseAliasRider) || !GetHorseAlias(HorseAliasLeader)
        Return "The game mod is missing its quest for riding. The mod has to be built and installed again."
    EndIf
    If !GetOwnHorse()
        Return "You have no horse. Take one as yours first: claim_horse with the ref_id of a horse from 'Nearby' in STATE (ask the player which one)."
    EndIf
    If companion.IsOnMount() && IsRideWanted()
        Return "You sit on your horse already."
    EndIf
    Cell ownCell = companion.GetParentCell()
    If !companion.Is3DLoaded() || (ownCell && ownCell.IsInterior())
        Return "You cannot ride here: indoors, or too far away from the player."
    EndIf
    If companion.IsInCombat()
        Return "You are in a fight. Mount when it is over."
    EndIf
    Return ""
EndFunction

; Only call this after GetRideProblem said that it can be done
string Function StartRiding(Actor companion)
    Actor ownHorse = GetOwnHorse()
    ; Another follower than the one that took the horse may ride it now: it has to own it as well
    ShareHorse(companion, ownHorse)
    ; As for every command that sends the companion somewhere: what it was doing ends, and it follows the player
    TakeFollowAgain()
    EndWalk()
    StopFleeing()
    StopFollowingLeader()
    StandUp()
    StopGesture(companion)
    SetWaiting(companion, false)
    ; A horse that was called to the player stops running there
    ReferenceAlias calledAlias = GetHorseCallAlias(HorseCallAliasHorse)
    If calledAlias && calledAlias.GetActorReference() == ownHorse
        EndHorseCall()
    EndIf
    ; A horse that is in the loaded area is walked to, it does not appear out of nothing: in a test it stood 72 meters
    ; away and popped up next to the companion. Only a horse the game has not loaded is put to the right of the
    ; companion, facing the same way. If no way leads to the horse, the watch brings it (see OnMountHelpRequested)
    bool isHorseBroughtHere = false
    If !ownHorse.Is3DLoaded()
        isHorseBroughtHere = true
        float sideAngle = companion.GetAngleZ() + 90.0
        ownHorse.MoveTo(companion, HorseBesideUnits * Math.sin(sideAngle), HorseBesideUnits * Math.cos(sideAngle), 0.0, true)
    EndIf
    _rideTarget = None
    _rideLeader = None
    _isRideHolding = false
    _rideWatchNumber += 1
    ; A dismount that was still being watched over is off
    _dismountNumber += 1
    _isDismounting = false
    ClearRideTravel()
    SetRidePace(companion, None, false)
    GetHorseAlias(HorseAliasLeader).ForceRefTo(Game.GetPlayer())
    GetHorseAlias(HorseAliasRider).ForceRefTo(companion)
    UpdateRideCalm(companion)
    ownHorse.EvaluatePackage()
    companion.EvaluatePackage()
    _isMounting = true
    _mountNumber += 1
    SendModEvent(EVENT_MOUNT_HELP, "", _mountNumber as float)
    If isHorseBroughtHere
        Return ownHorse.GetDisplayName() + " was too far away to walk to and is brought next to you. You get on and ride after the player. Your next STATE tells you whether you sit on it."
    EndIf
    Return "You walk to " + ownHorse.GetDisplayName() + ", get on and ride after the player. Your next STATE tells you whether you sit on it."
EndFunction

; Raised by StartRiding. numArg is the number of the mount: getting off or mounting anew ends this watch.
; The riding package lets the companion walk to its horse and mount on its own, the horse stays where it is.
; If the companion is not up after a moment, it is told to use the horse, which is what the player does to get on.
; If it then stands still without getting on (it hung more than once with the horse a meter away), the horse is
; put right beside it and it is told again. That is done once, and only for a companion that does not get on:
; one that is still walking towards its horse is left alone. If that does not help either, the AI is told
Event OnMountHelpRequested(string eventName, string strArg, float numArg, Form sender)
    int ownNumber = numArg as int
    float waitedSeconds = 0.0
    float stuckSeconds = 0.0
    float nearSeconds = 0.0
    bool isToldToUse = false
    bool isHorseBrought = false
    Actor companion = GetCompanion()
    If !companion
        Return
    EndIf
    float lastX = companion.GetPositionX()
    float lastY = companion.GetPositionY()
    While ownNumber == _mountNumber
        Utility.Wait(MountWatchSeconds)
        waitedSeconds += MountWatchSeconds
        If ownNumber != _mountNumber
            Return
        EndIf
        Actor ownHorse = GetOwnHorse()
        If !ownHorse || !IsRideWanted() || companion.IsOnMount()
            _isMounting = false
            Return
        EndIf
        float movedX = companion.GetPositionX() - lastX
        float movedY = companion.GetPositionY() - lastY
        lastX = companion.GetPositionX()
        lastY = companion.GetPositionY()
        If Math.sqrt(movedX * movedX + movedY * movedY) < MountStuckUnits
            stuckSeconds += MountWatchSeconds
        Else
            stuckSeconds = 0.0
        EndIf
        ; Told to use the horse from far away the companion would be in the saddle without having walked there
        bool isNearHorse = ownHorse.GetDistance(companion) <= HorseSummonUnits
        If isNearHorse
            nearSeconds += MountWatchSeconds
        EndIf
        If !isToldToUse && isNearHorse && nearSeconds >= MountHelpSeconds
            isToldToUse = true
            ; Getting on takes a moment in which the companion stands still: that is not being stuck yet
            stuckSeconds = 0.0
            ownHorse.Activate(companion)
        ElseIf stuckSeconds >= MountStuckSeconds && !isHorseBrought
            isHorseBrought = true
            stuckSeconds = 0.0
            ; The horse is put to the right of the companion, facing the same way, and the companion gets on from there
            float sideAngle = companion.GetAngleZ() + 90.0
            ownHorse.MoveTo(companion, HorseBesideUnits * Math.sin(sideAngle), HorseBesideUnits * Math.cos(sideAngle), 0.0, true)
            ownHorse.EvaluatePackage()
            companion.EvaluatePackage()
            Utility.Wait(MountWatchSeconds)
            If ownNumber != _mountNumber
                Return
            EndIf
            If !companion.IsOnMount()
                ownHorse.Activate(companion)
            EndIf
        ElseIf (stuckSeconds >= MountStuckSeconds && isHorseBrought) || nearSeconds >= MountLongestSeconds || waitedSeconds >= MountWalkLongestSeconds
            _isMounting = false
            AddFailReport("You did not get on your horse: you stood beside it and the game did not let you up, also after the horse was put right next to you. Try mount again, or somewhere with more room.")
            Return
        EndIf
    EndWhile
EndEvent

; Takes the companion off its horse: out of the alias that lets it ride, and down
Function StopRiding(Actor companion)
    _rideTarget = None
    _rideLeader = None
    _isRideHolding = false
    _isMounting = false
    _mountNumber += 1
    _rideWatchNumber += 1
    EndRideCalm()
    ClearRideTravel()
    SetRidePace(companion, None, false)
    ReferenceAlias riderAlias = GetHorseAlias(HorseAliasRider)
    If riderAlias
        Actor rider = riderAlias.GetActorReference()
        riderAlias.Clear()
        If rider && rider != companion
            ; Another follower sat in the alias (the player changed followers)
            If rider.IsOnMount()
                rider.Dismount()
            EndIf
            rider.EvaluatePackage()
        EndIf
    EndIf
    _dismountNumber += 1
    _isDismounting = false
    If companion.IsOnMount()
        companion.Dismount()
        ; Whether it really got off is looked at over the next seconds (see OnDismountHelpRequested)
        _isDismounting = true
        SendModEvent(EVENT_DISMOUNT_HELP, "", _dismountNumber as float)
    EndIf
    companion.EvaluatePackage()
EndFunction

; Takes back that the companion is to ride when it cannot be riding: it is not in the saddle and is indoors, has no
; horse any more, or its horse is not in the loaded area or far away. That happens when the companion gets
; somewhere without its horse (a carriage, a door): the alias that lets it ride stayed filled, and follow, move, wait
; and sit took it for a rider. While it walks to its horse to get on, only indoors and a lost horse count.
; Called before every command and by the follow watch
Function EndImpossibleRide(Actor companion)
    If !companion || companion.IsDead() || !companion.Is3DLoaded() || !IsRideWanted() || companion.IsOnMount()
        Return
    EndIf
    Cell ownCell = companion.GetParentCell()
    bool isLost = ownCell && ownCell.IsInterior()
    If !isLost
        Actor ownHorse = GetOwnHorse()
        If !ownHorse
            isLost = true
        ElseIf !_isMounting
            isLost = !ownHorse.Is3DLoaded() || ownHorse.GetDistance(companion) > RideLostUnits
        EndIf
    EndIf
    If isLost
        StopRiding(companion)
        AddReport("You are on foot now: your horse is not with you, so you no longer ride.")
    EndIf
EndFunction

; Called by the follow watch every second. When the player has just mounted or dismounted, the companion does the
; same, unless it keeps to itself (ride_lock), waits somewhere or has no horse
Function CheckRideWithPlayer()
    Actor companion = GetCompanion()
    bool isPlayerRiding = Game.GetPlayer().IsOnMount()
    bool hasChanged = isPlayerRiding != _wasPlayerRiding
    _wasPlayerRiding = isPlayerRiding
    If !companion || companion.IsDead()
        Return
    EndIf
    ; Whoever sits in the alias but is no longer the follower of the player has to get off
    ReferenceAlias riderAlias = GetHorseAlias(HorseAliasRider)
    If riderAlias
        Actor rider = riderAlias.GetActorReference()
        If rider && rider != companion
            StopRiding(companion)
        EndIf
    EndIf
    EndImpossibleRide(companion)
    If !hasChanged || _isRideLocked
        Return
    EndIf
    If isPlayerRiding
        If !IsRideWanted() && !IsWaiting(companion) && !_hasLeader && !_walkTarget && !_seat && GetRideProblem(companion) == ""
            StartRiding(companion)
        EndIf
    ElseIf IsRideWanted() || companion.IsOnMount()
        StopRiding(companion)
    EndIf
EndFunction

; On what a character sits: "<prefix>_mount" is the name of the horse it rides (UnknownMountName if the game mod
; cannot tell which horse), "<prefix>_seat" the name of the furniture it sits on (left out if that has no name).
; sitState: what GetSitState told for it, the state has asked that already. rideState: whether it rides, if the
; plugin told (see RideStateOnFoot). So a character that neither rides nor sits costs no question to the game here
Function AddSeatToState(int stateHandle, Actor sitter, string prefix, int sitState, int rideState)
    bool isRiding = rideState == RideStateRiding
    If rideState != RideStateOnFoot && rideState != RideStateRiding
        isRiding = sitter.IsOnMount()
    EndIf
    If isRiding
        string mountName = UnknownMountName
        If _nativeVersion >= NativeVersionWithMount
            Actor mount = KI_MCP_Gefaehrte_Native.GetMount(sitter)
            If mount && mount.GetDisplayName() != ""
                mountName = mount.GetDisplayName()
            EndIf
        EndIf
        SetStringSafely(stateHandle, prefix + "_mount", mountName)
        Return
    EndIf
    If sitState < SitStateSeated
        Return
    EndIf
    ObjectReference seat = sitter.GetFurnitureReference()
    If seat && seat.GetDisplayName() != ""
        SetStringSafely(stateHandle, prefix + "_seat", seat.GetDisplayName())
    EndIf
EndFunction

; The horse of the companion. "horse": its form ID, how far it is from the companion in meters (-1 = not in the
; loaded area), the angle from where the companion faces in degrees (negative = left), 1 if the companion is to ride
; it, 1 if the companion keeps to itself (ride_lock). "horse_name": its name. Left out without a horse
Function AddHorseToState(int stateHandle, Actor companion)
    Actor ownHorse = GetOwnHorse()
    If !ownHorse
        Return
    EndIf
    KeepHorseName(ownHorse)
    int[] horseValues = new int[5]
    horseValues[1] = -1
    ; The plugin answers this in one go (see NativeVersionWithQuickState)
    int[] horseNumbers
    If _nativeVersion >= NativeVersionWithQuickState
        horseNumbers = KI_MCP_Gefaehrte_Native.GetActorNumbers(ownHorse, companion)
    EndIf
    If horseNumbers.Length >= ActorNumberCount
        horseValues[0] = horseNumbers[0]
        If horseNumbers[9] != 0 && companion.Is3DLoaded()
            horseValues[1] = horseNumbers[10]
            horseValues[2] = horseNumbers[11]
        EndIf
    Else
        horseValues[0] = ownHorse.GetFormID()
        If ownHorse.Is3DLoaded() && companion.Is3DLoaded()
            horseValues[1] = ToMeters(ownHorse.GetDistance(companion))
            horseValues[2] = companion.GetHeadingAngle(ownHorse) as int
        EndIf
    EndIf
    horseValues[3] = ToNumber(IsRideWanted())
    horseValues[4] = ToNumber(_isRideLocked)
    SKSE_HTTP.setIntArray(stateHandle, "horse", horseValues)
    SetStringSafely(stateHandle, "horse_name", ownHorse.GetDisplayName())
EndFunction

; ------------------------------------------------------------------------ run
; A character only runs if a package of the game tells it to: Actor.PathToReference, which does the walks of this mod,
; only ever walks. To run to a place the companion is put into the alias "Runner" of the run quest, and what it is to
; run to into the alias "Target": the travel package of that alias has "Run" as its preferred speed. The game only goes
; by that speed if the package also carries the flag "Preferred Speed" (0x2000), without it the companion walks.
; To keep up with someone (follow, catching up) the companion is put into the alias "Walker" of the lead quest instead:
; a follow package runs on its own when the one it follows is far ahead

; One of the two aliases of the run quest (RunAliasRunner or RunAliasTarget), or None if the quest is missing
ReferenceAlias Function GetRunAlias(int aliasId)
    If !_runQuest
        _runQuest = Game.GetFormFromFile(RunQuestFormId, OwnPluginFile) as Quest
    EndIf
    If !_runQuest
        Return None
    EndIf
    ; The quest starts with the game. In a save from before it existed it may not be running yet
    If !_runQuest.IsRunning()
        _runQuest.Start()
    EndIf
    Return _runQuest.GetAlias(aliasId) as ReferenceAlias
EndFunction

; The first stretch of a walk: the companion runs to runTarget, whatever that is, with the travel package of the run quest
Function StartRunningTo(Actor companion, ObjectReference runTarget)
    ReferenceAlias runnerAlias = GetRunAlias(RunAliasRunner)
    ReferenceAlias targetAlias = GetRunAlias(RunAliasTarget)
    If !runnerAlias || !targetAlias
        Return
    EndIf
    targetAlias.ForceRefTo(runTarget)
    runnerAlias.ForceRefTo(companion)
    companion.EvaluatePackage()
    _runMode = RunModeWalk
EndFunction

; Only call this if the companion follows nobody because of follow with a target (_hasLeader)
Function StartRunningAfter(Actor companion, ObjectReference runTarget, int runMode)
    ReferenceAlias walkerAlias = GetLeadAlias(LeadAliasWalker)
    ReferenceAlias leaderAlias = GetLeadAlias(LeadAliasLeader)
    If !walkerAlias || !leaderAlias
        Return
    EndIf
    leaderAlias.ForceRefTo(runTarget)
    walkerAlias.ForceRefTo(companion)
    companion.EvaluatePackage()
    _runMode = runMode
EndFunction

; Takes the companion out of the lead quest again, if it is only in there for running
Function StopRunning()
    If _runMode == RunModeNone
        Return
    EndIf
    If _runMode == RunModeWalk
        ; The first stretch of a walk runs with the run quest
        _runMode = RunModeNone
        ReferenceAlias runnerAlias = GetRunAlias(RunAliasRunner)
        ReferenceAlias targetAlias = GetRunAlias(RunAliasTarget)
        If runnerAlias && targetAlias
            Actor runner = runnerAlias.GetActorReference()
            runnerAlias.Clear()
            targetAlias.Clear()
            If runner
                runner.EvaluatePackage()
            EndIf
        EndIf
        Return
    EndIf
    _runMode = RunModeNone
    If _hasLeader
        ; follow with a target has taken the aliases over
        Return
    EndIf
    ReferenceAlias walkerAlias = GetLeadAlias(LeadAliasWalker)
    ReferenceAlias leaderAlias = GetLeadAlias(LeadAliasLeader)
    If !walkerAlias || !leaderAlias
        Return
    EndIf
    Actor walker = walkerAlias.GetActorReference()
    walkerAlias.Clear()
    leaderAlias.Clear()
    If walker
        walker.EvaluatePackage()
    EndIf
EndFunction

; run in a command that just did what it says. Returns what to add to the result for the AI
string Function StartRunning(Actor companion, string actionName)
    If IsRideWanted()
        ; In the saddle the riding packages set the pace (see DoRideMove)
        Return ""
    EndIf
    If !GetLeadAlias(LeadAliasWalker) || !GetLeadAlias(LeadAliasLeader) || !GetRunAlias(RunAliasRunner) || !GetRunAlias(RunAliasTarget)
        Return " But the game mod is missing its quests for running, so you walk."
    EndIf
    If actionName == ACTION_FOLLOW
        If _hasLeader
            ; Whoever follows a character other than the player runs whenever that is needed already
            Return ""
        EndIf
        If IsRideWanted() || companion.IsOnMount()
            ; On horseback the riding package sets the pace
            Return ""
        EndIf
        StartRunningAfter(companion, Game.GetPlayer(), RunModeFollow)
        Return " You run to keep up, until your next command."
    EndIf
    If (actionName == ACTION_MOVE_TO || actionName == ACTION_MOVE || actionName == ACTION_ENTER || actionName == ACTION_LEAD) && _walkTarget
        _isRunWanted = true
        ; lead: every stretch after a wait for the player is run as well
        _isLeadRun = actionName == ACTION_LEAD
        Return " You run there."
    EndIf
    Return ""
EndFunction

; The first stretch of a walk that is to be run: the companion runs until it is within RunNearUnits of walkTarget
; (or does not get on), then OnWalkRequested walks the rest as always. shownTarget: the character a marker of move_to
; stands in front of, or None. This call only comes back when the running is over
Function RunNear(Actor companion, ObjectReference walkTarget, ObjectReference shownTarget, int ownWalkNumber)
    If _hasLeader || !companion.Is3DLoaded()
        Return
    EndIf
    float startDistance = companion.GetDistance(walkTarget)
    If startDistance <= RunNearUnits
        Return
    EndIf
    StartRunningTo(companion, walkTarget)
    If _runMode != RunModeWalk
        AddReport("You could not run there, so you walk: the game mod is missing its quest for running. It has to be built and installed again.")
        Return
    EndIf
    If _runMode != RunModeWalk
        Return
    EndIf
    float lastDistance = startDistance
    int stallCount = 0
    bool isRunOver = false
    While !isRunOver
        Utility.Wait(RunCheckSeconds)
        If ownWalkNumber != _walkNumber || _runMode != RunModeWalk
            ; A newer command has taken over and has ended the running already (see EndWalk)
            Return
        EndIf
        float nowDistance = companion.GetDistance(walkTarget)
        If nowDistance <= RunNearUnits
            isRunOver = true
        ElseIf lastDistance - nowDistance < RunProgressUnits
            stallCount += 1
            If stallCount >= RunStallChecks
                isRunOver = true
                ; The walk watch may start this walk again. Then it is walked from the beginning
                _isRunWanted = false
                If startDistance - nowDistance < RunProgressUnits
                    AddReport("You could not run there, so you walk: you did not get going within a few seconds (something in the way, or no path the game finds).")
                EndIf
            EndIf
        Else
            stallCount = 0
        EndIf
        lastDistance = nowDistance
    EndWhile
    StopRunning()
EndFunction

; Raised by StartLoop. Looks again and again whether the companion has fallen behind the player (see CheckCatchUp).
; numArg is the number of this watch: a newer one (after loading a game) makes this one end
Event OnFollowWatchRequested(string eventName, string strArg, float numArg, Form sender)
    int ownWatchNumber = numArg as int
    int watchRound = 0
    While ownWatchNumber == _followWatchNumber
        Utility.Wait(FollowWatchSeconds)
        If ownWatchNumber == _followWatchNumber
            watchRound += 1
            Actor watched = GetCompanion()
            ; Whoever follows the player at the moment is the one whose own sentences are cut off. Looking every
            ; second makes a change of follower count at once, also while the AI asks for no state
            UpdateMutedSpeaker(watched)
            CheckCatchUp()
            UpdateSneak(watched)
            UpdatePassive(watched)
            UpdateRideCalm(watched)
            UpdateHold(watched)
            UpdateCover(watched)
            ; Every question to the game costs the script a picture of the game, and all of this together took about
            ; as long as the second between two rounds. So what can wait a moment longer only runs every other round
            If watchRound % 2 == 0
                UpdatePlayersHorse()
                CheckRideWithPlayer()
            Else
                CheckFavoriteGear(watched)
                UpdateAutoHeal(watched)
            EndIf
            ; The plugin learns who the companion is, and keeps what has no event of the game (see TickEvents)
            If _nativeVersion >= NativeVersionWithWatch
                KI_MCP_Gefaehrte_Native.TickWatch(watched, IsFollowingPlayer(watched))
                If watchRound % HorseWatchRounds == 0
                    KI_MCP_Gefaehrte_Native.SetWatchedHorses(GetOwnHorse(), GetPlayersHorse())
                EndIf
            ElseIf _nativeVersion >= NativeVersionWithEvents
                KI_MCP_Gefaehrte_Native.TickEvents(watched)
            EndIf
        EndIf
    EndWhile
EndEvent

; Whether the companion is to follow the player right now: nothing it was told keeps it somewhere else. Asks the
; game nothing. Whether it waits, fights or rides, the plugin sees itself (see TickWatch)
bool Function IsFollowingPlayer(Actor companion)
    If !companion || _hasLeader || _walkTarget || _seat || _isHolding || _isLeading || _isLooting || _isMounting
        Return false
    EndIf
    Return _fleeingActor != companion && !_rideTarget && !_isRideHolding && !_rideLeader
EndFunction

; ---------------------------------------------------------------------- sneak
; The game makes a follower sneak exactly when the player sneaks: that comes with being the player's "teammate"
; (Actor.SetPlayerTeammate), and it overrules a script within a moment. In the game a companion that was told to
; sneak or to stand up by the switch of the game (Actor.StartSneaking) again and again twitched up and down once a
; second, both ways. So nothing is repeated any more:
; - While the player does what the companion is to do anyway, the companion stays a teammate and the game does the rest.
; - While the player does something else, the companion is taken out of being a teammate, so that the game stops
;   putting it in line with the player, and it is forced into or out of sneaking once: with the console command
;   SetForceSneak through the SKSE plugin, or with the switch of the game if the plugin is too old.
; The follow watch looks once a second whether the player has changed, and so does the key the player sneaks with.
; While it is no teammate the companion does not draw its weapon with the player, and what it does wrong is not the
; player's crime. It still follows and fights as before: that comes from the follower quest of the game

; Forces the companion into or out of sneaking, once
Function ForceSneak(Actor companion, bool shouldSneak)
    If _nativeVersion >= NativeVersionWithActions
        KI_MCP_Gefaehrte_Native.SetForceSneak(companion, shouldSneak)
    ElseIf companion.IsSneaking() != shouldSneak
        ; The game has one call for both ways: it switches
        companion.StartSneaking()
    EndIf
EndFunction

; Gives a character back to the game: nothing is forced any more, and it is a teammate again if it was taken out of
; that and still follows the player (isFollower)
Function ReleaseSneak(Actor sneaker, bool isFollower)
    bool wasCleared = _isTeammateCleared
    _isTeammateCleared = false
    _sneakActor = None
    If !sneaker
        Return
    EndIf
    If _nativeVersion >= NativeVersionWithActions
        KI_MCP_Gefaehrte_Native.SetForceSneak(sneaker, false)
    EndIf
    If wasCleared && isFollower
        sneaker.SetPlayerTeammate(true)
    EndIf
EndFunction

; Called once a second by the follow watch, when the player presses the key for sneaking, and by the command sneak:
; makes sure that the companion is a teammate exactly while the player does what the companion is to do
Function UpdateSneak(Actor companion)
    ; Another follower than the one sneak was set for (or none at all): the one from before is let go. The game has
    ; taken it out of being a teammate itself when it was sent away
    If _sneakActor && _sneakActor != companion
        ReleaseSneak(_sneakActor, false)
        _sneakMode = SneakModeAuto
    EndIf
    If !companion || _sneakMode == SneakModeAuto || companion.IsDead()
        Return
    EndIf
    bool shouldSneak = _sneakMode == SneakModeOn
    If Game.GetPlayer().IsSneaking() == shouldSneak
        If _isTeammateCleared
            _isTeammateCleared = false
            companion.SetPlayerTeammate(true)
        EndIf
    ElseIf !_isTeammateCleared
        _isTeammateCleared = true
        _sneakActor = companion
        companion.SetPlayerTeammate(false)
        ForceSneak(companion, shouldSneak)
    EndIf
EndFunction

; The player pressed the key for sneaking: what the companion has to do about it is done at once, not a second later
Event OnControlDown(string control)
    If control == SneakControl && _sneakMode != SneakModeAuto
        Utility.Wait(SneakControlSeconds)
        UpdateSneak(GetCompanion())
    EndIf
EndEvent

; passive: on (anything but PASSIVE_OFF) or off. Returns the text for the AI
string Function SetPassive(Actor companion, string wanted)
    If wanted == PASSIVE_OFF
        If !_isPassive
            Return "You were not holding back: you attack enemies of your own accord, as always."
        EndIf
        ReleasePassive()
        Return "You attack enemies of your own accord again."
    EndIf
    bool isFullWanted = wanted == PASSIVE_FULL
    If isFullWanted && (!GetCalmAlias(CalmAliasCalm) || !GetCalmAlias(CalmAliasLeader))
        Return "The game mod is missing its quest for passive with 'full'. The mod has to be built and installed again. passive with 'on' still works."
    EndIf
    bool wasPassive = _isPassive && _passiveActor == companion
    If wasPassive && isFullWanted == _isCalm
        If _isCalm
            Return "You do not fight at all already. That holds until passive with 'on' or 'off', or until you are told to attack."
        EndIf
        Return "You are holding back already. That holds until passive with 'off'."
    EndIf
    If !wasPassive
        ; Someone else was held back before: that one gets its own way back first
        ReleasePassive()
        _aggressionBefore = companion.GetBaseActorValue(AggressionValue)
        companion.SetActorValue(AggressionValue, 0.0)
        _passiveActor = companion
        _isPassive = true
    EndIf
    If isFullWanted
        StartCalm(companion)
        Return "You do not fight at all now: you start no fight and you do not fight back either, not even when you are hit. In a fight you keep close to the player. On your horse, riding after the player, you are meant to stay in the saddle when a fight begins: that is new and still being tested. This holds until passive with 'on' (you defend yourself again) or 'off', or until you are told to attack."
    EndIf
    If _isCalm
        EndCalm()
        Return "You defend yourself again: you still start no fight of your own accord, but if you or the player are attacked, you fight back. This holds until passive with 'off'."
    EndIf
    Return "You hold back now: you follow as always, but start no fight of your own accord. If you or the player are attacked, you fight back, and 'attack' with a target still works. This holds until passive with 'off'."
EndFunction

; Gives the character that was held back the aggression it had before
Function ReleasePassive()
    EndCalm()
    Actor heldBack = _passiveActor
    bool wasPassive = _isPassive
    _isPassive = false
    _passiveActor = None
    If wasPassive && heldBack
        heldBack.SetActorValue(AggressionValue, _aggressionBefore)
    EndIf
EndFunction

; passive with "full": the quest whose package keeps the companion from fighting (see CalmQuestFormId)
ReferenceAlias Function GetCalmAlias(int aliasId)
    If !_calmQuest
        _calmQuest = Game.GetFormFromFile(CalmQuestFormId, OwnPluginFile) as Quest
    EndIf
    If !_calmQuest
        Return None
    EndIf
    If !_calmQuest.IsRunning()
        _calmQuest.Start()
    EndIf
    Return _calmQuest.GetAlias(aliasId) as ReferenceAlias
EndFunction

; Only call this after GetCalmAlias found both aliases. A spot the companion held is given up, a fight is ended
Function StartCalm(Actor companion)
    EndHold()
    GetCalmAlias(CalmAliasLeader).ForceRefTo(Game.GetPlayer())
    GetCalmAlias(CalmAliasCalm).ForceRefTo(companion)
    _isCalm = true
    companion.StopCombat()
    companion.EvaluatePackage()
    UpdateRideCalm(companion)
EndFunction

Function EndCalm()
    If !_isCalm
        Return
    EndIf
    _isCalm = false
    EndRideCalm()
    ReferenceAlias calmAlias = GetCalmAlias(CalmAliasCalm)
    ReferenceAlias leaderAlias = GetCalmAlias(CalmAliasLeader)
    If !calmAlias || !leaderAlias
        Return
    EndIf
    Actor calmed = calmAlias.GetActorReference()
    calmAlias.Clear()
    leaderAlias.Clear()
    If calmed
        calmed.EvaluatePackage()
    EndIf
EndFunction

; Called once a second by the follow watch: if another character follows the player now (or none), the one that
; was held back gets its own way back. Costs no question to the game while nothing has changed
Function UpdatePassive(Actor companion)
    If _isPassive && _passiveActor != companion
        ReleasePassive()
    EndIf
EndFunction

; Called after a save was loaded: the aggression is set again, in case the game did not keep it
Function KeepPassive()
    If _isPassive && _passiveActor
        _passiveActor.SetActorValue(AggressionValue, 0.0)
    EndIf
EndFunction

ReferenceAlias Function GetHoldAlias(int aliasId)
    If !_holdQuest
        _holdQuest = Game.GetFormFromFile(HoldQuestFormId, OwnPluginFile) as Quest
    EndIf
    If !_holdQuest
        Return None
    EndIf
    ; The quest starts with the game. In a save from before it existed it may not be running yet
    If !_holdQuest.IsRunning()
        _holdQuest.Start()
    EndIf
    Return _holdQuest.GetAlias(aliasId) as ReferenceAlias
EndFunction

; attack with "hold": returns why the companion cannot hold its spot, or "" if it can. Makes the marker for the
; spot when it is asked for the first time
string Function GetHoldProblem(Actor companion)
    If companion.IsOnMount() || IsRideWanted()
        Return "You sit on your horse, and from the saddle you cannot hold a spot. Get off with dismount first, or attack without '" + ATTACK_HOLD + "'."
    EndIf
    If !GetHoldAlias(HoldAliasHolder) || !GetHoldAlias(HoldAliasSpot)
        Return "The game mod is missing its quest for holding a spot. The mod has to be built and installed again. An attack without '" + ATTACK_HOLD + "' lets you run to the target as before."
    EndIf
    If !_holdMarker
        Form markerBase = Game.GetForm(XMarkerFormId)
        If markerBase
            _holdMarker = companion.PlaceAtMe(markerBase)
        EndIf
    EndIf
    If !_holdMarker
        Return "The game mod could not mark the spot to hold."
    EndIf
    Return ""
EndFunction

bool Function IsRangedItemType(int itemType)
    Return itemType == ItemTypeBow || itemType == ItemTypeStaff || itemType == ItemTypeSpell || itemType == ItemTypeCrossbow
EndFunction

; Whether the companion has something in a hand that reaches far (0 = the left hand, 1 = the right hand)
bool Function HoldsRangedWeapon(Actor companion)
    Return IsRangedItemType(companion.GetEquippedItemType(0)) || IsRangedItemType(companion.GetEquippedItemType(1))
EndFunction

; Only call this after GetHoldProblem said that it can be done. The marker goes to where the companion stands, and
; the package of the hold quest keeps the companion there for as long as it fights
string Function StartHoldAttack(Actor companion, Actor target)
    ; Following someone else than the player ends as well: the companion stays at its spot after the fight
    StopFollowingLeader()
    ; From a cover the companion fights on from that cover, and still changes it by itself when it is attacked there
    bool isFromCover = _isCovering && _isHolding && _holdActor == companion
    If !isFromCover
        _isCovering = false
        _holdMarker.MoveTo(companion)
        GetHoldAlias(HoldAliasSpot).ForceRefTo(_holdMarker)
        GetHoldAlias(HoldAliasHolder).ForceRefTo(companion)
    EndIf
    _holdActor = companion
    _isHolding = true
    ; Waiting as after 'wait': a companion that follows would run back to the player as soon as the fight is over
    SetWaiting(companion, true)
    companion.StartCombat(target)
    string rangeNote = ""
    If !HoldsRangedWeapon(companion)
        rangeNote = " You hold no bow, crossbow, staff or spell right now: if you have nothing with you that reaches that far, the game lets you run to the target all the same. Then equip a bow first."
    EndIf
    If isFromCover
        Return "You attack " + target.GetDisplayName() + " from your cover and keep to it. If you are hit there or an enemy comes close, you still run to the next cover by yourself." + rangeNote
    EndIf
    Return "You stay where you stand and attack " + target.GetDisplayName() + " from here. You keep to this spot, in this fight and after it, until a command sends you somewhere: 'follow' brings you back to the player." + rangeNote
EndFunction

; Which commands end holding a spot: those that send the companion somewhere. Standing, speaking, turning and
; ending the fight do not: attacked again, the companion goes on fighting from its spot
bool Function IsHoldEndingAction(string actionName)
    If actionName == ACTION_FOLLOW || actionName == ACTION_ATTACK || actionName == ACTION_FLEE || actionName == ACTION_MOVE_TO || actionName == ACTION_MOVE || actionName == ACTION_ENTER || actionName == ACTION_LEAD
        Return true
    EndIf
    If actionName == ACTION_LOOT || actionName == ACTION_PICK_UP || actionName == ACTION_SIT || actionName == ACTION_SLEEP || actionName == ACTION_MAKE_ROOM || actionName == ACTION_MOUNT
        Return true
    EndIf
    Return actionName == ACTION_BUY || actionName == ACTION_SELL
EndFunction

; The companion no longer keeps to its spot in a fight. Costs no question to the game while it held none
Function EndHold()
    _isCovering = false
    If !_isHolding
        Return
    EndIf
    _isHolding = false
    Actor holder = _holdActor
    _holdActor = None
    ReferenceAlias holderAlias = GetHoldAlias(HoldAliasHolder)
    If holderAlias
        holderAlias.Clear()
    EndIf
    If holder
        holder.EvaluatePackage()
    EndIf
EndFunction

; Called once a second by the follow watch: if another character follows the player now (or none), the one that
; held its spot is let go. Costs no question to the game while nothing has changed
Function UpdateHold(Actor companion)
    If _isHolding && _holdActor != companion
        EndHold()
    EndIf
EndFunction

; sight: asks the plugin how far the viewer sees and returns what it tells (see UpdateSight). An empty list if the
; plugin is too old or the viewer is not in the loaded area. Sets _sightMeters
int[] Function ReadSight(Actor viewer)
    int[] nothing
    _sightMeters = 0
    If !viewer || _nativeVersion < NativeVersionWithSightRange || !viewer.Is3DLoaded()
        Return nothing
    EndIf
    int[] sight = KI_MCP_Gefaehrte_Native.UpdateSight(viewer, viewer.GetLightLevel() as int)
    If sight.Length > 0
        _sightMeters = sight[0]
    EndIf
    Return sight
EndFunction

; heights: adds how much higher or lower than the viewer the characters and things stand that this state lists.
; Called by both ways of building a state, after the last list that is measured from the viewer. One question to the plugin
Function AddHeightsToState(int stateHandle, Actor viewer)
    If !viewer || _nativeVersion < NativeVersionWithHeights
        Return
    EndIf
    int[] heightNumbers = KI_MCP_Gefaehrte_Native.TakeHeights(viewer)
    If heightNumbers.Length > 0
        SKSE_HTTP.setIntArray(stateHandle, "heights", heightNumbers)
    EndIf
EndFunction

; view: adds the picture in front of the companion to a state, if the last report_state asked for one. Costs no
; question to the game otherwise. Called by both ways of building a state, and uses up what was asked for
Function AddViewToState(int stateHandle, Actor companion)
    int viewColumns = _wantedViewColumns
    int viewRows = _wantedViewRows
    _wantedViewColumns = 0
    _wantedViewRows = 0
    If viewColumns <= 0 || viewRows <= 0 || !companion || _nativeVersion < NativeVersionWithView
        Return
    EndIf
    int[] viewNumbers = KI_MCP_Gefaehrte_Native.GetView(companion, viewColumns, viewRows, ViewDegrees)
    If viewNumbers.Length == 0
        Return
    EndIf
    SKSE_HTTP.setIntArray(stateHandle, "view", viewNumbers)
    string[] viewNames = KI_MCP_Gefaehrte_Native.GetViewNames()
    If viewNames.Length > 0
        SKSE_HTTP.setStringArray(stateHandle, "view_names", viewNames)
    EndIf
EndFunction

; Asks the plugin for cover and waits for what it finds. Returns the list of TakeCoverResult, or an empty list if
; the search could not be started or the game did not answer in time
float[] Function FindCoverSpot(Actor companion, bool mustMove)
    float[] nothing
    If !KI_MCP_Gefaehrte_Native.RequestCover(companion, CoverRadiusMeters, CoverEnemyMeters, mustMove)
        Return nothing
    EndIf
    int tries = 0
    While tries < CoverResultTries
        Utility.Wait(CoverResultWaitSeconds)
        float[] spot = KI_MCP_Gefaehrte_Native.TakeCoverResult()
        If spot.Length >= CoverValueCount
            Return spot
        EndIf
        tries += 1
    EndWhile
    Return nothing
EndFunction

; cover. Only call this after GetHoldProblem said that the companion can hold a spot. Sets _isCoverOk
string Function StartCover(Actor companion)
    _isCoverOk = false
    float[] spot = FindCoverSpot(companion, false)
    If spot.Length < CoverValueCount
        Return "The game did not answer the search for cover. Try 'cover' again."
    EndIf
    int found = spot[CoverPlaceOfResult] as int
    int enemyCount = spot[CoverPlaceOfEnemies] as int
    If found == CoverResultNoEnemy
        Return "There is no enemy around to take cover from."
    EndIf
    If found == CoverResultNone
        Return "There is no spot within about " + CoverRadiusMeters + " meters that is out of sight of the " + enemyCount + " enemies around and at least " + CoverEnemyMeters + " meters away from each of them. You stay as you are. flee takes you away from them, move_to and move take you somewhere else to try again."
    EndIf
    If found != CoverResultFound && found != CoverResultHere
        Return "The game mod cannot look for cover here: it does not get at the walls or at the walkable ground of this place."
    EndIf
    _isCoverOk = true
    ; As for every command that sends the companion somewhere: what it was doing ends
    TakeFollowAgain()
    EndWalk()
    StopFleeing()
    StopFollowingLeader()
    StandUp()
    StopGesture(companion)
    _coverMoveCount = 0
    _isCoverStayTold = false
    TakeCover(companion, spot)
    If found == CoverResultHere
        Return "You are in cover where you stand: none of the " + enemyCount + " enemies around can see you here. You keep to this spot until a command sends you somewhere ('follow' brings you back to the player). If you are hit here or an enemy that sees you comes close, you run to the next cover by yourself and are told."
    EndIf
    Return "You run to cover about " + ToMeters(companion.GetDistance(_holdMarker)) + " meters away, out of sight of the " + enemyCount + " enemies around, and keep to it until a command sends you somewhere ('follow' brings you back to the player). If you are hit there or an enemy that sees you comes close, you run to the next cover by yourself and are told. Your next STATE tells you if you did not get there."
EndFunction

; Makes the spot of a search the one the companion keeps to, and sends the companion there if it is not there yet
Function TakeCover(Actor companion, float[] spot)
    ; First into the place the companion is in, then to the spot itself
    _holdMarker.MoveTo(companion)
    If (spot[CoverPlaceOfResult] as int) == CoverResultFound
        _holdMarker.SetPosition(spot[CoverPlaceOfEast], spot[CoverPlaceOfNorth], spot[CoverPlaceOfHeight])
    EndIf
    GetHoldAlias(HoldAliasSpot).ForceRefTo(_holdMarker)
    GetHoldAlias(HoldAliasHolder).ForceRefTo(companion)
    _holdActor = companion
    _isHolding = true
    _isCovering = true
    _isCoverFresh = true
    _coverMovedAt = Utility.GetCurrentRealTime()
    ; Waiting as after 'wait': a companion that follows would run back to the player
    SetWaiting(companion, true)
    If (spot[CoverPlaceOfResult] as int) != CoverResultFound
        Return
    EndIf
    _isCoverWalk = true
    _isRunWanted = true
    _walkTarget = _holdMarker
    StartWalk()
EndFunction

; Called once a second by the follow watch. Costs no question to the game unless the companion stands in a cover:
; then the plugin is asked whether the companion has to leave it
Function UpdateCover(Actor companion)
    If !_isCovering
        Return
    EndIf
    If !_isHolding || _holdActor != companion || !companion
        _isCovering = false
        Return
    EndIf
    ; On its way to a cover the companion is not sent to another one
    If _walkTarget || _nativeVersion < NativeVersionWithCover
        Return
    EndIf
    bool isFirst = _isCoverFresh
    _isCoverFresh = false
    string threat = KI_MCP_Gefaehrte_Native.GetCoverThreat(companion, CoverNearMeters, isFirst)
    If threat == ""
        Return
    EndIf
    ; The time counts from the start of the game, so after loading a save it may lie before the last change
    float sinceMove = Utility.GetCurrentRealTime() - _coverMovedAt
    If sinceMove >= 0.0 && sinceMove < CoverMoveSeconds
        Return
    EndIf
    ChangeCover(companion, threat)
EndFunction

; The companion was hit in its cover or an enemy came close: it runs to the next cover, and the AI is told
Function ChangeCover(Actor companion, string threat)
    _coverMovedAt = Utility.GetCurrentRealTime()
    If _coverMoveCount >= CoverMoveLimit
        If !_isCoverStayTold
            _isCoverStayTold = true
            AddReport("In your cover " + threat + " again, and you have changed your cover " + CoverMoveLimit + " times already. You stay where you are from now on. flee, attack and follow are yours to call.")
        EndIf
        Return
    EndIf
    float[] spot = FindCoverSpot(companion, true)
    ; A command may have taken over while the plugin was looking
    If !_isCovering || !_isHolding || _holdActor != companion || _walkTarget
        Return
    EndIf
    If spot.Length < CoverValueCount || (spot[CoverPlaceOfResult] as int) != CoverResultFound
        If !_isCoverStayTold
            _isCoverStayTold = true
            AddReport("In your cover " + threat + ", but there is no other spot around that your enemies cannot see. You stay where you are. flee, attack and follow are yours to call.")
        EndIf
        Return
    EndIf
    _coverMoveCount += 1
    EndWalk()
    TakeCover(companion, spot)
    AddReport("In your cover " + threat + ", so you run to the next cover, about " + ToMeters(companion.GetDistance(_holdMarker)) + " meters away.")
EndFunction

; Called after a save was loaded: what was forced is forced again, in case the game did not keep it
Function KeepSneakMode()
    Actor companion = GetCompanion()
    If companion && _sneakMode != SneakModeAuto && companion == _sneakActor
        ForceSneak(companion, _sneakMode == SneakModeOn)
    EndIf
    UpdateSneak(companion)
EndFunction

; sneak: on, off, or auto (anything else). Returns the text for the AI
string Function SetSneakMode(Actor companion, string wanted)
    If wanted == SNEAK_ON || wanted == SNEAK_OFF
        bool shouldSneak = wanted == SNEAK_ON
        ; A companion that was taken out of being a teammate for the other way goes back first
        If _isTeammateCleared && _sneakActor == companion
            _isTeammateCleared = false
            companion.SetPlayerTeammate(true)
        EndIf
        _sneakMode = SneakModeOff
        If shouldSneak
            _sneakMode = SneakModeOn
        EndIf
        _sneakActor = companion
        ForceSneak(companion, shouldSneak)
        UpdateSneak(companion)
        Utility.Wait(SneakCheckSeconds)
        string modeText = "You walk upright now, also while the player sneaks, until sneak with 'on' or 'auto'."
        If shouldSneak
            modeText = "You sneak now, whatever the player does, until sneak with 'off' or 'auto'. Speak with 'quiet' while you sneak."
        EndIf
        If companion.IsSneaking() == shouldSneak
            Return modeText
        EndIf
        Return modeText + " The game has not done it yet, though (it does not while you fight, sit, swim or ride). STATE shows 'sneaking' while you do."
    EndIf
    _sneakMode = SneakModeAuto
    ReleaseSneak(companion, true)
    If Game.GetPlayer().IsSneaking()
        Return "You sneak whenever the player sneaks again. The player sneaks at the moment, so you do too."
    EndIf
    Return "You sneak whenever the player sneaks again. The player walks upright at the moment, so you do too."
EndFunction

; Tells the SKSE plugin whose own sentences of the game it is to cut off: the follower of the moment if the server
; wants that (setting mute_game_lines), otherwise nobody. Without a follower nobody is muted,
; and a follower that was sent away speaks as always again
Function UpdateMutedSpeaker(Actor companion)
    If _nativeVersion < NativeVersionWithMute
        Return
    EndIf
    If _isMuteWanted
        KI_MCP_Gefaehrte_Native.SetMutedSpeaker(companion)
    Else
        KI_MCP_Gefaehrte_Native.SetMutedSpeaker(None)
    EndIf
EndFunction

; follow: a companion that follows the player and has fallen behind by more than CatchUpStartUnits runs
; until it has caught up, without anybody telling it to
Function CheckCatchUp()
    Actor companion = GetCompanion()
    If !companion
        Return
    EndIf
    Actor player = Game.GetPlayer()
    If _runMode == RunModeCatchUp
        If IsWaiting(companion) || companion.IsInCombat() || !companion.Is3DLoaded() || companion.GetDistance(player) <= CatchUpDoneUnits
            StopRunning()
        EndIf
        Return
    EndIf
    If _runMode != RunModeNone || _hasLeader || _walkTarget || _seat || _fleeingActor == companion
        Return
    EndIf
    ; A rider is brought along by its riding package. The package for catching up would pull it off the horse
    If IsRideWanted() || companion.IsOnMount()
        Return
    EndIf
    If companion.IsDead() || !companion.Is3DLoaded() || IsWaiting(companion) || companion.IsInCombat() || companion.GetSitState() != 0
        Return
    EndIf
    If companion.GetDistance(player) > CatchUpStartUnits
        StartRunningAfter(companion, player, RunModeCatchUp)
    EndIf
EndFunction

; ----------------------------------------------------------------------- walk
; move_to: the companion walks to a character or a thing and waits there. loot walks the same way.
; sit does not: there the package of the sit quest does the walking (see OnSitRequested)

; Starts the walk to _walkTarget, and the watch over it. Called by DoCommand and StartLoot
Function StartWalk()
    _walkRestartCount = 0
    SendModEvent(EVENT_WALK, "", _walkNumber as float)
    SendModEvent(EVENT_WALK_WATCH, "", _walkNumber as float)
EndFunction

; Raised by StartWalk. numArg is the number of the command that asked for the walk
Event OnWalkRequested(string eventName, string strArg, float numArg, Form sender)
    int ownWalkNumber = numArg as int
    Actor companion = GetCompanion()
    ObjectReference walkTarget = _walkTarget
    If ownWalkNumber != _walkNumber || !companion || !walkTarget
        Return
    EndIf
    bool isLootWalk = _isLootWalk
    bool isEnterWalk = _isEnterWalk
    bool isRoomWalk = _isRoomWalk
    ObjectReference shownTarget = _walkShownTarget
    Form lootItem = _lootItem
    ; The command has just told the companion to wait. The game gets a moment to be done with that,
    ; because a walk that was started right away sometimes never began
    Utility.Wait(WalkStartPauseSeconds)
    If ownWalkNumber != _walkNumber
        Return
    EndIf
    ; run: the first stretch is run, with the package of the lead quest (see RunNear)
    If _isRunWanted
        RunNear(companion, walkTarget, shownTarget, ownWalkNumber)
        If ownWalkNumber != _walkNumber
            Return
        EndIf
    ElseIf _runMode == RunModeWalk
        ; A walk that was started again after its running did not get on
        StopRunning()
    EndIf
    ; This call only comes back when the companion has arrived, found no way or was sent somewhere else
    bool hasArrived = companion.PathToReference(walkTarget, WalkSpeed)
    If ownWalkNumber != _walkNumber
        ; A newer command has taken over in the meantime, or the watch has started the walk again
        Return
    EndIf
    ; What became of a walk of move_to or move is told while the walk still counts as going on. The server looks
    ; every second whether the companion is busy and how often something failed: if the walk were over first, the
    ; server would start the next command of a chain and then blame that one for the failure
    If !isLootWalk && !isEnterWalk
        If !isRoomWalk
            If _isCoverWalk
                If !hasArrived && !IsCloseEnough(companion, walkTarget, shownTarget)
                    AddFailReport("You did not reach your cover: you stopped about " + ToMeters(companion.GetDistance(walkTarget)) + " meters short of it. You hold the spot you stand on now, and your enemies may see you there.")
                    ; The spot to keep to is where the companion stands now, not one it cannot get to
                    walkTarget.MoveTo(companion)
                EndIf
            ElseIf !hasArrived && !IsCloseEnough(companion, walkTarget, shownTarget)
                string walkName = walkTarget.GetDisplayName()
                float walkDistance = companion.GetDistance(walkTarget)
                If shownTarget
                    walkName = shownTarget.GetDisplayName()
                    walkDistance = companion.GetDistance(shownTarget)
                EndIf
                AddFailReport("You did not get to " + walkName + ": you stopped about " + ToMeters(walkDistance) + " meters away from it.")
                Debug.Notification("AI companion: did not get to " + walkName)
            EndIf
        ElseIf _isMoveWalk
            ReportMoveWalk(companion)
        EndIf
    EndIf
    ; Taking the things takes a moment (see FinishLoot). The companion stays busy without a gap until that is over
    If isLootWalk
        _isLooting = true
    EndIf
    _walkTarget = None
    _walkShownTarget = None
    _isCoverWalk = false
    If isLootWalk
        _isLootWalk = false
        _lootItem = None
        FinishLoot(companion, walkTarget, lootItem, ownWalkNumber, hasArrived)
        Return
    EndIf
    If isRoomWalk
        _isRoomWalk = false
        bool isMoveWalk = _isMoveWalk
        _isMoveWalk = false
        float steppedX = companion.GetPositionX() - _roomStartX
        float steppedY = companion.GetPositionY() - _roomStartY
        float steppedUnits = Math.sqrt(steppedX * steppedX + steppedY * steppedY)
        If isMoveWalk
            ; Told already, before the walk was over (see ReportMoveWalk)
            Return
        EndIf
        If steppedUnits < RoomMovedUnits
            ; Something is in the way. The companion tries another side on its own before it gives up
            If TryOtherRoomDirection(companion, walkTarget)
                Return
            EndIf
            AddFailReport("You could not make room: something is in the way on every side you tried.")
            EndRoomHold(companion, ownWalkNumber, false)
            Return
        EndIf
        If _roomTryCount > 0
            AddReport("The way you wanted to step was blocked, so you stepped aside another way.")
        EndIf
        EndRoomHold(companion, ownWalkNumber, true)
        Return
    EndIf
    If isEnterWalk
        _isEnterWalk = false
        ; The game often counts the walk as failed although the companion stands in front of the door
        ; (see EnterReachUnits). Close enough is good enough
        float doorDistance = companion.GetDistance(walkTarget)
        If hasArrived || doorDistance <= EnterReachUnits
            FinishEntering(companion, walkTarget)
        Else
            AddFailReport("You did not get to the door: you stopped about " + ToMeters(doorDistance) + " meters away from it. Go closer with the player, or try 'enter' again.")
            Debug.Notification("AI companion: did not get to the door")
        EndIf
        Return
    EndIf
EndEvent

; move_to: whether the companion stands close enough to count as arrived, although the game says the walk failed
bool Function IsCloseEnough(Actor companion, ObjectReference walkTarget, ObjectReference shownTarget)
    If companion.GetDistance(walkTarget) <= WalkCloseUnits + GetHalfSize(walkTarget)
        Return true
    EndIf
    ; The spot in front of the target was not reached, but the target itself is close
    If !shownTarget
        Return false
    EndIf
    Return companion.GetDistance(shownTarget) <= WalkCloseUnits + _walkKeepUnits + GetHalfSize(shownTarget)
EndFunction

; Half of how long or wide a thing or a character is (a horse is longer than a person), 0 for a marker
float Function GetHalfSize(ObjectReference thing)
    float size = thing.GetLength()
    If thing.GetWidth() > size
        size = thing.GetWidth()
    EndIf
    Return size * 0.5
EndFunction

; move: tells the AI if the companion stopped short of the spot. Most of the way counts as done, less as failed
Function ReportMoveWalk(Actor companion)
    float steppedX = companion.GetPositionX() - _roomStartX
    float steppedY = companion.GetPositionY() - _roomStartY
    float steppedUnits = Math.sqrt(steppedX * steppedX + steppedY * steppedY)
    If steppedUnits >= _moveWantedUnits - MoveShortUnits
        Return
    EndIf
    string shortText = "You only got about " + ToMeters(steppedUnits) + " of the " + ToMeters(_moveWantedUnits) + " meters you wanted to walk: something is in the way there."
    If steppedUnits >= _moveWantedUnits * MoveEnoughPart
        AddReport(shortText)
    Else
        AddFailReport(shortText)
    EndIf
EndFunction

; Raised together with the walk. In the game a walk sometimes never started: the companion stood still,
; and the call in OnWalkRequested never came back, so the state said "walking to" for good.
; So this looks after a few seconds whether the companion got going. If not, a walk of move_to is started again
; and given up after WalkRestarts tries. A walk of loot is given up at once (after LootWatchSeconds):
; the companion then takes the things from where it stands
Event OnWalkWatchRequested(string eventName, string strArg, float numArg, Form sender)
    int ownWalkNumber = numArg as int
    Actor companion = GetCompanion()
    ObjectReference walkTarget = _walkTarget
    If ownWalkNumber != _walkNumber || !companion || !walkTarget
        Return
    EndIf
    float startX = companion.GetPositionX()
    float startY = companion.GetPositionY()
    If _isLootWalk
        Utility.Wait(LootWatchSeconds)
    Else
        Utility.Wait(WalkStartPauseSeconds + WalkWatchSeconds)
    EndIf
    If ownWalkNumber != _walkNumber || _walkTarget != walkTarget
        ; The walk is over, or a newer command has taken over
        Return
    EndIf
    float movedX = companion.GetPositionX() - startX
    float movedY = companion.GetPositionY() - startY
    If movedX * movedX + movedY * movedY >= WalkStartedUnits * WalkStartedUnits
        Return
    EndIf

    ; The companion has not moved. The walk that hangs finds a new number if it ever comes back, and stays silent
    _walkNumber += 1
    ; Stepping out of the way is not started again either: the companion tries another side instead (see below)
    bool isStepAside = _isRoomWalk && !_isMoveWalk
    If !_isLootWalk && !isStepAside && _walkRestartCount < WalkRestarts
        _walkRestartCount += 1
        companion.EvaluatePackage()
        SendModEvent(EVENT_WALK, "", _walkNumber as float)
        SendModEvent(EVENT_WALK_WATCH, "", _walkNumber as float)
        Return
    EndIf
    If _isLootWalk
        _isLooting = true
    EndIf
    _walkTarget = None
    ObjectReference shownTarget = _walkShownTarget
    _walkShownTarget = None
    ; A run that was part of this walk is given up with it. Without this the companion would keep the package for running
    _isRunWanted = false
    StopRunning()
    If _isLootWalk
        Form lootItem = _lootItem
        _isLootWalk = false
        _lootItem = None
        FinishLoot(companion, walkTarget, lootItem, _walkNumber, false)
        Return
    EndIf
    If _isEnterWalk
        ; The walk never started. The companion goes through the door from where it stands
        _isEnterWalk = false
        FinishEntering(companion, walkTarget)
        Return
    EndIf
    If _isRoomWalk
        _isRoomWalk = false
        If _isMoveWalk
            _isMoveWalk = false
            AddFailReport("You did not get going: there seems to be no way in that direction. Try another one.")
        ElseIf !TryOtherRoomDirection(companion, walkTarget)
            AddFailReport("You could not make room: you did not get going on any side you tried.")
            EndRoomHold(companion, _walkNumber, false)
        EndIf
        Return
    EndIf
    string walkName = walkTarget.GetDisplayName()
    If shownTarget
        walkName = shownTarget.GetDisplayName()
    EndIf
    If _isCoverWalk
        _isCoverWalk = false
        AddFailReport("You did not get going towards your cover. You hold the spot you stand on now. Try 'cover' again, or 'follow'.")
        walkTarget.MoveTo(companion)
        Return
    EndIf
    AddFailReport("You did not get going towards " + walkName + ". Try 'move_to' again, or 'follow'.")
    Debug.Notification("AI companion: did not get going towards " + walkName)
EndEvent

; A walk that is still running finds a new number when it comes back and then stays silent
Function EndWalk()
    _walkNumber += 1
    ; A pick_up with several things that is cut short tells what it got so far
    If _isPickList
        ReportPickList(true)
    EndIf
    _isRunWanted = false
    StopRunning()
    ; A walk that is still going on is broken off (see OnWalkStopRequested). A walk to a seat is done by a package
    If _walkTarget && !_isSitWalk
        SendModEvent(EVENT_WALK_STOP, "", _walkNumber as float)
    EndIf
    _walkTarget = None
    _walkShownTarget = None
    _isSitWalk = false
    _isLootWalk = false
    _isEnterWalk = false
    _isRoomWalk = false
    _isMoveWalk = false
    _isCoverWalk = false
    _isPickUp = false
    _isTrade = false
    _isStore = false
    _lootItem = None
    _walkRestartCount = 0
    ; A companion that waited for the player while leading had its eyes on the player
    If _isLeading && _isLeadPaused
        Actor leadingCompanion = GetCompanion()
        If leadingCompanion
            RestoreLook(leadingCompanion)
        EndIf
    EndIf
    _isLeading = false
    _isLeadPaused = false
    ; A companion that is taking things at the moment notices the new number and gets up (see FinishLoot)
    _isLooting = false
EndFunction

; Raised by EndWalk for a walk that was still going on. numArg is the number of the walks after it was ended: if a
; new walk has begun in the meantime, that one breaks the old walk off by itself, and this must not break off the new one.
; Without this a companion that was told to wait in the middle of a walk went on to where it was walking
Event OnWalkStopRequested(string eventName, string strArg, float numArg, Form sender)
    Actor companion = GetCompanion()
    If !companion || (numArg as int) != _walkNumber || _walkTarget || !companion.Is3DLoaded() || companion.IsOnMount()
        Return
    EndIf
    If !_stopMarker
        Form markerBase = Game.GetForm(XMarkerFormId)
        If markerBase
            _stopMarker = companion.PlaceAtMe(markerBase)
        EndIf
    EndIf
    If !_stopMarker
        Return
    EndIf
    _stopMarker.MoveTo(companion)
    ; The companion is there already, so this comes back at once, and the walk before it is over
    companion.PathToReference(_stopMarker, WalkSpeed)
    If (numArg as int) == _walkNumber && !_walkTarget
        companion.EvaluatePackage()
    EndIf
EndEvent

; ----------------------------------------------------------------------- lead
; lead: the companion walks ahead of the player to a target and waits whenever the player falls behind.
; The walk itself is the one of move_to. A watch of its own looks once a second where the player is

; Only call this after the command was checked
string Function StartLeading(Actor companion, ObjectReference target, int keepMeters)
    StartMoveTo(companion, target, keepMeters)
    If !_walkTarget
        ; StartMoveTo found the companion at the target already
        SetWaiting(companion, false)
        Return "You are at " + target.GetDisplayName() + " already, so there is nowhere to lead the player. You follow the player."
    EndIf
    _leadTarget = target
    _leadKeepMeters = keepMeters
    _isLeadRun = false
    _isLeadPaused = false
    _isLeading = true
    _leadNumber += 1
    SendModEvent(EVENT_LEAD_WATCH, "", _leadNumber as float)
    Return "You lead the player to " + target.GetDisplayName() + ": you walk ahead, stop whenever the player falls more than about " + ToMeters(LeadFarUnits) + " meters behind, and go on once the player has caught up. When you are there you follow the player again."
EndFunction

; Raised by StartLeading. numArg is the number of the lead
Event OnLeadWatchRequested(string eventName, string strArg, float numArg, Form sender)
    int ownLeadNumber = numArg as int
    float pausedSeconds = 0.0
    bool keepsRunning = false
    While ownLeadNumber == _leadNumber && _isLeading
        Utility.Wait(LeadWatchSeconds)
        Actor companion = GetCompanion()
        If ownLeadNumber != _leadNumber || !_isLeading
            Return
        EndIf
        ObjectReference leadTarget = _leadTarget
        If !companion || companion.IsDead() || !leadTarget
            _isLeading = false
            _isLeadPaused = false
            Return
        EndIf
        Actor player = Game.GetPlayer()
        float apart = LeadFarUnits + 1.0
        If companion.Is3DLoaded()
            apart = companion.GetDistance(player)
        EndIf
        If _isLeadPaused
            pausedSeconds += LeadWatchSeconds
            If apart <= LeadNearUnits
                ; The player has caught up: on with the walk. EndWalk ends the lead as well, so it is set again
                keepsRunning = _isLeadRun
                EndWalk()
                StartMoveTo(companion, leadTarget, _leadKeepMeters)
                _isLeading = true
                _isLeadPaused = false
                _isLeadRun = keepsRunning
                If keepsRunning && _walkTarget
                    _isRunWanted = true
                EndIf
                pausedSeconds = 0.0
            ElseIf pausedSeconds >= LeadGiveUpSeconds
                _isLeading = false
                _isLeadPaused = false
                RestoreLook(companion)
                SetWaiting(companion, false)
                AddFailReport("The player did not come after you for " + ((LeadGiveUpSeconds / 60.0) as int) + " minutes, so you stopped leading to " + leadTarget.GetDisplayName() + " and follow the player again.")
                Return
            EndIf
        ElseIf !_walkTarget
            ; The walk is over. If it failed, the walk has told so itself
            _isLeading = false
            float keepUnits = 0.0
            If _leadKeepMeters > 0
                keepUnits = _leadKeepMeters * GameUnitsPerMeter
            ElseIf leadTarget as Actor
                keepUnits = MoveToPersonMeters * GameUnitsPerMeter
            EndIf
            If companion.GetDistance(leadTarget) <= LeadArrivedUnits + keepUnits + GetHalfSize(leadTarget)
                AddReport("You have led the player to " + leadTarget.GetDisplayName() + ". You follow the player again.")
            Else
                AddReport("You stopped leading and follow the player again.")
            EndIf
            SetWaiting(companion, false)
            Return
        ElseIf apart > LeadFarUnits
            ; The player has fallen behind: stop, look back and wait. EndWalk ends the lead as well, so it is set again
            keepsRunning = _isLeadRun
            EndWalk()
            _isLeading = true
            _isLeadPaused = true
            _isLeadRun = keepsRunning
            pausedSeconds = 0.0
            companion.SetLookAt(player)
        EndIf
    EndWhile
EndEvent

; ------------------------------------------------------------------ auto heal
; The companion heals the player, or itself, without being told: once a second the follow watch looks whether
; the health of one of them is below the part the AI chose. Only with a spell the companion knows (the plugin
; finds the ones that heal), only cast with the hand, which costs magicka as it costs the player, and with a
; pause after every heal. The AI turns it on and off with auto_heal

int Function GetAutoHealPercent()
    If _autoHealPercent > 0
        Return _autoHealPercent
    EndIf
    Return AutoHealPercent
EndFunction

; auto_heal. Returns the text for the AI
string Function SetAutoHeal(Actor companion, string detail, int percent)
    If detail == AUTO_HEAL_OFF
        _isAutoHealOff = true
        Return "You do not heal by yourself any more. cast_spell still heals when you say so."
    EndIf
    _isAutoHealOff = false
    If percent > 0
        _autoHealPercent = percent
    EndIf
    string healText = "You heal the player by yourself, and after that yourself, whenever one of you is below " + GetAutoHealPercent() + "% of health. It costs you magicka, so it only works while you have some."
    If _nativeVersion < NativeVersionWithTrade
        Return healText + " But that needs the newest plugin of the game mod (KI_MCP_Gefaehrte.dll), which is not running."
    EndIf
    Spell[] spellsForOthers = KI_MCP_Gefaehrte_Native.GetHealSpells(companion, true)
    Spell[] spellsForSelf = KI_MCP_Gefaehrte_Native.GetHealSpells(companion, false)
    If spellsForOthers.Length == 0 && spellsForSelf.Length == 0
        Return healText + " But you know no spell that heals yet: learn one from a spell tome first."
    EndIf
    Return healText
EndFunction

; The strongest of these spells the companion has the magicka for, or None
Spell Function PickAffordableSpell(Actor companion, Spell[] candidates)
    int magicka = companion.GetActorValue("Magicka") as int
    int index = 0
    While index < candidates.Length
        Spell candidate = candidates[index]
        If candidate && candidate.GetEffectiveMagickaCost(companion) <= magicka
            Return candidate
        EndIf
        index += 1
    EndWhile
    Return None
EndFunction

; Called once a second by the follow watch
Function UpdateAutoHeal(Actor companion)
    If _isAutoHealOff || !companion || _nativeVersion < NativeVersionWithTrade || _isCasting || _isShooting || _isLooting || _isTurning || _isSayDelayed || _isMounting || _isDismounting
        Return
    EndIf
    float nowSeconds = Utility.GetCurrentRealTime()
    ; The clock starts again with the game, so a time to wait that lies far ahead is an old one
    If nowSeconds < _autoHealNextSeconds && _autoHealNextSeconds - nowSeconds <= AutoHealPauseSeconds
        Return
    EndIf
    If companion.IsDead() || companion.IsBleedingOut() || !companion.Is3DLoaded() || companion.IsOnMount() || companion.GetSitState() != 0 || companion.IsSwimming()
        Return
    EndIf
    int healPercent = GetAutoHealPercent()
    Actor player = Game.GetPlayer()
    Spell healSpell = None
    ObjectReference healTarget = None
    int healthBefore = 0
    If !player.IsDead() && GetHealthPercent(player) < healPercent && companion.GetDistance(player) <= AutoHealUnits && companion.HasLOS(player)
        healSpell = PickAffordableSpell(companion, KI_MCP_Gefaehrte_Native.GetHealSpells(companion, true))
        healTarget = player
        healthBefore = GetHealthPercent(player)
    EndIf
    If !healSpell && GetHealthPercent(companion) < healPercent
        healSpell = PickAffordableSpell(companion, KI_MCP_Gefaehrte_Native.GetHealSpells(companion, false))
        healTarget = None
        healthBefore = GetHealthPercent(companion)
    EndIf
    If !healSpell
        Return
    EndIf
    _autoHealNextSeconds = nowSeconds + AutoHealPauseSeconds
    StartCasting(companion, healSpell, healTarget, 0)
    If !_isCastOk
        Return
    EndIf
    If healTarget
        AddReport("You healed the player by yourself with " + healSpell.GetName() + ": the player was at " + healthBefore + "% health. ('auto_heal' with 'off' stops that.)")
    Else
        AddReport("You healed yourself by yourself with " + healSpell.GetName() + ": you were at " + healthBefore + "% health. ('auto_heal' with 'off' stops that.)")
    EndIf
EndFunction

; ---------------------------------------------------------------------- trade
; buy and sell: the companion trades with a merchant without the barter menu of the game. The plugin knows who is
; a merchant, what is in the chest it sells from and what a thing costs (see GetTradeOffer there). The companion
; pays with its own gold, the merchant with the gold in its chest. If the companion does not stand at the
; merchant, it walks there first, the way loot walks to a body

; Returns why this cannot be traded, or "" if it can. Then _tradePrice is the price of one piece and
; _tradeDoneCount how many change hands (wantedCount, or all there are if that is 0 or more than there are)
string Function GetOfferProblem(Actor companion, Actor merchant, Form item, int wantedCount, bool isBuying)
    string merchantName = merchant.GetDisplayName()
    string itemName = item.GetName()
    int[] offer = KI_MCP_Gefaehrte_Native.GetTradeOffer(merchant, companion, item, isBuying)
    If offer.Length < 4
        Return "The game mod could not look at what " + merchantName + " trades."
    EndIf
    If offer[0] == OfferNoMerchant
        Return merchantName + " is no merchant."
    ElseIf offer[0] == OfferClosed
        Return merchantName + " does not trade at this hour."
    ElseIf offer[0] == OfferNotDealtIn
        Return merchantName + " does not deal in things like " + itemName + "."
    ElseIf offer[0] == OfferNoneThere
        If isBuying
            Return merchantName + " has no " + itemName + " for sale. STATE with 'merchant' lists what there is."
        EndIf
        Return "You carry no " + itemName + "."
    ElseIf offer[0] == OfferWorthless
        Return itemName + " is worth nothing to a merchant."
    EndIf
    int count = wantedCount
    If count <= 0 || count > offer[2]
        count = offer[2]
    EndIf
    int total = offer[1] * count
    If total > offer[3]
        int enoughFor = offer[3] / offer[1]
        If isBuying
            Return "You do not have the gold: " + count + " " + itemName + " cost " + total + " gold, and you have " + offer[3] + ". That is enough for " + enoughFor + "."
        EndIf
        Return merchantName + " does not have the gold: " + count + " " + itemName + " would bring you " + total + " gold, and " + merchantName + " has " + offer[3] + ". That pays for " + enoughFor + "."
    EndIf
    _tradePrice = offer[1]
    _tradeDoneCount = count
    Return ""
EndFunction

; Returns why the companion cannot trade with the target at all, or "" if it can
string Function GetMerchantProblem(Actor companion, ObjectReference target)
    If _nativeVersion < NativeVersionWithTrade
        Return "Trading needs the newest plugin of the game mod (KI_MCP_Gefaehrte.dll), which is not running."
    EndIf
    Actor merchant = target as Actor
    If !merchant
        Return target.GetDisplayName() + " is not a character."
    EndIf
    If merchant == Game.GetPlayer()
        Return "That is the player. With the player you use give and take."
    EndIf
    If merchant.IsDead()
        Return merchant.GetDisplayName() + " is dead."
    EndIf
    If merchant.IsInCombat()
        Return merchant.GetDisplayName() + " is fighting and does not trade now."
    EndIf
    If !KI_MCP_Gefaehrte_Native.GetMerchantChest(merchant)
        Return merchant.GetDisplayName() + " is no merchant."
    EndIf
    Return ""
EndFunction

; Returns why the companion cannot trade this with the target, or "" if it can
string Function GetTradeProblem(Actor companion, ObjectReference target, Form item, int wantedCount, bool isBuying)
    string merchantProblem = GetMerchantProblem(companion, target)
    If merchantProblem != ""
        Return merchantProblem
    EndIf
    Actor merchant = target as Actor
    If !item || (item as ObjectReference)
        Return "The ID in 'detail' is not an item. Take it from the list STATE gives you for this merchant (argument 'merchant')."
    EndIf
    Return GetOfferProblem(companion, merchant, item, wantedCount, isBuying)
EndFunction

; Only call this after the command was checked. _isTradeOk tells whether the trade was done or is on its way.
; followAgain: a loot that this one replaces had already made a following companion wait
string Function StartTrade(Actor companion, Actor merchant, Form item, int wantedCount, bool isBuying, bool followAgain)
    _tradeMerchant = merchant
    _tradeItem = item
    _tradeCount = wantedCount
    _isTradeBuying = isBuying
    If companion.Is3DLoaded() && companion.GetDistance(merchant) <= TradeUnits + GetHalfSize(merchant)
        ; It stands at the merchant already
        If followAgain
            SetWaiting(companion, false)
        EndIf
        string doneText = DoTrade(companion)
        _tradeMerchant = None
        _tradeItem = None
        Return doneText
    EndIf
    _isTradeOk = true
    ; Afterwards the companion does again what it did before: follow the player or wait
    _followAfterLoot = followAgain || !IsWaiting(companion)
    SetWaiting(companion, true)
    _isLootWalk = true
    _isTrade = true
    _lootItem = None
    _walkTarget = merchant
    ; It stops a little in front of the merchant, on the line from the merchant to where it stands now
    ObjectReference stopMarker = GetRoomMarker(companion)
    float keepUnits = MoveToPersonMeters * GameUnitsPerMeter
    float awayX = companion.GetPositionX() - merchant.GetPositionX()
    float awayY = companion.GetPositionY() - merchant.GetPositionY()
    float apart = Math.sqrt(awayX * awayX + awayY * awayY)
    If stopMarker && apart > keepUnits
        stopMarker.MoveTo(merchant, awayX / apart * keepUnits, awayY / apart * keepUnits, 0.0, false)
        _walkShownTarget = merchant
        _walkKeepUnits = keepUnits
        _walkTarget = stopMarker
    EndIf
    StartWalk()
    string tradeWord = "sell"
    If isBuying
        tradeWord = "buy"
    EndIf
    string tradeWhat = "the things you named"
    If item
        tradeWhat = item.GetName()
    EndIf
    Return "You walk over to " + merchant.GetDisplayName() + " to " + tradeWord + " " + tradeWhat + ". Your next STATE tells you how it went."
EndFunction

; Called when the walk to the merchant is over
Function FinishTrade(Actor companion)
    Actor merchant = _tradeMerchant
    If !merchant || (!_tradeItem && _tradeValues.Length < ValuesPerHandOver)
        Return
    EndIf
    If companion.GetDistance(merchant) > TradeReachUnits + GetHalfSize(merchant)
        AddFailReport("You did not get to " + merchant.GetDisplayName() + ", so you traded nothing.")
    Else
        string tradeText = DoTrade(companion)
        If _isTradeOk
            AddReport(tradeText)
        Else
            AddFailReport(tradeText)
        EndIf
    EndIf
    _tradeMerchant = None
    _tradeItem = None
EndFunction

; The trade itself: one movement of the hand, then the thing and the gold change hands. Returns the text for the AI,
; _isTradeOk tells whether it was done
string Function DoTrade(Actor companion)
    _isTradeOk = false
    If _tradeValues.Length >= ValuesPerHandOver
        Return DoTradeList(companion)
    EndIf
    Actor merchant = _tradeMerchant
    Form item = _tradeItem
    bool isBuying = _isTradeBuying
    ; On the way things may have changed: the hour, the gold, what is there
    string problem = GetOfferProblem(companion, merchant, item, _tradeCount, isBuying)
    If problem != ""
        Return problem
    EndIf
    ObjectReference chest = KI_MCP_Gefaehrte_Native.GetMerchantChest(merchant)
    Form gold = GetGold()
    If !chest || !gold
        Return "The game mod could not reach what " + merchant.GetDisplayName() + " trades with."
    EndIf
    int count = _tradeDoneCount
    int total = _tradePrice * count
    If IsHoldingStill(companion) && CanPlayTaskAnimation(companion)
        TurnTo(companion, companion.GetAngleZ() + companion.GetHeadingAngle(merchant))
    EndIf
    PlayHandOverAnimation(companion, ACTION_GIVE, merchant)
    ; What the script moves itself is no news for the events of the plugin
    If _nativeVersion >= NativeVersionWithEvents
        KI_MCP_Gefaehrte_Native.SkipTransferEvents(true)
    EndIf
    ; The "true" keeps the game from showing a message
    If isBuying
        chest.RemoveItem(item, count, true, companion)
        companion.RemoveItem(gold, total, true, chest)
    Else
        companion.RemoveItem(item, count, true, chest)
        chest.RemoveItem(gold, total, true, companion)
    EndIf
    If _nativeVersion >= NativeVersionWithEvents
        KI_MCP_Gefaehrte_Native.SkipTransferEvents(false)
    EndIf
    _isTradeOk = true
    int goldNow = companion.GetItemCount(gold)
    If isBuying
        Return "You bought " + count + " " + item.GetName() + " from " + merchant.GetDisplayName() + " for " + total + " gold. You have " + goldNow + " gold left."
    EndIf
    Return "You sold " + count + " " + item.GetName() + " to " + merchant.GetDisplayName() + " for " + total + " gold. You have " + goldNow + " gold now."
EndFunction

; buy and sell with several items in one command: one movement of the hand, then every item is traded on its own.
; Returns the text for the AI, which names what was traded for how much and what was not. _isTradeOk tells whether
; anything was traded
string Function DoTradeList(Actor companion)
    _isTradeOk = false
    Actor merchant = _tradeMerchant
    bool isBuying = _isTradeBuying
    int[] tradeValues = _tradeValues
    string merchantName = merchant.GetDisplayName()
    ObjectReference chest = KI_MCP_Gefaehrte_Native.GetMerchantChest(merchant)
    Form gold = GetGold()
    If !chest || !gold
        Return "The game mod could not reach what " + merchantName + " trades with."
    EndIf
    If IsHoldingStill(companion) && CanPlayTaskAnimation(companion)
        TurnTo(companion, companion.GetAngleZ() + companion.GetHeadingAngle(merchant))
    EndIf
    PlayHandOverAnimation(companion, ACTION_GIVE, merchant)
    ; What the script moves itself is no news for the events of the plugin
    If _nativeVersion >= NativeVersionWithEvents
        KI_MCP_Gefaehrte_Native.SkipTransferEvents(true)
    EndIf
    string doneText = ""
    string failedText = ""
    int doneKinds = 0
    int failedKinds = 0
    int totalGold = 0
    int place = 0
    int index = 0
    While index + ValuesPerHandOver <= tradeValues.Length
        place += 1
        Form item = GetFormFromHalves(tradeValues[index], tradeValues[index + 1])
        string problem = ""
        If !item || (item as ObjectReference)
            problem = "Number " + place + " of your list is no item."
        Else
            problem = GetOfferProblem(companion, merchant, item, tradeValues[index + 2], isBuying)
        EndIf
        If problem != ""
            failedKinds += 1
            If failedKinds <= TradeNamedFailures
                failedText = failedText + " " + problem
            EndIf
        Else
            int count = _tradeDoneCount
            int total = _tradePrice * count
            ; The "true" keeps the game from showing a message
            If isBuying
                chest.RemoveItem(item, count, true, companion)
                companion.RemoveItem(gold, total, true, chest)
            Else
                companion.RemoveItem(item, count, true, chest)
                chest.RemoveItem(gold, total, true, companion)
            EndIf
            doneKinds += 1
            totalGold += total
            If doneKinds <= HandOverNamedCount
                doneText = AddToList(doneText, count + " " + item.GetName() + " for " + total)
            EndIf
        EndIf
        index += ValuesPerHandOver
    EndWhile
    If _nativeVersion >= NativeVersionWithEvents
        KI_MCP_Gefaehrte_Native.SkipTransferEvents(false)
    EndIf
    _isTradeOk = doneKinds > 0
    If doneKinds > HandOverNamedCount
        doneText = doneText + " and " + (doneKinds - HandOverNamedCount) + " more kinds of items"
    EndIf
    string tradeText = "Nothing was traded."
    If doneKinds > 0 && isBuying
        tradeText = "You bought from " + merchantName + ": " + doneText + ". That cost you " + totalGold + " gold, you have " + companion.GetItemCount(gold) + " left."
    ElseIf doneKinds > 0
        tradeText = "You sold to " + merchantName + ": " + doneText + ". That brought you " + totalGold + " gold, you have " + companion.GetItemCount(gold) + " now."
    EndIf
    If failedKinds > 0
        tradeText = tradeText + " Not traded:" + failedText
        If failedKinds > TradeNamedFailures
            tradeText = tradeText + " And " + (failedKinds - TradeNamedFailures) + " more that did not work."
        EndIf
    EndIf
    Return tradeText
EndFunction

; ----------------------------------------------------------------------- flee
; flee: the companion becomes cowardly, which is how the game makes a character keep out of fights and run from enemies

Function StartFleeing(Actor companion)
    If _fleeingActor == companion
        Return
    EndIf
    StopFleeing()
    _fleeingActor = companion
    _confidenceBeforeFlee = companion.GetBaseActorValue("Confidence")
    companion.SetActorValue("Confidence", ConfidenceCowardly)
EndFunction

; Gives whoever was retreating the old courage back
Function StopFleeing()
    If _fleeingActor
        _fleeingActor.SetActorValue("Confidence", _confidenceBeforeFlee)
        _fleeingActor = None
    EndIf
EndFunction

; ------------------------------------------------------------------ companion
; The AI plays whoever is the player's follower at the moment. The game keeps that follower in the
; "Follower" alias of its own quest DialogueFollower, so no reference ID has to be known here

DialogueFollowerScript Function GetFollowerQuest()
    If !_followerQuest
        _followerQuest = Game.GetFormFromFile(FollowerQuestFormId, FollowerQuestFile) as DialogueFollowerScript
    EndIf
    Return _followerQuest
EndFunction

Actor Function GetCompanion()
    DialogueFollowerScript followerQuest = GetFollowerQuest()
    If !followerQuest || !followerQuest.pFollowerAlias
        Return None
    EndIf
    Return followerQuest.pFollowerAlias.GetActorReference()
EndFunction

bool Function IsWaiting(Actor companion)
    Return companion.GetActorValue("WaitingForPlayer") > 0.0
EndFunction

; Same as choosing "Wait here" or "Follow me" in the follower's dialogue.
; Only call this for the actor returned by GetCompanion()
Function SetWaiting(Actor companion, bool shouldWait)
    DialogueFollowerScript followerQuest = GetFollowerQuest()
    If shouldWait
        followerQuest.FollowerWait()
    Else
        followerQuest.FollowerFollow()
    EndIf
    ; Without this the follower only changes behaviour when the game next rethinks its package
    companion.EvaluatePackage()
EndFunction

; -------------------------------------------------------------------- helpers

string Function GetLocationName(Actor player)
    string locationName = ""
    Location currentLocation = player.GetCurrentLocation()
    If currentLocation
        locationName = currentLocation.GetName()
    EndIf
    ; Indoors the name of the cell comes first, with the location behind it: inside Helgen Keep the location alone
    ; only said "Helgen". The plugin does the same for the state in one go (GetLocationNameOf)
    Cell indoorCell = player.GetParentCell()
    If indoorCell && indoorCell.IsInterior()
        string roomName = indoorCell.GetName()
        If roomName != "" && roomName != locationName
            If locationName == ""
                locationName = roomName
            Else
                locationName = roomName + ", " + locationName
            EndIf
        EndIf
    EndIf
    If locationName == ""
        Cell currentCell = player.GetParentCell()
        If currentCell
            locationName = currentCell.GetName()
        EndIf
    EndIf
    If locationName == ""
        WorldSpace currentWorld = player.GetWorldSpace()
        If currentWorld
            locationName = currentWorld.GetName()
        EndIf
    EndIf
    If locationName == ""
        locationName = "Unknown"
    EndIf
    Return locationName
EndFunction

; Rounds to whole meters. The cast cuts off the decimals, which is rounding down for the positive numbers here
int Function ToMeters(float gameUnits)
    Return (gameUnits / GameUnitsPerMeter + 0.5) as int
EndFunction

int Function GetHealthPercent(Actor target)
    Return (target.GetActorValuePercentage("Health") * 100.0 + 0.5) as int
EndFunction

; Yes and no travel as 1 and 0 inside the lists of numbers
int Function ToNumber(bool value)
    If value
        Return 1
    EndIf
    Return 0
EndFunction

; SKSE_HTTP refuses text that is not valid UTF-8 and then stores nothing at all
Function SetStringSafely(int handle, string keyName, string value)
    If !SKSE_HTTP.setString(handle, keyName, value)
        SKSE_HTTP.setString(handle, keyName, "unreadable")
    EndIf
EndFunction
