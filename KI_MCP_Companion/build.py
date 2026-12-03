"""Builds the companion mod for Skyrim and (on request) puts it into the game.

    python build.py              compile the scripts and build the plugin into .\\build
    python build.py --install    build, then copy everything into the folders of the mod in every Mod Organizer that
                                 mod_folder in the settings of the companion server names (eg Nolvus and the
                                 Mod Organizer of the Steam game). Tick it there yourself. Without mod_folder:
                                 into the game folder, with the plugin activated, as before
    python build.py --mod        the same as --install

What it needs on this PC:
- The Creation Kit from Steam (for PapyrusCompiler.exe and the script sources of the game)
- SKSE with its script sources in <game>\\Data\\Scripts\\Source
- For the quests: KI_MCP_Gefaehrte.dll in .\\SKSE\\Plugins. It is built on GitHub from the plugin repository
  (the fork of mantella-vanilla-dialogue). Without it everything else still works
- Spriggit, which turns the text files in Spriggit_data into the .esp. It is downloaded once into .\\tools

Everything that is printed also goes to build\\build_log.txt.
Only the Python standard library is used.
"""
import argparse
import configparser
import fnmatch
import json
import glob
import os
import shutil
import subprocess
import sys
import struct
import urllib.request
import wave
import zipfile
from typing import List, Optional

PLUGIN_NAME = "KI_MCP_Gefaehrte.esp"
OWN_SCRIPTS = ["KI_MCP_Gefaehrte_Loop", "KI_MCP_Gefaehrte_PlayerAlias", "KI_MCP_Gefaehrte_Native"]
# The SKSE plugin of this mod. It reads what scripts cannot get at (the open quests)
NATIVE_PLUGIN = "KI_MCP_Gefaehrte.dll"
# The DLL calls functions of this script to raise its events, so the game needs the compiled script as well
HTTP_SCRIPT = "SKSE_HTTP"
HTTP_PLUGIN = "SKSE_HTTP.dll"
FLAGS_FILE = "TESV_Papyrus_Flags.flg"
# For the command say: the companion server puts the sound of what the companion says into
# Data\Sound\Voice\<plugin>\<voice>\<one of these names>.wav. The names are made by the game:
# the first 10 letters of the quest, the first 15 of the topic, the ID of the response, its number
VOICE_LINE_FILES = ["KI_MCP_Say_KI_MCP_SayOne_00000805_1.wav", "KI_MCP_Say_KI_MCP_SayTwo_00000807_1.wav"]
# The voices that get a folder (one name per line, lines with # in front are notes)
VOICE_FOLDERS_FILE = "voice_folders.txt"
# The group "Users" of Windows, by its fixed number, so that it works in every language of Windows
WINDOWS_USERS_GROUP = "*S-1-5-32-545"
# The game only lets characters speak the lines of a quest that starts with the game if a file Data\Seq\<plugin>.seq
# names that quest (otherwise only after saving and loading once). The file is a row of quest IDs, four bytes each,
# as they stand in the plugin: the local ID with the number of masters of the plugin in front (one master: Skyrim.esm)
SEQ_QUEST_IDS = [0x01000803]
SILENCE_SAMPLE_RATE = 22050
SILENCE_SECONDS = 0.2

