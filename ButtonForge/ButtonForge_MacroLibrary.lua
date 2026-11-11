--[[
    ButtonForge Macro Library for WotLK 3.3.5a
    v1.70.004: folder-tree/deep-folder helpers, delete-all support, and safer import confirmation hooks.
    v1.70.003: adds macro import undo/redo, raw cache auto-detect, and Macro Manager polish.
    v1.70.002: adds standalone Macro Manager helpers and macros-cache.txt paste import.
    v1.70.001: adds folders, icon-picker/drag support, and SDM/MacroBank import.
    v1.70.000: adds global ButtonForge-owned macro storage, import/export,
    Blizzard macro import, and assignment to ButtonForge buttons.

    These are not Blizzard /macro slots. They live in ButtonForgeGlobalSettings
    and are executed only through ButtonForge secure buttons/keybinds.
]]

local Util = BFUtil;

local BFML_NAME_MAX = 64;
local BFML_BODY_MAX = 1024;
local BFML_SOFT_CAP = 500;
local BFML_PREFIX = "BFMACRO:1:";
local BFML_HISTORY_MAX = 10;
local BFML_UndoStack = {};
local BFML_RedoStack = {};
local BFML_B64 = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/";
local BFML_LOOKUP = nil;

local function BFML_Print(msg, r, g, b)
    if DEFAULT_CHAT_FRAME then DEFAULT_CHAT_FRAME:AddMessage("ButtonForge Macros: "..tostring(msg), r or 0.5, g or 1, b or 0, 1); end
end

local function BFML_Trim(s)
    s = tostring(s or "");
    s = string.gsub(s, "^%s+", "");
    s = string.gsub(s, "%s+$", "");
    return s;
end

local function BFML_Key(name)
    name = BFML_Trim(name);
    if name == "" then return nil; end
    return string.upper(name);
end

local function BFML_DeepCopy(v)
    if Util and Util.deepcopy then return Util.deepcopy(v); end
    if type(v) ~= "table" then return v; end
    local out = {};
    for k, val in pairs(v) do out[BFML_DeepCopy(k)] = BFML_DeepCopy(val); end
    return out;
end

local function BFML_Ensure()
    if type(ButtonForgeGlobalSettings) ~= "table" then ButtonForgeGlobalSettings = {}; end
    if type(ButtonForgeGlobalSettings.BFMacroLibrary) ~= "table" then ButtonForgeGlobalSettings.BFMacroLibrary = {}; end
    local lib = ButtonForgeGlobalSettings.BFMacroLibrary;
    if type(lib.Entries) ~= "table" then lib.Entries = {}; end
    if type(lib.Folders) ~= "table" then lib.Folders = {}; end
    return lib;
end


local function BFML_SnapshotLibrary()
    return BFML_DeepCopy(BFML_Ensure());
end