# The command mood: the game mod puts the companion into the faction KI_MCP_Gefaehrte_MoodFaction of the plugin with
# the rank of the mood (MOODS in src/companion/companion_constants.py of the Mantella fork; the ranks have to match).
# Open Animation Replacer then gives a character with that rank the animations of the folder of the mood, as long as
# its weapon is put away. The animations are not part of this repository: they come from other mods of the mod list
# (Nolvus) and are copied from there when building. Each line names the mod folder, the folder in it below
# OpenAnimationReplacer, a file there (with * the .hkx files whose names fit, eg "mt_walk*") and where it goes in the
# folder of the mood (a folder with *, a file otherwise). A mood without a line only changes the face.
# Tested in the game on 03.12.2026: the stances of Arm Movement Animations as mt_idle put the character into a T-pose
# (confident, playful, annoyed), so those moods have no animations for now. The runs of EVG Injured and of
# Female Runway looked like a sped-up walk, so exhausted and pleased only change the walk and the character runs as
# usual. cold works with walk, run and stance
MOOD_FACTION_FORM_ID = "825"
OAR_FOLDER = os.path.join("meshes", "actors", "character", "animations", "OpenAnimationReplacer")
MOOD_FOLDER_NAME = "KI MCP Stimmungen"
# Above every walk and stance of Nolvus (its walks of NPCs go up to 10005055), so a mood wins over them
MOOD_PRIORITY = 2100000000
ARM_MOVEMENT_MOD = "Arm Movement Animations"
CONDITIONAL_IDLES_MOD = "EVG Conditional Idles"
RUNWAY_MOD = "Female Runway Animations - NPC - Female Idle Walk Run"
NOLVUS_MOVEMENT = "Nolvus OAR NPC Movement Framework"
MOODS = [
    # Only the face (the stances of Arm Movement Animations gave a T-pose)
    (1, "confident", []),
    (2, "playful", []),
    (3, "annoyed", []),
    # The injured walk and stance of EVG Conditional Idles, the run stays
    (4, "exhausted", [(CONDITIONAL_IDLES_MOD, "EVGCI/NPC Injured/female", "mt_walk*", "female"),
                      (CONDITIONAL_IDLES_MOD, "EVGCI/NPC Injured/female", "mt_idle.hkx", "female/mt_idle.hkx"),
                      (CONDITIONAL_IDLES_MOD, "EVGCI/NPC Injured/male", "mt_walk*", "male"),
                      (CONDITIONAL_IDLES_MOD, "EVGCI/NPC Injured/male", "mt_idle.hkx", "male/mt_idle.hkx")]),
    # The freezing walk, run and stance of EVG Conditional Idles
    (5, "cold", [(CONDITIONAL_IDLES_MOD, "EVGCI/NPC Cold/female", "*", "female"),
                 (CONDITIONAL_IDLES_MOD, "EVGCI/NPC Cold/male", "*", "male")]),
    # The runway walk (only for women), the run and the stance stay
    (6, "pleased", [(RUNWAY_MOD, NOLVUS_MOVEMENT + "/NPC Walk No Armor/female", "mt_walk*", "female")]),
]
# The folders of the mod in Mod Organizer, several with ; between them
SETTINGS_KEY_MOD_FOLDER = "mod_folder"

DEFAULT_CREATION_KIT_FOLDER = r"F:\SteamLibrary\steamapps\common\skyrim"
DEFAULT_GAME_FOLDER = r"F:\SteamLibrary\steamapps\common\SkyrimVR"
DEFAULT_GAME_FOLDER_SE = r"F:\SteamLibrary\steamapps\common\Skyrim Special Edition"
# Folder below %LOCALAPPDATA% in which the game keeps plugins.txt
DEFAULT_APPDATA_NAME = "Skyrim VR"
DEFAULT_APPDATA_NAME_SE = "Skyrim Special Edition"
# The settings of the companion server say which game is played: 'vr' (on = Skyrim VR, off = Skyrim Special Edition)
# and the folders of the two games. The server keeps them next to itself, in the Mantella repository next to this one
SETTINGS_SECTION = "companion"
SETTINGS_KEY_VR = "vr"
SETTINGS_KEY_GAME_FOLDER = "game_folder"
SETTINGS_KEY_GAME_FOLDER_SE = "game_folder_se"
SETTINGS_OFF_WORDS = ["off", "no", "false", "0"]
# The Address Library is one file per version of the game: for Skyrim VR a table, for the other versions a packed file
ADDRESS_LIBRARY_PATTERN = "version-*.csv"
ADDRESS_LIBRARY_PATTERN_SE = "version*.bin"

SPRIGGIT_VERSION = "0.41.0"
SPRIGGIT_URL = "https://github.com/Mutagen-Modding/Spriggit/releases/download/" + SPRIGGIT_VERSION + "/SpriggitCLI.zip"
SPRIGGIT_EXE = "Spriggit.CLI.exe"

HERE = os.path.dirname(os.path.abspath(__file__))
REPO_FOLDER = os.path.dirname(HERE)
OWN_SOURCE_FOLDER = os.path.join(HERE, "Scripts", "Source")
OWN_PLUGINS_FOLDER = os.path.join(HERE, "SKSE", "Plugins")
# SKSE_HTTP.dll of the Mantella repository is built with an old CommonLibSSE-NG that does not know the Address Library
# of Skyrim Special Edition 1.7.99 and newer, so SKSE refuses it there. For Skyrim Special Edition the one of the
# unofficial "Mantella 1.7.104 SKSE Plugin Fix" (Nexus, mod 195872) is taken from this folder instead
SE_PLUGINS_FOLDER = os.path.join(HERE, "SKSE", "SE", "Plugins")
MANTELLA_SOURCE_FOLDER = os.path.join(REPO_FOLDER, "Scripts", "Source")
SPRIGGIT_DATA_FOLDER = os.path.join(HERE, "Spriggit_data")
BUILD_FOLDER = os.path.join(HERE, "build")
BUILD_SCRIPTS_FOLDER = os.path.join(BUILD_FOLDER, "Scripts")
GAME_SOURCE_FOLDER = os.path.join(BUILD_FOLDER, "game_source")
TOOLS_FOLDER = os.path.join(HERE, "tools")
LOG_FILE = os.path.join(BUILD_FOLDER, "build_log.txt")

log_handle = None


class BuildError(Exception):
    pass


def say(text: str = "") -> None:
    print(text, flush=True)
    if log_handle is not None:
        log_handle.write(text + "\n")
        log_handle.flush()


def run(command: List[str], working_folder: str) -> int:
    say("> " + subprocess.list2cmdline(command))
    try:
        finished = subprocess.run(command, cwd=working_folder, stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                                  universal_newlines=True, errors="replace")
    except OSError as error:
        raise BuildError("Could not start " + command[0] + ": " + str(error))
    for line in finished.stdout.splitlines():
        say("    " + line)
    return finished.returncode


def find_file(folder: str, file_name: str, max_depth: int = 4) -> Optional[str]:
    """Looks for a file below a folder (the name is compared without regard to case)"""
    if not os.path.isdir(folder):
        return None
    start_depth = folder.rstrip("\\/").count(os.sep)
    for current, folders, files in os.walk(folder):
        for candidate in files:
            if candidate.lower() == file_name.lower():
                return os.path.join(current, candidate)
        if current.count(os.sep) - start_depth >= max_depth:
            del folders[:]
    return None


# ------------------------------------------------------------------ scripts

def find_compiler(creation_kit_folder: str) -> str:
    compiler = find_file(creation_kit_folder, "PapyrusCompiler.exe")
    if compiler is None:
        raise BuildError("PapyrusCompiler.exe not found below " + creation_kit_folder
                         + ". Is the Creation Kit installed there? Otherwise pass --creation-kit <folder>.")
    return compiler


def extract_archive(archive: str, target_folder: str) -> None:
    os.makedirs(target_folder, exist_ok=True)
    say("Unpacking " + archive + " into " + target_folder)
    if archive.lower().endswith(".zip"):
        with zipfile.ZipFile(archive) as opened:
            opened.extractall(target_folder)
        return
    # A .rar (old Creation Kit): Python cannot read it. Windows brings tar, and 7-Zip can do it as well
    attempts = [["tar", "-xf", archive, "-C", target_folder]]
    for program_folder in [os.environ.get("ProgramFiles", ""), os.environ.get("ProgramFiles(x86)", "")]:
        seven_zip = os.path.join(program_folder, "7-Zip", "7z.exe")
        if program_folder != "" and os.path.isfile(seven_zip):
            attempts.append([seven_zip, "x", "-y", "-o" + target_folder, archive])
    for attempt in attempts:
        try:
            if run(attempt, target_folder) == 0:
                return
        except BuildError as error:
            say(str(error))
    raise BuildError("Could not unpack " + archive + ". Please unpack it by hand into " + target_folder + " and start again.")


def find_game_sources(creation_kit_folder: str, game_folder: str) -> str:
    """Returns the folder with the script sources of the game itself (recognised by Debug.psc)"""
    places = [
        os.path.join(game_folder, "Data", "Scripts", "Source"),
        os.path.join(game_folder, "Data", "Source", "Scripts"),
        os.path.join(creation_kit_folder, "Data", "Scripts", "Source"),
        os.path.join(creation_kit_folder, "Data", "Source", "Scripts"),
    ]
    for place in places:
        if os.path.isfile(os.path.join(place, "Debug.psc")):
            return place
    found = find_file(GAME_SOURCE_FOLDER, "Debug.psc")
    if found is not None:
        return os.path.dirname(found)

    for archive_name in ["Scripts.zip", "Scripts.rar"]:
        archive = find_file(creation_kit_folder, archive_name, max_depth=2)
        if archive is not None:
            extract_archive(archive, GAME_SOURCE_FOLDER)
            found = find_file(GAME_SOURCE_FOLDER, "Debug.psc")
            if found is not None:
                return os.path.dirname(found)
            raise BuildError("Unpacked " + archive + " but there is no Debug.psc in it.")
    raise BuildError("The script sources of the game were not found: neither unpacked nor as Scripts.zip or Scripts.rar below "
                     + creation_kit_folder + ".")