-- Visit current/profile/spec action records, but leave recovery backups intact.
local function BFML_VisitSavedActions(visit)
    local pending, seen = {}, {};
    if ButtonForgeSave and type(ButtonForgeSave.Bars) == "table" then pending[#pending+1] = ButtonForgeSave.Bars; end
    if type(ButtonForgeGlobalProfiles) == "table" then pending[#pending+1] = ButtonForgeGlobalProfiles; end
    while #pending > 0 do
        local value = table.remove(pending);
        if not seen[value] then
            seen[value] = true;
            if value.Mode == "bfmacro" then visit(value); end
            for _, child in pairs(value) do
                if type(child) == "table" and not seen[child] then pending[#pending+1] = child; end
            end
        end
    end
end

local function BFML_SyncSavedActions()
    local lib = BFML_Ensure();
    BFML_VisitSavedActions(function(bs)
        local entry = lib.Entries[BFML_Key(bs.BFMacroLibraryName or bs.BFMacroName)];
        if type(entry) == "table" then
            bs.BFMacroLibraryName = entry.Name; bs.BFMacroName = entry.Name;
            bs.BFMacroBody = entry.Body; bs.BFMacroIcon = entry.Icon;
        end
    end);
end

local function BFML_RestoreLibrary(snapshot)
    if type(ButtonForgeGlobalSettings) ~= "table" then ButtonForgeGlobalSettings = {}; end
    ButtonForgeGlobalSettings.BFMacroLibrary = BFML_DeepCopy(snapshot or { Entries = {}, Folders = {} });
    BFML_Ensure();
    BFML_SyncSavedActions();
    if Util.RefreshBFMacroButtons then Util.RefreshBFMacroButtons(); end
    if ButtonForge_RefreshBFMacroManager then ButtonForge_RefreshBFMacroManager(); end
    if ButtonForge_FullUI_Refresh then ButtonForge_FullUI_Refresh(); end
end

local function BFML_PushUndo(label)
    table.insert(BFML_UndoStack, { Label = tostring(label or "Macro library change"), Date = date("%H:%M:%S"), Snapshot = BFML_SnapshotLibrary() });
    while #BFML_UndoStack > BFML_HISTORY_MAX do table.remove(BFML_UndoStack, 1); end
    BFML_RedoStack = {};
end

local function BFML_HistoryLabel(stack)
    local h = stack and stack[#stack];
    if not h then return "Nothing available."; end
    return tostring(h.Label or "Macro library change").." at "..tostring(h.Date or "?");
end

local function BFML_Count()
    local lib = BFML_Ensure();
    local n = 0;
    for _ in pairs(lib.Entries) do n = n + 1; end
    return n;
end

local function BFML_NormalizeName(name)
    name = BFML_Trim(name);
    if string.len(name) > BFML_NAME_MAX then name = string.sub(name, 1, BFML_NAME_MAX); end
    return name;
end

local function BFML_ValidateNameBody(name, body)
    name = BFML_NormalizeName(name);
    body = tostring(body or "");
    if name == "" then return nil, nil, "Macro name is empty."; end
    if string.len(name) > BFML_NAME_MAX then return nil, nil, "Macro name is too long."; end
    if string.len(body) > BFML_BODY_MAX then return nil, nil, "Macro body is too long. Limit is "..tostring(BFML_BODY_MAX).." characters for v1.70.004."; end
    return name, body, nil;
end

local function BFML_UniqueName(base)
    base = BFML_NormalizeName(base ~= "" and base or "BF Macro");
    local key = BFML_Key(base);
    local lib = BFML_Ensure();
    if key and not lib.Entries[key] then return base; end
    local i = 2;
    while true do
        local suffix = " "..tostring(i);
        local candidate = string.sub(base, 1, math.max(1, BFML_NAME_MAX - string.len(suffix)))..suffix;
        if not lib.Entries[BFML_Key(candidate)] then return candidate; end
        i = i + 1;
    end
end

local function BFML_SortNames(names)
    table.sort(names, function(a,b) return string.lower(tostring(a)) < string.lower(tostring(b)); end);
    return names;
end

local function BFML_FolderKey(name)
    name = BFML_Trim(name);
    if name == "" or name == "All folders" or name == "Unfiled" then return nil; end
    return string.upper(name);
end

local function BFML_NormalizeFolder(name)
    name = BFML_Trim(name);
    if name == "" or name == "All folders" or name == "Unfiled" then return nil; end
    if string.len(name) > 96 then name = string.sub(name, 1, 96); end
    return name;
end

local function BFML_EnsureFolder(name)
    local folder = BFML_NormalizeFolder(name);
    if not folder then return nil; end
    local lib = BFML_Ensure();
    local key = BFML_FolderKey(folder);
    if key and type(lib.Folders[key]) ~= "table" then
        lib.Folders[key] = { Name = folder, Date = date("%c") };
    end
    return folder;
end

local function BFML_FolderMatches(entryFolder, selectedFolder)
    selectedFolder = BFML_Trim(selectedFolder or "All folders");
    if selectedFolder == "" or selectedFolder == "All folders" then return true; end
    entryFolder = BFML_Trim(entryFolder or "");
    if selectedFolder == "Unfiled" then return entryFolder == ""; end
    return string.upper(entryFolder) == string.upper(selectedFolder);
end

local function BFML_Base64Encode(data)
    data = tostring(data or "");
    local out = {};
    local i = 1;
    while i <= string.len(data) do
        local a = string.byte(data, i) or 0;
        local b = string.byte(data, i + 1) or 0;
        local c = string.byte(data, i + 2) or 0;
        local n = a * 65536 + b * 256 + c;
        local c1 = math.floor(n / 262144) % 64;
        local c2 = math.floor(n / 4096) % 64;
        local c3 = math.floor(n / 64) % 64;
        local c4 = n % 64;
        table.insert(out, string.sub(BFML_B64, c1 + 1, c1 + 1));
        table.insert(out, string.sub(BFML_B64, c2 + 1, c2 + 1));
        if i + 1 <= string.len(data) then table.insert(out, string.sub(BFML_B64, c3 + 1, c3 + 1)); else table.insert(out, "="); end
        if i + 2 <= string.len(data) then table.insert(out, string.sub(BFML_B64, c4 + 1, c4 + 1)); else table.insert(out, "="); end
        i = i + 3;
    end
    return table.concat(out);
end

local function BFML_Base64Decode(data)
    data = string.gsub(tostring(data or ""), "%s+", "");
    if not BFML_LOOKUP then
        BFML_LOOKUP = {};
        for i=1,string.len(BFML_B64) do BFML_LOOKUP[string.sub(BFML_B64,i,i)] = i - 1; end
    end
    local out = {};
    local i = 1;
    while i <= string.len(data) do
        local s1, s2, s3, s4 = string.sub(data,i,i), string.sub(data,i+1,i+1), string.sub(data,i+2,i+2), string.sub(data,i+3,i+3);
        local c1, c2 = BFML_LOOKUP[s1], BFML_LOOKUP[s2];
        if c1 == nil or c2 == nil then return nil, "bad base64"; end
        local c3 = (s3 ~= "=") and BFML_LOOKUP[s3] or 0;
        local c4 = (s4 ~= "=") and BFML_LOOKUP[s4] or 0;
        if s3 ~= "=" and c3 == nil then return nil, "bad base64"; end
        if s4 ~= "=" and c4 == nil then return nil, "bad base64"; end
        local n = c1 * 262144 + c2 * 4096 + c3 * 64 + c4;
        table.insert(out, string.char(math.floor(n / 65536) % 256));
        if s3 ~= "=" then table.insert(out, string.char(math.floor(n / 256) % 256)); end
        if s4 ~= "=" then table.insert(out, string.char(n % 256)); end
        i = i + 4;
    end
    return table.concat(out);
end

local function BFML_SortKeys(t)
    local keys = {};
    for k in pairs(t or {}) do table.insert(keys, k); end
    table.sort(keys, function(a,b) return tostring(a) < tostring(b); end);
    return keys;
end

local function BFML_Serialize(v, depth)
    depth = (depth or 0) + 1;
    if depth > 50 then return "nil"; end
    local tv = type(v);
    if tv == "nil" then return "nil"; end
    if tv == "number" then return tostring(v); end
    if tv == "boolean" then return v and "true" or "false"; end
    if tv == "string" then return string.format("%q", v); end
    if tv ~= "table" then return "nil"; end
    local out = {"{"};
    local keys = BFML_SortKeys(v);
    for i=1,#keys do
        local k = keys[i]; local val = v[k];
        if type(val) ~= "function" and type(val) ~= "userdata" and type(val) ~= "thread" then
            table.insert(out, "["); table.insert(out, BFML_Serialize(k, depth)); table.insert(out, "]="); table.insert(out, BFML_Serialize(val, depth)); table.insert(out, ",");
        end
    end
    table.insert(out, "}");
    return table.concat(out);
end

local function BFML_LoadTable(s)
    if not Util.ParseSerializedTable then return nil, "Data parser is not loaded."; end
    return Util.ParseSerializedTable(s);
end

local function BFML_DecodeString(s)
    s = BFML_Trim(s);
    if #s > (Util.MaxSerializedBytes or 8388608) * 4 / 3 + 1024 then return nil, "Export string is too large."; end
    if string.sub(s, 1, string.len(BFML_PREFIX)) ~= BFML_PREFIX then return nil, "Not a ButtonForge macro export string."; end
    local decoded, err = BFML_Base64Decode(string.sub(s, string.len(BFML_PREFIX) + 1));
    if not decoded then return nil, err; end
    local package, loadErr = BFML_LoadTable(decoded);
    if not package then return nil, loadErr; end
    if package.Magic ~= "ButtonForgeMacroLibrary" then return nil, "Wrong macro export magic."; end
    if type(package.Data) ~= "table" or type(package.Data.Macros) ~= "table" then return nil, "Invalid macro export data."; end
    for i = 1, #package.Data.Macros do
        local entry = package.Data.Macros[i];
        if type(entry) ~= "table" or type(entry.Name) ~= "string" or (entry.Body ~= nil and type(entry.Body) ~= "string")
            or (entry.Icon ~= nil and type(entry.Icon) ~= "string") or (entry.Folder ~= nil and type(entry.Folder) ~= "string") then
            return nil, "Invalid macro entry.";
        end
    end
    return package;
end

local function BFML_FindActiveBar(name)
    if BF_FindActiveBarByName then
        local b = BF_FindActiveBarByName(name);
        if b then return b; end
    end
    local idx = tonumber(name);
    if idx and Util and Util.ActiveBars and Util.ActiveBars[idx] then return Util.ActiveBars[idx]; end
    local upper = string.upper(tostring(name or ""));
    if Util and Util.ActiveBars then
        for i=1,#Util.ActiveBars do
            local bar = Util.ActiveBars[i];
            local label = bar and bar.BarSave and bar.BarSave.Label;
            if upper == string.upper("#"..tostring(i)) then return bar; end
            if label and string.upper(tostring(label)) == upper then return bar; end
        end
    end
    return nil;
end

function Util.GetBFMacroLimits()
    return BFML_NAME_MAX, BFML_BODY_MAX, BFML_SOFT_CAP;
end

function Util.GetBFMacroCount()
    return BFML_Count();
end

function Util.GetBFMacroImportUndoSummary()
    return BFML_HistoryLabel(BFML_UndoStack);
end

function Util.GetBFMacroImportRedoSummary()
    return BFML_HistoryLabel(BFML_RedoStack);
end

function Util.UndoBFMacroLibraryImport()
    local h = BFML_UndoStack[#BFML_UndoStack];
    if not h then BFML_Print("Nothing to undo.", 1, 0.82, 0); return false; end
    table.remove(BFML_UndoStack, #BFML_UndoStack);
    table.insert(BFML_RedoStack, { Label = "Redo " .. tostring(h.Label or "macro import"), Date = date("%H:%M:%S"), Snapshot = BFML_SnapshotLibrary() });
    while #BFML_RedoStack > BFML_HISTORY_MAX do table.remove(BFML_RedoStack, 1); end
    BFML_RestoreLibrary(h.Snapshot);
    BFML_Print("Undid: "..tostring(h.Label or "macro import"), 0.7, 1, 0.2);
    return true;
end

function Util.RedoBFMacroLibraryImport()
    local h = BFML_RedoStack[#BFML_RedoStack];
    if not h then BFML_Print("Nothing to redo.", 1, 0.82, 0); return false; end
    table.remove(BFML_RedoStack, #BFML_RedoStack);
    table.insert(BFML_UndoStack, { Label = "Undo " .. tostring(h.Label or "macro redo"), Date = date("%H:%M:%S"), Snapshot = BFML_SnapshotLibrary() });
    while #BFML_UndoStack > BFML_HISTORY_MAX do table.remove(BFML_UndoStack, 1); end
    BFML_RestoreLibrary(h.Snapshot);
    BFML_Print("Redid macro-library change.", 0.7, 1, 0.2);
    return true;
end

function Util.GetBFMacroNames(search, folder)
    local lib = BFML_Ensure();
    local q = string.lower(BFML_Trim(search or ""));
    local names = {};
    for key, entry in pairs(lib.Entries) do
        if type(entry) == "table" and BFML_FolderMatches(entry.Folder, folder) then
            local name = entry.Name or key;
            local body = entry.Body or "";
            local f = entry.Folder or "Unfiled";
            local hay = string.lower(tostring(name).."\n"..tostring(body).."\n"..tostring(f));
            if q == "" or string.find(hay, q, 1, true) then table.insert(names, name); end
        end
    end
    return BFML_SortNames(names);
end

function Util.GetBFMacroFolderNames()
    local lib = BFML_Ensure();
    local names = { "All folders", "Unfiled" };
    for key, folder in pairs(lib.Folders) do
        if type(folder) == "table" and folder.Name and folder.Name ~= "" then table.insert(names, folder.Name); end
    end
    table.sort(names, function(a,b)
        if a == "All folders" then return true; end
        if b == "All folders" then return false; end
        if a == "Unfiled" then return true; end
        if b == "Unfiled" then return false; end
        return string.lower(tostring(a)) < string.lower(tostring(b));
    end);
    return names;
end


function Util.GetBFMacroFolderCounts()
    local lib = BFML_Ensure();
    local counts = { ["All folders"] = 0, ["Unfiled"] = 0 };
    for _, entry in pairs(lib.Entries) do
        if type(entry) == "table" then
            counts["All folders"] = (counts["All folders"] or 0) + 1;
            local folder = BFML_Trim(entry.Folder or "");
            if folder == "" then folder = "Unfiled"; end
            counts[folder] = (counts[folder] or 0) + 1;
        end
    end
    return counts;
end

function Util.CreateBFMacroFolder(name)
    local folder = BFML_NormalizeFolder(name);
    if not folder then BFML_Print("Folder name is empty.", 1, 0.2, 0.2); return false; end
    local lib = BFML_Ensure();
    local key = BFML_FolderKey(folder);
    if lib.Folders[key] then BFML_Print("A BF macro folder with that name already exists.", 1, 0.2, 0.2); return false; end
    lib.Folders[key] = { Name = folder, Date = date("%c") };
    BFML_Print("Created BF macro folder '"..folder.."'.", 0.7, 1, 0.2);
    return true, folder;
end

function Util.RenameBFMacroFolder(oldName, newName)
    local oldFolder = BFML_NormalizeFolder(oldName);
    local newFolder = BFML_NormalizeFolder(newName);
    if not oldFolder or not newFolder then BFML_Print("Select a folder and type a new name.", 1, 0.2, 0.2); return false; end
    local lib = BFML_Ensure();
    local oldKey, newKey = BFML_FolderKey(oldFolder), BFML_FolderKey(newFolder);
    if not lib.Folders[oldKey] then BFML_Print("Source folder not found.", 1, 0.2, 0.2); return false; end
    if newKey ~= oldKey and lib.Folders[newKey] then BFML_Print("A BF macro folder with that name already exists.", 1, 0.2, 0.2); return false; end
    lib.Folders[oldKey] = nil;
    lib.Folders[newKey] = { Name = newFolder, Date = date("%c") };
    for _, entry in pairs(lib.Entries) do if type(entry) == "table" and BFML_FolderMatches(entry.Folder, oldFolder) then entry.Folder = newFolder; end end
    BFML_Print("Renamed BF macro folder '"..oldFolder.."' -> '"..newFolder.."'.", 0.7, 1, 0.2);
    return true, newFolder;
end

function Util.DeleteBFMacroFolder(name)
    local folder = BFML_NormalizeFolder(name);
    if not folder then BFML_Print("Built-in folder filters cannot be deleted.", 1, 0.2, 0.2); return false; end
    local lib = BFML_Ensure();
    local key = BFML_FolderKey(folder);
    if not lib.Folders[key] then BFML_Print("Folder not found.", 1, 0.2, 0.2); return false; end
    lib.Folders[key] = nil;
    local moved = 0;
    for _, entry in pairs(lib.Entries) do
        if type(entry) == "table" and BFML_FolderMatches(entry.Folder, folder) then entry.Folder = nil; moved = moved + 1; end
    end
    BFML_Print("Deleted folder '"..folder.."'. Moved "..tostring(moved).." macro(s) to Unfiled.", 1, 0.82, 0);
    return true;
end


function Util.RenameBFMacroFolderRecursive(oldName, newName)
    local oldFolder = BFML_NormalizeFolder(oldName);
    local newFolder = BFML_NormalizeFolder(newName);
    if not oldFolder or not newFolder then BFML_Print("Select a folder and type a new name.", 1, 0.2, 0.2); return false; end
    local lib = BFML_Ensure();
    local oldKey, newKey = BFML_FolderKey(oldFolder), BFML_FolderKey(newFolder);
    if not oldKey then return false; end
    if newKey ~= oldKey and lib.Folders[newKey] then BFML_Print("A BF macro folder with that name already exists.", 1, 0.2, 0.2); return false; end
    local oldPrefix = oldFolder .. " / ";
    local changed = 0;
    local rebuilt = {};
    for key, folder in pairs(lib.Folders) do
        if type(folder) == "table" and folder.Name then
            local fname = tostring(folder.Name);
            local replacement = nil;
            if string.upper(fname) == string.upper(oldFolder) then
                replacement = newFolder;
            elseif string.upper(string.sub(fname, 1, string.len(oldPrefix))) == string.upper(oldPrefix) then
                replacement = newFolder .. string.sub(fname, string.len(oldFolder) + 1);
            end
            if replacement then
                rebuilt[BFML_FolderKey(replacement)] = { Name = replacement, Date = date("%c") };
                changed = changed + 1;
            else
                rebuilt[key] = folder;
            end
        end
    end
    lib.Folders = rebuilt;
    for _, entry in pairs(lib.Entries) do
        if type(entry) == "table" and type(entry.Folder) == "string" then
            local ef = tostring(entry.Folder);
            if string.upper(ef) == string.upper(oldFolder) then
                entry.Folder = newFolder;
            elseif string.upper(string.sub(ef, 1, string.len(oldPrefix))) == string.upper(oldPrefix) then
                entry.Folder = newFolder .. string.sub(ef, string.len(oldFolder) + 1);
            end
        end
    end
    BFML_Print("Renamed BF macro folder tree '"..oldFolder.."' -> '"..newFolder.."'.", 0.7, 1, 0.2);
    return true, newFolder, changed;
end

function Util.DeleteBFMacroFolderRecursive(name)
    local folder = BFML_NormalizeFolder(name);
    if not folder then BFML_Print("Built-in folder filters cannot be deleted.", 1, 0.2, 0.2); return false; end
    local lib = BFML_Ensure();
    local prefix = folder .. " / ";
    local removed, moved = 0, 0;
    for key, f in pairs(lib.Folders) do
        if type(f) == "table" and f.Name then
            local fname = tostring(f.Name);
            if string.upper(fname) == string.upper(folder) or string.upper(string.sub(fname, 1, string.len(prefix))) == string.upper(prefix) then
                lib.Folders[key] = nil;
                removed = removed + 1;
            end
        end
    end
    for _, entry in pairs(lib.Entries) do
        if type(entry) == "table" and type(entry.Folder) == "string" then
            local ef = tostring(entry.Folder);
            if string.upper(ef) == string.upper(folder) or string.upper(string.sub(ef, 1, string.len(prefix))) == string.upper(prefix) then
                entry.Folder = nil;
                moved = moved + 1;
            end
        end
    end
    BFML_Print("Deleted folder tree '"..folder.."'. Removed "..tostring(removed).." folder(s); moved "..tostring(moved).." macro(s) to Unfiled.", 1, 0.82, 0);
    return true, removed, moved;
end

function Util.DeleteAllBFMacros()
    BFML_PushUndo("Delete all ButtonForge macros");
    local lib = BFML_Ensure();
    local count = 0;
    for _ in pairs(lib.Entries) do count = count + 1; end
    lib.Entries = {};
    lib.Folders = {};
    BFML_Print("Deleted all ButtonForge macros and folders ("..tostring(count).." macro(s)).", 1, 0.25, 0.25);
    if ButtonForge_RefreshBFMacroManager then ButtonForge_RefreshBFMacroManager(); end
    if ButtonForge_FullUI_Refresh then ButtonForge_FullUI_Refresh(); end
    return true, count;
end

function Util.MoveBFMacroToFolder(name, folder)
    local entry = Util.GetBFMacro(name);
    if not entry then BFML_Print("Select a BF macro first.", 1, 0.2, 0.2); return false; end
    entry.Folder = BFML_EnsureFolder(folder);
    BFML_Print("Moved BF macro '"..tostring(entry.Name or name).."' to "..tostring(entry.Folder or "Unfiled")..".", 0.7, 1, 0.2);
    return true;
end

function Util.GetBFMacro(name)
    local lib = BFML_Ensure();
    local key = BFML_Key(name);
    local e = key and lib.Entries[key];
    if type(e) == "table" then return e, key; end
    return nil, key;
end

function Util.SaveBFMacro(name, body, icon, folder)
    local cleanName, cleanBody, err = BFML_ValidateNameBody(name, body);
    if err then BFML_Print(err, 1, 0.2, 0.2); return false, err; end
    local lib = BFML_Ensure();
    local key = BFML_Key(cleanName);
    local existing = lib.Entries[key];
    lib.Entries[key] = {
        Name = cleanName,
        Body = cleanBody,
        Icon = icon or (type(existing) == "table" and existing.Icon) or "Interface\\Icons\\INV_Misc_Note_06",
        Folder = BFML_EnsureFolder(folder) or (type(existing) == "table" and existing.Folder) or nil,
        Date = date("%c"),
        Char = UnitName("player"),
        Realm = GetRealmName(),
    };
    if BFML_Count() > BFML_SOFT_CAP then BFML_Print("Macro library has more than "..tostring(BFML_SOFT_CAP).." entries. This is allowed, but the UI may get slower.", 1, 0.82, 0); end
    if Util.RefreshBFMacroButtons then Util.RefreshBFMacroButtons(cleanName); end
    BFML_Print("Saved BF macro '"..cleanName.."'.", 0.7, 1, 0.2);
    return true;
end

function Util.CreateBFMacro(name, body, icon, folder)
    local unique = BFML_UniqueName(name or "New BF Macro");
    return Util.SaveBFMacro(unique, body or "", icon, folder), unique;
end

function Util.RenameBFMacro(oldName, newName)
    oldName = BFML_Trim(oldName); newName = BFML_NormalizeName(newName);
    local lib = BFML_Ensure();
    local oldKey = BFML_Key(oldName); local newKey = BFML_Key(newName);
    if not oldKey or not lib.Entries[oldKey] then BFML_Print("Select a BF macro first.", 1, 0.2, 0.2); return false; end
    if not newKey or newName == "" then BFML_Print("New macro name is empty.", 1, 0.2, 0.2); return false; end
    if newKey ~= oldKey and lib.Entries[newKey] then BFML_Print("A BF macro with that name already exists.", 1, 0.2, 0.2); return false; end
    local entry = lib.Entries[oldKey];
    lib.Entries[oldKey] = nil;
    entry.Name = newName; entry.Date = date("%c");
    lib.Entries[newKey] = entry;
    BFML_VisitSavedActions(function(bs)
        if BFML_Key(bs.BFMacroLibraryName or bs.BFMacroName) == oldKey then
            bs.BFMacroLibraryName = newName; bs.BFMacroName = newName;
            bs.BFMacroBody = entry.Body; bs.BFMacroIcon = entry.Icon;
        end
    end);
    if Util.RefreshBFMacroButtons then Util.RefreshBFMacroButtons(newName); end
    BFML_Print("Renamed BF macro '"..oldName.."' -> '"..newName.."'.", 0.7, 1, 0.2);
    return true;
end

function Util.DeleteBFMacro(name)
    local lib = BFML_Ensure();
    local key = BFML_Key(name);
    if not key or not lib.Entries[key] then BFML_Print("Select a BF macro first.", 1, 0.2, 0.2); return false; end
    lib.Entries[key] = nil;
    BFML_Print("Deleted BF macro '"..tostring(name).."'. Assigned buttons keep their last saved macro text as a fallback until changed.", 1, 0.82, 0);
    return true;
end

function Util.DuplicateBFMacro(name, newName)
    local entry = Util.GetBFMacro(name);
    if not entry then BFML_Print("Select a BF macro first.", 1, 0.2, 0.2); return false; end
    newName = newName and BFML_Trim(newName) ~= "" and newName or BFML_UniqueName((entry.Name or name).." Copy");
    if Util.GetBFMacro(newName) then newName = BFML_UniqueName(newName); end
    return Util.SaveBFMacro(newName, entry.Body or "", entry.Icon, entry.Folder), newName;
end

function Util.GetBlizzardMacroNames(search)
    local names = {};
    local q = string.lower(BFML_Trim(search or ""));
    local account, char = GetNumMacros();
    local total = (account or 0) + (char or 0);
    for i=1,total do
        local index = i;
        if i > (account or 0) then index = (BFConst.MAX_ACCOUNT_MACROS or 36) + (i - (account or 0)); end
        local name, texture, body = GetMacroInfo(index);
        if name then
            local label = tostring(index).." - "..tostring(name);
            local hay = string.lower(label.."\n"..tostring(body or ""));
            if q == "" or string.find(hay, q, 1, true) then table.insert(names, label); end
        end
    end
    return names;
end

local function BFML_IndexFromBlizzLabel(label)
    local n = tonumber(string.match(tostring(label or ""), "^(%d+)%s*%-"));
    return n;
end

function Util.ImportBlizzardMacroToBFMacro(labelOrIndex)
    BFML_PushUndo("Import selected Blizzard macro");
    local index = tonumber(labelOrIndex) or BFML_IndexFromBlizzLabel(labelOrIndex);
    if not index then BFML_Print("Select a Blizzard macro first.", 1, 0.2, 0.2); return false; end
    local name, texture, body = GetMacroInfo(index);
    if not name then BFML_Print("Blizzard macro not found.", 1, 0.2, 0.2); return false; end
    local destName = BFML_UniqueName(name);
    local ok = Util.SaveBFMacro(destName, body or "", texture);
    return ok, destName;
end

function Util.ImportAllBlizzardMacrosToBFMacros()
    BFML_PushUndo("Import all Blizzard macros");
    local account, char = GetNumMacros();
    local total = (account or 0) + (char or 0);
    local count = 0;
    for i=1,total do
        local index = i;
        if i > (account or 0) then index = (BFConst.MAX_ACCOUNT_MACROS or 36) + (i - (account or 0)); end
        local name, texture, body = GetMacroInfo(index);
        if name and Util.SaveBFMacro(BFML_UniqueName(name), body or "", texture) then count = count + 1; end
    end
    BFML_Print("Imported "..tostring(count).." Blizzard macro(s) into the ButtonForge macro library.", 0.7, 1, 0.2);
    return count;
end

local BFML_RefreshPending = false;
function Util.RefreshBFMacroButtons(name)
    if InCombatLockdown and InCombatLockdown() then BFML_RefreshPending = true; return false; end
    local key = BFML_Key(name);
    local refreshed = 0;
    for i = 1, #(Util.ActiveButtons or {}) do
        local btn = Util.ActiveButtons[i];
        local bs = btn and btn.ButtonSave or {};
        local macroName = bs.BFMacroLibraryName or bs.BFMacroName or (btn and (btn.BFMacroLibraryName or btn.BFMacroName));
        if btn and btn.Mode == "bfmacro" and (not key or BFML_Key(macroName) == key) and btn.SetCommandExplicitBFMacro then
            btn:SetCommandExplicitBFMacro(macroName, bs.BFMacroBody or btn.BFMacroBody, bs.BFMacroIcon or btn.BFMacroIcon);
            btn:FullRefresh();
            refreshed = refreshed + 1;
        end
    end
    return refreshed;
end
local BFML_RefreshFrame = CreateFrame("Frame");
BFML_RefreshFrame:RegisterEvent("PLAYER_REGEN_ENABLED");
BFML_RefreshFrame:SetScript("OnEvent", function()
    if BFML_RefreshPending then BFML_RefreshPending = false; Util.RefreshBFMacroButtons(); end
end);

function Util.AssignBFMacroToButton(barName, buttonIndex, macroName)
    if InCombatLockdown and InCombatLockdown() then BFML_Print("Cannot assign ButtonForge macros during combat.", 1, 0.2, 0.2); return false; end
    local entry = Util.GetBFMacro(macroName);
    if not entry then BFML_Print("Select a BF macro first.", 1, 0.2, 0.2); return false; end
    local bar = BFML_FindActiveBar(barName);
    if not bar or not bar.Buttons then BFML_Print("Destination bar not found.", 1, 0.2, 0.2); return false; end
    local idx = tonumber(buttonIndex);
    if not idx or idx < 1 or idx > #bar.Buttons then BFML_Print("Destination button must be between 1 and "..tostring(#bar.Buttons)..".", 1, 0.2, 0.2); return false; end
    local button = bar.Buttons[idx];
    if not button or not button.SetCommandBFMacro then BFML_Print("This ButtonForge build cannot assign BF macros to buttons.", 1, 0.2, 0.2); return false; end
    button:SetCommandBFMacro(entry.Name or macroName);
    button:FullRefresh();
    BFML_Print("Assigned BF macro '"..tostring(entry.Name or macroName).."' to "..tostring(bar.BarSave and bar.BarSave.Label or barName).." button "..tostring(idx)..".", 0.7, 1, 0.2);
    return true;
end


function Util.PickupBFMacro(name)
    local entry = Util.GetBFMacro(name);
    if not entry then BFML_Print("Select a BF macro first.", 1, 0.2, 0.2); return false; end
    if not BFUILib or not BFUILib.StartDraggingIcon then BFML_Print("ButtonForge drag helper is not loaded.", 1, 0.2, 0.2); return false; end
    BFUILib.StartDraggingIcon(entry.Icon or "Interface\\Icons\\INV_Misc_Note_06", 32, 32, "bfmacro", entry.Name or name, nil);
    return true;
end

local function BFML_IconFromMaybeIndex(icon)
    if type(icon) == "number" and GetMacroIconInfo then return GetMacroIconInfo(icon) or "Interface\\Icons\\INV_Misc_QuestionMark"; end
    if type(icon) == "string" and icon ~= "" then return icon; end
    return "Interface\\Icons\\INV_Misc_Note_06";
end

function Util.ImportSuperDuperMacroToBFMacros()
    BFML_PushUndo("Import SuperDuperMacro macros");
    if InCombatLockdown and InCombatLockdown() then BFML_Print("Cannot import BF macros during combat.", 1, 0.2, 0.2); return false; end
    if type(sdm_macros) ~= "table" then BFML_Print("SuperDuperMacro saved table 'sdm_macros' was not found. Enable/load SuperDuperMacro first.", 1, 0.35, 0.2); return false; end
    local function folderPath(id, seen)
        if not id then return nil; end
        seen = seen or {};
        if seen[id] then return nil; end
        seen[id] = true;
        local f = sdm_macros[id];
        if type(f) ~= "table" or f.type ~= "c" then return nil; end
        local parent = folderPath(f.container, seen);
        if parent and parent ~= "" then return parent.." / "..tostring(f.name or id); end
        return tostring(f.name or id);
    end
    local count = 0;
    for _, m in pairs(sdm_macros) do
        if type(m) == "table" and (m.type == "b" or m.type == "f") and m.name then
            local folder = folderPath(m.container);
            local name = BFML_UniqueName(tostring(m.name));
            local body = tostring(m.text or "");
            local icon = BFML_IconFromMaybeIndex(m.icon);
            if Util.SaveBFMacro(name, body, icon, folder) then count = count + 1; end
        end
    end
    BFML_Print("Imported "..tostring(count).." SuperDuperMacro macro(s) into ButtonForge.", 0.7, 1, 0.2);
    return true, count;
end

function Util.ImportMacroBankToBFMacros()
    BFML_PushUndo("Import MacroBank macros");
    if InCombatLockdown and InCombatLockdown() then BFML_Print("Cannot import BF macros during combat.", 1, 0.2, 0.2); return false; end
    if type(MacroBankDB) ~= "table" then BFML_Print("MacroBankDB was not found. Enable/load MacroBank first.", 1, 0.35, 0.2); return false; end
    local macros = MacroBankDB.global and MacroBankDB.global.Macros;
    if type(macros) ~= "table" then BFML_Print("MacroBank global macro table was not found.", 1, 0.35, 0.2); return false; end
    local count = 0;
    local seen = {};
    local function walk(cat, prefix)
        if type(cat) ~= "table" or seen[cat] then return; end
        seen[cat] = true;
        local catName = tostring(cat[1] or "MacroBank");
        local folder = (prefix and prefix ~= "") and (prefix.." / "..catName) or catName;
        BFML_EnsureFolder(folder);
        local list = cat[2];
        if type(list) == "table" then
            for i=1,#list do
                local m = list[i];
                if type(m) == "table" then
                    local desc, name, icon, body = m[1], m[2], m[3], m[4];
                    name = name or desc or ("MacroBank Macro "..tostring(i));
                    if body then
                        if Util.SaveBFMacro(BFML_UniqueName(tostring(name)), tostring(body or ""), BFML_IconFromMaybeIndex(icon), folder) then count = count + 1; end
                    end
                end
            end
        end
        local children = cat[3];
        if type(children) == "table" then
            for i=1,#children do
                local child = macros[children[i]] or children[i];
                walk(child, folder);
            end
        end
    end
    for i=1,#macros do walk(macros[i], nil); end
    BFML_Print("Imported "..tostring(count).." MacroBank macro(s) into ButtonForge.", 0.7, 1, 0.2);
    return true, count;
end


local function BFML_CleanCacheLine(line)
    line = tostring(line or "");
    line = string.gsub(line, "\r", "");
    return line;
end

local function BFML_IconFromCache(icon)
    icon = BFML_Trim(icon or "");
    if icon == "" then return "Interface\\Icons\\INV_Misc_QuestionMark"; end
    if string.find(icon, "\\", 1, true) then return icon; end
    if string.find(icon, "^Interface") then return icon; end
    return "Interface\\Icons\\"..icon;
end

local function BFML_ParseMacrosCache(text)
    local entries = {};
    local current = nil;
    text = tostring(text or "");
    text = string.gsub(text, "\r\n", "\n");
    text = string.gsub(text, "\r", "\n");
    for rawLine in string.gmatch(text.."\n", "([^\n]*)\n") do
        local line = BFML_CleanCacheLine(rawLine);
        local id, name, icon = string.match(line, '^%s*MACRO%s+(%d+)%s+"(.-)"%s+([^%s]+)%s*$');
        if id and name then
            current = { Id = tonumber(id), Name = name, Icon = BFML_IconFromCache(icon), BodyLines = {} };
        elseif current and string.match(line, '^%s*END%s*$') then
            current.Body = table.concat(current.BodyLines, "\n");
            current.BodyLines = nil;
            table.insert(entries, current);
            current = nil;
        elseif current then
            local trimmed = BFML_Trim(line);
            -- SuperDuperMacro cache markers begin with #sdm and may contain
            -- control characters. They are metadata, not macro body text.
            if not string.match(trimmed, '^#sdm') then
                table.insert(current.BodyLines, line);
            end
        end
    end
    return entries;
end

function Util.PreviewMacrosCacheText(text)
    local entries = BFML_ParseMacrosCache(text);
    local first = entries[1] and entries[1].Name or "none";
    return "macros-cache.txt preview: "..tostring(#entries).." macro(s). First: "..tostring(first), entries;
end

function Util.ImportMacrosCacheTextToBFMacros(text, folder)
    BFML_PushUndo("Import macros-cache.txt paste");
    if InCombatLockdown and InCombatLockdown() then BFML_Print("Cannot import BF macros during combat.", 1, 0.2, 0.2); return false; end
    local entries = BFML_ParseMacrosCache(text);
    if #entries == 0 then BFML_Print("No MACRO ... END blocks were found in pasted macros-cache text.", 1, 0.35, 0.2); return false, 0; end
    folder = BFML_EnsureFolder(folder or "Imported / macros-cache.txt") or "Imported / macros-cache.txt";
    local count = 0;
    for i=1,#entries do
        local m = entries[i];
        local name = BFML_UniqueName(m.Name or ("Cache Macro "..tostring(i)));
        if Util.SaveBFMacro(name, m.Body or "", m.Icon or "Interface\\Icons\\INV_Misc_QuestionMark", folder) then count = count + 1; end
    end
    BFML_Print("Imported "..tostring(count).." macros-cache macro(s) into folder '"..tostring(folder).."'.", 0.7, 1, 0.2);
    return true, count;
end

local function BFML_MakePackage(kind, name)
    local data = {};
    if kind == "selected" then
        local e = Util.GetBFMacro(name);
        if not e then return nil, "BF macro not found."; end
        data.Macros = { BFML_DeepCopy(e) };
        data.SelectedName = e.Name or name;
    else
        data.Macros = {};
        local names = Util.GetBFMacroNames();
        for i=1,#names do local e = Util.GetBFMacro(names[i]); if e then table.insert(data.Macros, BFML_DeepCopy(e)); end end
    end
    return { Magic="ButtonForgeMacroLibrary", Version=1, Build="1.70.008", Type=(kind == "selected" and "Selected BF macro" or "All BF macros"), Date=date("%c"), Char=UnitName("player"), Realm=GetRealmName(), Data=data };
end

function Util.ExportBFMacro(name)
    local package, err = BFML_MakePackage("selected", name);
    if not package then BFML_Print("Export failed: "..tostring(err), 1, 0.2, 0.2); return nil, err; end
    local encoded = BFML_PREFIX..BFML_Base64Encode(BFML_Serialize(package));
    ButtonForgeGlobalSettings = ButtonForgeGlobalSettings or {};
    ButtonForgeGlobalSettings.LastBFMacroExportString = encoded;
    BFML_Print("Exported BF macro '"..tostring(name).."' ("..tostring(string.len(encoded)).." chars).", 0.7, 1, 0.2);
    return encoded, "Selected BF macro: "..tostring(name);
end

function Util.ExportAllBFMacros()
    local package = BFML_MakePackage("all");
    local encoded = BFML_PREFIX..BFML_Base64Encode(BFML_Serialize(package));
    ButtonForgeGlobalSettings = ButtonForgeGlobalSettings or {};
    ButtonForgeGlobalSettings.LastBFMacroExportString = encoded;
    BFML_Print("Exported all BF macros ("..tostring(#(package.Data.Macros or {})).." entries, "..tostring(string.len(encoded)).." chars).", 0.7, 1, 0.2);
    return encoded, "All BF macros: "..tostring(#(package.Data.Macros or {}));
end

function Util.ImportBFMacroString(s)
    if string.find(tostring(s or ""), "MACRO%s+%d+") and string.find(tostring(s or ""), "END") then
        return Util.ImportMacrosCacheTextToBFMacros(s, "Imported / macros-cache.txt");
    end
    BFML_PushUndo("Import ButtonForge macro string");
    if InCombatLockdown and InCombatLockdown() then BFML_Print("Cannot import BF macros during combat.", 1, 0.2, 0.2); return false; end
    local package, err = BFML_DecodeString(s);
    if not package then BFML_Print("Import failed: "..tostring(err), 1, 0.2, 0.2); return false, err; end
    local macros = package.Data and package.Data.Macros;
    if type(macros) ~= "table" then BFML_Print("Import failed: no macro entries found.", 1, 0.2, 0.2); return false; end
    local count = 0;
    for i=1,#macros do
        local m = macros[i];
        if type(m) == "table" and m.Name then
            local name = m.Name;
            if Util.GetBFMacro(name) then name = BFML_UniqueName(name); end
            if Util.SaveBFMacro(name, m.Body or "", m.Icon, m.Folder) then count = count + 1; end
        end
    end
    BFML_Print("Imported "..tostring(count).." BF macro(s).", 0.7, 1, 0.2);
    return true, count;
end

function Util.PreviewBFMacroString(s)
    if string.find(tostring(s or ""), "MACRO%s+%d+") and string.find(tostring(s or ""), "END") then
        local summary = Util.PreviewMacrosCacheText(s);
        return summary, nil;
    end
    local package, err = BFML_DecodeString(s);
    if not package then return nil, err; end
    local macros = package.Data and package.Data.Macros or {};
    return tostring(package.Type or "BF macro package").." | Entries: "..tostring(#macros).." | From: "..tostring(package.Char or "?").." - "..tostring(package.Realm or "?"), package;
end

-- Slash helpers for testing/quick use.
local oldSlash = ButtonForge_BufoSlashHandler;
ButtonForge_BufoSlashHandler = function(msg, editbox)
    local raw = string.lower(BFML_Trim(msg or ""));
    if raw == "macros" or raw == "-macros" or raw == "macrolib" or raw == "-macrolib" then
        if ButtonForge_OpenBFMacroManager then ButtonForge_OpenBFMacroManager(); elseif ButtonForge_GUI_Show then ButtonForge_GUI_Show("Macros"); else BFML_Print("Macro Library: "..tostring(BFML_Count()).." entries."); end
        return;
    end
    if raw == "macromanager" or raw == "-macromanager" or raw == "macro manager" or raw == "-macro manager" then
        if ButtonForge_OpenBFMacroManager then ButtonForge_OpenBFMacroManager(); elseif ButtonForge_GUI_Show then ButtonForge_GUI_Show("Macros"); else BFML_Print("Macro Library: "..tostring(BFML_Count()).." entries."); end
        return;
    end
    if raw == "listbfmacros" or raw == "-listbfmacros" then
        local names = Util.GetBFMacroNames();
        BFML_Print("BF macro library: "..tostring(#names).." entr"..(#names == 1 and "y" or "ies")..".", 0.7, 1, 0.2);
        for i=1,math.min(#names,20) do BFML_Print("  "..names[i], 0.85, 0.85, 0.85); end
        if #names > 20 then BFML_Print("  ...and "..tostring(#names - 20).." more.", 0.85, 0.85, 0.85); end
        return;
    end
    if oldSlash then return oldSlash(msg, editbox); end
end;
SlashCmdList["BUFO"] = function(msg, editbox) if ButtonForge_BufoSlashHandler then return ButtonForge_BufoSlashHandler(msg, editbox); end end;

-- v1.70.008: Macro Manager capture-style input settings plus delete confirmation toggles.
-- v1.70.007: Macro Manager input-combo settings used by the standalone GUI and Macros tab.
local BFML_BFMM_DEFAULTS = {
    FolderToggleCombo = "CTRL-LeftButton",
    FolderMoveCombo = "RightButton",
    MacroMenuCombo = "RightButton",
    MacroPickupCombo = "MiddleButton",
};
local BFML_BFMM_LABELS = {
    FolderToggleCombo = "Folder collapse/expand",
    FolderMoveCombo = "Move selected macro to folder",
    MacroMenuCombo = "Open macro row menu",
    MacroPickupCombo = "Pick up macro for ButtonForge button",
};
local function BFML_BFMM_Settings()
    ButtonForgeGlobalSettings = ButtonForgeGlobalSettings or {};
    if type(ButtonForgeGlobalSettings.BFMacroManagerSettings) ~= "table" then ButtonForgeGlobalSettings.BFMacroManagerSettings = {}; end
    local cfg = ButtonForgeGlobalSettings.BFMacroManagerSettings;
    for k,v in pairs(BFML_BFMM_DEFAULTS) do if cfg[k] == nil or cfg[k] == "" then cfg[k] = v; end end
    return cfg;
end
function Util.BFMMGetComboChoices()
    local buttons = { "LeftButton", "RightButton", "MiddleButton", "Button4", "Button5" };
    local mods = { "", "SHIFT-", "CTRL-", "ALT-", "CTRL-SHIFT-", "CTRL-ALT-", "SHIFT-ALT-", "CTRL-SHIFT-ALT-" };
    local out = {};
    for i=1,#mods do for j=1,#buttons do table.insert(out, mods[i]..buttons[j]); end end
    return out;
end
function Util.BFMMGetActionChoices()
    return { "FolderToggleCombo", "FolderMoveCombo", "MacroMenuCombo", "MacroPickupCombo" };
end
function Util.BFMMGetActionLabel(key)
    return BFML_BFMM_LABELS[key] or tostring(key or "");
end
function Util.BFMMGetActionCombo(key)
    local cfg = BFML_BFMM_Settings();
    return cfg[key] or BFML_BFMM_DEFAULTS[key] or "LeftButton";
end
function Util.BFMMSetActionCombo(key, combo)
    if not key or key == "" or not combo or combo == "" then return; end
    local cfg = BFML_BFMM_Settings();
    cfg[key] = combo;
    if DEFAULT_CHAT_FRAME then DEFAULT_CHAT_FRAME:AddMessage("ButtonForge Macro Manager: "..tostring(BFML_BFMM_LABELS[key] or key).." combo set to "..tostring(combo)..".", 0.7, 1, 0.2); end
end
function Util.BFMMResetActionCombos()
    local cfg = BFML_BFMM_Settings();
    for k,v in pairs(BFML_BFMM_DEFAULTS) do cfg[k] = v; end
    if DEFAULT_CHAT_FRAME then DEFAULT_CHAT_FRAME:AddMessage("ButtonForge Macro Manager: input combos reset to defaults.", 0.7, 1, 0.2); end
end


function Util.BFMMGetConfirmDeleteMacro()
    local cfg = BFML_BFMM_Settings();
    if cfg.ConfirmDeleteMacro == nil then cfg.ConfirmDeleteMacro = true; end
    return cfg.ConfirmDeleteMacro ~= false;
end

function Util.BFMMSetConfirmDeleteMacro(value)
    local cfg = BFML_BFMM_Settings();
    cfg.ConfirmDeleteMacro = value and true or false;
end

function Util.BFMMGetConfirmDeleteFolder()
    local cfg = BFML_BFMM_Settings();
    if cfg.ConfirmDeleteFolder == nil then cfg.ConfirmDeleteFolder = true; end
    return cfg.ConfirmDeleteFolder ~= false;
end

function Util.BFMMSetConfirmDeleteFolder(value)
    local cfg = BFML_BFMM_Settings();
    cfg.ConfirmDeleteFolder = value and true or false;
end