def find_skse_sources(game_folder: str) -> str:
    place = os.path.join(game_folder, "Data", "Scripts", "Source")
    # StringUtil.psc only comes with SKSE
    if not os.path.isfile(os.path.join(place, "StringUtil.psc")):
        raise BuildError("The script sources of SKSE were not found in " + place
                         + ". They are in the SKSE download in Data\\Scripts\\Source.")
    return place


def compile_scripts(creation_kit_folder: str, game_folder: str) -> List[str]:
    compiler = find_compiler(creation_kit_folder)
    game_sources = find_game_sources(creation_kit_folder, game_folder)
    skse_sources = find_skse_sources(game_folder)
    say("Compiler:      " + compiler)
    say("Game sources:  " + game_sources)
    say("SKSE sources:  " + skse_sources)

    # The first folder that has a script wins, so SKSE's versions have to come before the ones of the game
    import_folders = [OWN_SOURCE_FOLDER, MANTELLA_SOURCE_FOLDER, skse_sources, game_sources]
    os.makedirs(BUILD_SCRIPTS_FOLDER, exist_ok=True)

    compiled_files = []
    for script in OWN_SCRIPTS + [HTTP_SCRIPT]:
        compiled_file = os.path.join(BUILD_SCRIPTS_FOLDER, script + ".pex")
        if os.path.isfile(compiled_file):
            os.remove(compiled_file)
        say()
        say("Compiling " + script)
        return_code = run([compiler, script + ".psc", "-f=" + FLAGS_FILE, "-i=" + ";".join(import_folders),
                           "-o=" + BUILD_SCRIPTS_FOLDER], os.path.dirname(compiler))
        if return_code != 0 or not os.path.isfile(compiled_file):
            raise BuildError("Compiling " + script + " failed (see the lines above).")
        compiled_files.append(compiled_file)
    return compiled_files


# ------------------------------------------------------------------- plugin

def get_spriggit() -> str:
    spriggit_folder = os.path.join(TOOLS_FOLDER, "spriggit")
    spriggit = find_file(spriggit_folder, SPRIGGIT_EXE)
    if spriggit is not None:
        return spriggit

    os.makedirs(spriggit_folder, exist_ok=True)
    archive = os.path.join(TOOLS_FOLDER, "SpriggitCLI.zip")
    say("Downloading Spriggit " + SPRIGGIT_VERSION + " from " + SPRIGGIT_URL)
    try:
        with urllib.request.urlopen(SPRIGGIT_URL, timeout=300) as response, open(archive, "wb") as target:
            shutil.copyfileobj(response, target)
    except Exception as error:
        raise BuildError("Download failed (" + str(error) + "). Please download the file by hand and unpack it into " + spriggit_folder + ".")
    with zipfile.ZipFile(archive) as opened:
        opened.extractall(spriggit_folder)
    os.remove(archive)

    spriggit = find_file(spriggit_folder, SPRIGGIT_EXE)
    if spriggit is None:
        raise BuildError(SPRIGGIT_EXE + " is not in the download. Look into " + spriggit_folder + ".")
    return spriggit


def build_plugin() -> str:
    spriggit = get_spriggit()
    plugin = os.path.join(BUILD_FOLDER, PLUGIN_NAME)
    if os.path.isfile(plugin):
        os.remove(plugin)
    say()
    say("Building " + PLUGIN_NAME)
    return_code = run([spriggit, "convert-to-plugin", "--InputPath", SPRIGGIT_DATA_FOLDER, "--OutputPath", plugin],
                      os.path.dirname(spriggit))
    if return_code != 0 or not os.path.isfile(plugin):
        raise BuildError("Spriggit could not build the plugin (see the lines above).")
    return plugin


# ------------------------------------------------------------------ moods

def mood_config(rank: int, name: str) -> dict:
    """The settings of the folder of one mood for Open Animation Replacer: the rank in the faction of moods, and the weapon put away"""
    return {
        "name": name,
        "description": "KI MCP Gefaehrte: the mood '" + name + "' (rank " + str(rank) + " in KI_MCP_Gefaehrte_MoodFaction). Made by build.py.",
        "priority": MOOD_PRIORITY + rank,
        "conditions": [
            {"condition": "FactionRank", "requiredVersion": "1.0.0.0",
             "Faction": {"pluginName": PLUGIN_NAME, "formID": MOOD_FACTION_FORM_ID},
             "Comparison": "==", "Numeric value": {"value": float(rank)}},
            {"condition": "IsWeaponDrawn", "requiredVersion": "1.0.0.0", "negated": True},
        ],
    }


def write_json(file: str, content: dict) -> None:
    os.makedirs(os.path.dirname(file), exist_ok=True)
    with open(file, "w", encoding="utf-8", newline="\r\n") as opened:
        opened.write(json.dumps(content, indent=4) + "\n")


def build_moods(animations_folder: str) -> bool:
    """Puts the folders of the moods for Open Animation Replacer into build\\meshes, with the animations copied from
    the mods in animations_folder (the mods folder of Mod Organizer). Returns whether there is anything to install"""
    target_root = os.path.join(BUILD_FOLDER, OAR_FOLDER, MOOD_FOLDER_NAME)
    if os.path.isdir(target_root):
        shutil.rmtree(target_root)
    say()
    if animations_folder == "" or not os.path.isdir(animations_folder):
        say("NOTE: No mods folder for the animations of the moods (mod_folder in the settings, or --animations-from). "
            "The command mood will only change the face.")
        return False
    say("Moods: animations from " + animations_folder)
    write_json(os.path.join(target_root, "config.json"),
               {"name": "KI MCP Gefaehrte - Stimmungen", "author": "KI MCP Gefaehrte",
                "description": "Walk and stance of the companion for the command mood. Made by build.py from other animation mods."})
    for rank, name, sources in MOODS:
        mood_folder = os.path.join(target_root, name)
        if len(sources) == 0:
            say("Mood " + str(rank) + " '" + name + "': no animations, only the face")
            continue
        write_json(os.path.join(mood_folder, "config.json"), mood_config(rank, name))
        copied = 0
        for mod, folder, file_name, target in sources:
            source_folder = os.path.join(animations_folder, mod, OAR_FOLDER, *folder.split("/"))
            if "*" in file_name:
                files = sorted(entry for entry in os.listdir(source_folder)
                               if entry.lower().endswith(".hkx") and fnmatch.fnmatch(entry.lower(), file_name.lower())) if os.path.isdir(source_folder) else []
                pairs = [(os.path.join(source_folder, entry), os.path.join(mood_folder, *target.split("/"), entry)) for entry in files]
            else:
                pairs = [(os.path.join(source_folder, file_name), os.path.join(mood_folder, *target.split("/")))]
            if len(pairs) == 0 or not all(os.path.isfile(source) for source, _ in pairs):
                say("WARNING: Missing for the mood '" + name + "': " + os.path.join(source_folder, file_name)
                    + ". Is the mod '" + mod + "' installed there?")
                continue
            for source, target_file in pairs:
                os.makedirs(os.path.dirname(target_file), exist_ok=True)
                shutil.copyfile(source, target_file)
                copied += 1
        say("Mood " + str(rank) + " '" + name + "': " + str(copied) + " animations")
    return True


def install_moods(data_folder: str) -> None:
    """Copies the folders of the moods from build\\meshes, after taking away the ones of an earlier build"""
    source_root = os.path.join(BUILD_FOLDER, OAR_FOLDER, MOOD_FOLDER_NAME)
    target_root = os.path.join(data_folder, OAR_FOLDER, MOOD_FOLDER_NAME)
    try:
        if os.path.isdir(target_root):
            shutil.rmtree(target_root)
        shutil.copytree(source_root, target_root)
    except OSError as error:
        raise BuildError("Could not copy the animations of the moods to " + target_root + ": " + str(error))
    say("Copied  " + target_root)


# ------------------------------------------------------------------ install

def copy_file(source: str, target_folder: str) -> None:
    os.makedirs(target_folder, exist_ok=True)
    target = os.path.join(target_folder, os.path.basename(source))
    try:
        shutil.copyfile(source, target)
    except PermissionError:
        raise BuildError("No permission to write " + target + ". Is the game still running? "
                         "Otherwise start this from a terminal that runs as administrator.")
    say("Copied  " + target)


def activate_plugin(plugins_file: str) -> None:
    """Skyrim only loads plugins that are listed in plugins.txt with a star in front"""
    wanted_line = "*" + PLUGIN_NAME
    lines = []
    if os.path.isfile(plugins_file):
        with open(plugins_file, "r", encoding="latin-1") as opened:
            lines = opened.read().splitlines()
    for line in lines:
        if line.strip().lower() == wanted_line.lower():
            say("Already active in " + plugins_file)
            return
    lines = [line for line in lines if line.strip().lower() != PLUGIN_NAME.lower()]
    lines.append(wanted_line)
    os.makedirs(os.path.dirname(plugins_file), exist_ok=True)
    with open(plugins_file, "w", encoding="latin-1", newline="\r\n") as opened:
        opened.write("\n".join(lines) + "\n")
    say("Activated in " + plugins_file)


def check_address_library(game_folder: str, skse_plugins_folder: str, is_vr: bool = True) -> None:
    """The DLLs only load if the Address Library for this game is in SKSE\\Plugins: for Skyrim VR a file
    version-....csv, for Skyrim Special Edition a file version....bin"""
    pattern = ADDRESS_LIBRARY_PATTERN if is_vr else ADDRESS_LIBRARY_PATTERN_SE
    if len(glob.glob(os.path.join(skse_plugins_folder, pattern))) > 0:
        return
    if not is_vr:
        say("WARNING: No Address Library (" + pattern + ") in " + skse_plugins_folder + ". Without it " + HTTP_PLUGIN + " does not load.")
        return
    for current, folders, files in os.walk(game_folder):
        if current.count(os.sep) - game_folder.rstrip("\\/").count(os.sep) >= 3:
            del folders[:]
        for candidate in files:
            if candidate.lower().startswith("version-") and candidate.lower().endswith(".csv"):
                say("The Address Library was in the wrong place: " + os.path.join(current, candidate))
                copy_file(os.path.join(current, candidate), skse_plugins_folder)
                return
    say("WARNING: No Address Library (version-....csv) in " + skse_plugins_folder + ". Without it " + HTTP_PLUGIN + " does not load.")


def read_game_choice(settings_file: str) -> tuple:
    """Reads from the settings of the companion server which game is played

    Returns:
        Whether it is Skyrim VR, the folder of that game, and one line that says where this came from.
        Without the file it is Skyrim VR in its usual folder
    """
    parser = configparser.ConfigParser(interpolation=None)
    try:
        with open(settings_file, "r", encoding="utf-8-sig") as opened:
            parser.read_file(opened)
    except (OSError, configparser.Error, UnicodeDecodeError) as error:
        return True, DEFAULT_GAME_FOLDER, "No settings read from " + settings_file + " (" + str(error) + "), so the game is Skyrim VR"

    def read(key: str) -> str:
        return parser.get(SETTINGS_SECTION, key, fallback="").strip().strip('"').strip()

    is_vr = read(SETTINGS_KEY_VR).lower() not in SETTINGS_OFF_WORDS
    if is_vr:
        return True, read(SETTINGS_KEY_GAME_FOLDER) or DEFAULT_GAME_FOLDER, "Skyrim VR, as " + settings_file + " says (vr = on)"
    return False, read(SETTINGS_KEY_GAME_FOLDER_SE) or DEFAULT_GAME_FOLDER_SE, "Skyrim Special Edition, as " + settings_file + " says (vr = off)"


def read_voice_folders() -> List[str]:
    names = []
    with open(os.path.join(HERE, VOICE_FOLDERS_FILE), "r", encoding="utf-8") as opened:
        for line in opened.read().splitlines():
            if line.strip() != "" and not line.strip().startswith("#"):
                names.append(line.strip())
    return names


def write_silence(file: str) -> None:
    with wave.open(file, "wb") as opened:
        opened.setnchannels(1)
        opened.setsampwidth(2)
        opened.setframerate(SILENCE_SAMPLE_RATE)
        opened.writeframes(b"\x00\x00" * int(SILENCE_SAMPLE_RATE * SILENCE_SECONDS))


def install_voice_folders(data_folder: str) -> None:
    """Prepares the folders for the command say. The game only finds sound files that were there when it started,
    so every voice gets its folder with silent files, which the companion server overwrites later.
    The server does not run as administrator, so the normal users of this PC get the right to write there"""
    voice_root = os.path.join(data_folder, "Sound", "Voice", PLUGIN_NAME)
    created = 0
    try:
        for voice in read_voice_folders():
            voice_folder = os.path.join(voice_root, voice)
            os.makedirs(voice_folder, exist_ok=True)
            for file_name in VOICE_LINE_FILES:
                file = os.path.join(voice_folder, file_name)
                if not os.path.isfile(file):
                    write_silence(file)
                    created += 1
    except OSError as error:
        raise BuildError("Could not prepare the voice folders in " + voice_root + ": " + str(error))
    say("Voice folders for 'say' are in " + voice_root + " (" + str(created) + " new silent files)")
    if os.name == "nt":
        if run(["icacls", voice_root, "/grant", WINDOWS_USERS_GROUP + ":(OI)(CI)M", "/T", "/Q"], voice_root) != 0:
            say("WARNING: Could not give the users of this PC the right to write into " + voice_root
                + ". Then the companion server can only make the companion speak if it runs as administrator.")


def install_seq_file(data_folder: str) -> None:
    seq_folder = os.path.join(data_folder, "Seq")
    seq_file = os.path.join(seq_folder, os.path.splitext(PLUGIN_NAME)[0] + ".seq")
    try:
        os.makedirs(seq_folder, exist_ok=True)
        with open(seq_file, "wb") as opened:
            for quest_id in SEQ_QUEST_IDS:
                opened.write(struct.pack("<I", quest_id))
    except OSError as error:
        raise BuildError("Could not write " + seq_file + ": " + str(error))
    say("Written " + seq_file)


def install_files(data_folder: str, compiled_files: List[str], plugin: str, is_vr: bool, has_moods: bool) -> None:
    """Copies everything the game needs into a Data folder, or into the folder of the mod in Mod Organizer"""
    skse_plugins_folder = os.path.join(data_folder, "SKSE", "Plugins")
    copy_file(plugin, data_folder)
    for compiled_file in compiled_files:
        copy_file(compiled_file, os.path.join(data_folder, "Scripts"))
    http_plugin = os.path.join(REPO_FOLDER, "SKSE", "Plugins", HTTP_PLUGIN)
    if not is_vr:
        http_plugin = os.path.join(SE_PLUGINS_FOLDER, HTTP_PLUGIN)
        if not os.path.isfile(http_plugin):
            raise BuildError(http_plugin + " is missing. Skyrim Special Edition needs the SKSE_HTTP.dll of the "
                             "'Mantella 1.7.104 SKSE Plugin Fix' (Nexus) in " + SE_PLUGINS_FOLDER + ".")
    copy_file(http_plugin, skse_plugins_folder)
    native_plugin = os.path.join(OWN_PLUGINS_FOLDER, NATIVE_PLUGIN)
    if os.path.isfile(native_plugin):
        copy_file(native_plugin, skse_plugins_folder)
    else:
        say("NOTE: " + native_plugin + " is missing. The mod works without it, but the AI does not get the quests. "
            "Download the DLL from the last successful build of the plugin repository on GitHub (Actions, Artifacts) and put it there.")
    install_voice_folders(data_folder)
    install_seq_file(data_folder)
    if has_moods:
        install_moods(data_folder)


def install(game_folder: str, plugins_file: str, compiled_files: List[str], plugin: str, is_vr: bool = True, has_moods: bool = False) -> None:
    data_folder = os.path.join(game_folder, "Data")
    if not os.path.isdir(data_folder):
        raise BuildError("No Data folder in " + game_folder + ". Pass the game folder with --game <folder>.")
    say()
    say("Installing into " + game_folder)
    install_files(data_folder, compiled_files, plugin, is_vr, has_moods)
    check_address_library(game_folder, os.path.join(data_folder, "SKSE", "Plugins"), is_vr)
    activate_plugin(plugins_file)
    if len(glob.glob(os.path.join(game_folder, "skse*_loader.exe"))) == 0:
        say("WARNING: No SKSE loader (skse..._loader.exe) in " + game_folder + ". The mod needs SKSE.")


def install_into_mod(mod_folder: str, compiled_files: List[str], plugin: str, is_vr: bool, has_moods: bool) -> None:
    """Like install, but into the folder of the mod in Mod Organizer: that one ticks the plugin and has SKSE and the
    Address Library in other mods"""
    if mod_folder == "":
        raise BuildError("No folder of the mod in Mod Organizer: set mod_folder in the settings of the companion server, or pass --mod-folder <folder>.")
    if not os.path.isdir(os.path.dirname(mod_folder.rstrip("\\/"))):
        raise BuildError("The mods folder " + os.path.dirname(mod_folder.rstrip("\\/")) + " does not exist. Check mod_folder in the settings.")
    os.makedirs(mod_folder, exist_ok=True)
    say()
    say("Installing into the mod folder " + mod_folder + " (close Mod Organizer first, or it may not see the new files until it refreshes)")
    install_files(mod_folder, compiled_files, plugin, is_vr, has_moods)
    say("In Mod Organizer: tick the mod '" + os.path.basename(mod_folder.rstrip("\\/")) + "' and the plugin " + PLUGIN_NAME + ", if they are not ticked yet.")


def find_animations_folder(mod_folders: List[str]) -> str:
    """The mods folder the animations of the moods come from: the first one a mod folder is in that holds one of
    the mods MOODS names (Nolvus has them, another Mod Organizer may not). "" without mod folders"""
    parents = [os.path.dirname(folder.rstrip("\\/")) for folder in mod_folders]
    wanted_mods = {mod for _, _, sources in MOODS for mod, _, _, _ in sources}
    for parent in parents:
        if any(os.path.isdir(os.path.join(parent, mod)) for mod in wanted_mods):
            return parent
    return parents[0] if len(parents) > 0 else ""


def prepare_game_voice_folders(game_folder: str) -> None:
    """The companion server puts the voice into the Data folder of the game first (and from there into the folders of
    voice_also_to), and it only speaks if the folder of the voice is there. So the voice folders stay in the game
    folder, even when the mod itself only goes into Mod Organizer"""
    data_folder = os.path.join(game_folder, "Data")
    if os.path.isdir(data_folder):
        install_voice_folders(data_folder)
    else:
        say("NOTE: No Data folder in " + game_folder + ", so no voice folders there. The companion server needs them for 'say'.")


def read_setting(settings_file: str, key: str) -> str:
    """One value of the settings of the companion server ("" if there is none)"""
    parser = configparser.ConfigParser(interpolation=None)
    try:
        with open(settings_file, "r", encoding="utf-8-sig") as opened:
            parser.read_file(opened)
    except (OSError, configparser.Error, UnicodeDecodeError):
        return ""
    return parser.get(SETTINGS_SECTION, key, fallback="").strip().strip('"').strip()


def main() -> int:
    global log_handle
    parser = argparse.ArgumentParser(description="Builds the companion mod (scripts and plugin)")
    parser.add_argument("--install", action="store_true", help="Copy the result into the game folder and activate the plugin")
    parser.add_argument("--creation-kit", default=DEFAULT_CREATION_KIT_FOLDER, help="Folder of the Creation Kit (default: %(default)s)")
    parser.add_argument("--settings", default=os.path.join(os.path.dirname(REPO_FOLDER), "Mantella", "companion.ini"),
                        help="The settings of the companion server, which say whether the game is Skyrim VR or Skyrim Special Edition "
                             "and where it is (default: %(default)s)")
    parser.add_argument("--game", default="", help="Folder of the game (default: the one the settings name)")
    parser.add_argument("--plugins-file", default="", help="The plugins.txt of the game (default: the one of the game the settings name, below %%LOCALAPPDATA%%)")
    parser.add_argument("--mod", action="store_true", help="The same as --install")
    parser.add_argument("--mod-folder", default="", help="The folders of the mod in Mod Organizer, several with ; between them "
                                                         "(default: mod_folder in the settings)")
    parser.add_argument("--animations-from", default="", help="The mods folder of Mod Organizer the animations of the moods are taken from "
                                                               "(default: the first folder a mod folder is in that holds them)")
    arguments = parser.parse_args()
    if arguments.mod_folder == "":
        arguments.mod_folder = read_setting(arguments.settings, SETTINGS_KEY_MOD_FOLDER)
    mod_folders = [part.strip().strip('"').strip() for part in arguments.mod_folder.split(";") if part.strip().strip('"').strip() != ""]
    if arguments.animations_from == "":
        arguments.animations_from = find_animations_folder(mod_folders)
    is_vr, settings_game_folder, game_note = read_game_choice(arguments.settings)
    if arguments.game == "":
        arguments.game = settings_game_folder
    if arguments.plugins_file == "":
        arguments.plugins_file = os.path.join(os.environ.get("LOCALAPPDATA", ""), DEFAULT_APPDATA_NAME if is_vr else DEFAULT_APPDATA_NAME_SE, "plugins.txt")

    os.makedirs(BUILD_FOLDER, exist_ok=True)
    log_handle = open(LOG_FILE, "w", encoding="utf-8")
    try:
        say("Game: " + game_note)
        say("Game folder: " + arguments.game)
        compiled_files = compile_scripts(arguments.creation_kit, arguments.game)
        plugin = build_plugin()
        has_moods = build_moods(arguments.animations_from)
        if (arguments.install or arguments.mod) and len(mod_folders) > 0:
            for mod_folder in mod_folders:
                install_into_mod(mod_folder, compiled_files, plugin, is_vr, has_moods)
            prepare_game_voice_folders(arguments.game)
        elif arguments.install or arguments.mod:
            install(arguments.game, arguments.plugins_file, compiled_files, plugin, is_vr, has_moods)
        say()
        if arguments.install or arguments.mod:
            say("DONE. Built and installed. Start the game through the SKSE loader.")
        else:
            say("DONE. The result is in " + BUILD_FOLDER + ". To put it into the game: python build.py --install")
        return 0
    except BuildError as error:
        say()
        say("FAILED: " + str(error))
        return 1
    finally:
        log_handle.close()


if __name__ == "__main__":
    sys.exit(main())
