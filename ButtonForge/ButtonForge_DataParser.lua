-- Parse ButtonForge's exported Lua table literals as data, without executing Lua.
-- Compatible with the existing %q strings, numeric keys and nested table format.
local Util = BFUtil;
Util.MaxSerializedBytes = 8 * 1024 * 1024;

function Util.ParseSerializedTable(source)
    if type(source) ~= "string" then return nil, "Export data must be text."; end
    if #source > Util.MaxSerializedBytes then return nil, "Export data is too large."; end
    local position, length, nodes = 1, #source, 0;
    local parseValue;
    local function fail(message)
        error(message.." at byte "..tostring(position)..".", 0);
    end
    local function skipSpace()
        local _, last = string.find(source, "^[ \t\r\n\v\f]*", position);
        position = (last or position - 1) + 1;
    end
    local function expect(character)
        skipSpace();
        if string.sub(source, position, position) ~= character then fail("Expected "..character); end
        position = position + 1;
    end
    local escapes = { a="\a", b="\b", f="\f", n="\n", r="\r", t="\t", v="\v" };
    local function parseString()
        local quote = string.sub(source, position, position);
        position = position + 1;
        local pieces, start = {}, position;
        while position <= length do
            local nextPosition = string.find(source, "[\\\r\n"..quote.."]", position);
            if not nextPosition then fail("Unfinished string"); end
            position = nextPosition;
            local char = string.sub(source, position, position);
            if char == quote then
                pieces[#pieces+1] = string.sub(source, start, position - 1);
                position = position + 1;
                return table.concat(pieces);
            elseif char == "\\" then
                pieces[#pieces+1] = string.sub(source, start, position - 1);
                position = position + 1;
                char = string.sub(source, position, position);
                if char == "" then fail("Unfinished string escape"); end
                if string.match(char, "%d") then
                    local digits = string.match(string.sub(source, position, position+2), "^%d%d?%d?");
                    local value = tonumber(digits);
                    if value > 255 then fail("String escape is out of range"); end
                    pieces[#pieces+1] = string.char(value);
                    position = position + #digits;
                elseif char == "\r" or char == "\n" then
                    local nextChar = string.sub(source, position+1, position+1);
                    if nextChar ~= char and (nextChar == "\r" or nextChar == "\n") then position = position + 1; end
                    pieces[#pieces+1] = "\n";
                    position = position + 1;
                elseif escapes[char] or char == "\\" or char == '"' or char == "'" then
                    pieces[#pieces+1] = escapes[char] or char;
                    position = position + 1;
                else
                    fail("Unsupported string escape");
                end
                start = position;
            elseif char == "\n" or char == "\r" then
                fail("Unescaped newline in string");
            end
        end
        fail("Unfinished string");
    end
    local function parseNumber()
        local sample = string.sub(source, position, position + 127);
        local token = string.match(sample, "^[+-]?0[xX]%x+")
            or string.match(sample, "^[+-]?%d+%.?%d*[eE][+-]?%d+")
            or string.match(sample, "^[+-]?%.%d+[eE][+-]?%d+")
            or string.match(sample, "^[+-]?%d+%.?%d*")
            or string.match(sample, "^[+-]?%.%d+");
        local value = token and tonumber(token);
        if not value or value ~= value or value == math.huge or value == -math.huge then fail("Invalid number"); end
        position = position + #token;
        return value;
    end
    local function parseIdentifier()
        local _, last = string.find(source, "^[%a_][%w_]*", position);
        if not last then fail("Expected data value"); end
        local word = string.sub(source, position, last);
        position = last + 1;
        return word;
    end
    local function parseTable(depth)
        if depth > 64 then fail("Export data is nested too deeply"); end
        expect("{");
        local result, arrayIndex = {}, 1;
        skipSpace();
        while string.sub(source, position, position) ~= "}" do
            if position > length then fail("Unfinished table"); end
            local key, value;
            local char = string.sub(source, position, position);
            if char == "[" then
                position = position + 1;
                key = parseValue(depth);
                if type(key) ~= "number" and type(key) ~= "string" and type(key) ~= "boolean" then fail("Invalid table key"); end
                expect("]"); expect("=");
                value = parseValue(depth);
            else
                -- Legacy hand-written table literals may use identifier keys.
                local savedPosition = position;
                if string.match(char, "[%a_]") then
                    local word = parseIdentifier();
                    skipSpace();
                    if string.sub(source, position, position) == "=" then
                        key = word; position = position + 1;
                        value = parseValue(depth);
                    else
                        position = savedPosition;
                    end
                end
                if key == nil then
                    key = arrayIndex; arrayIndex = arrayIndex + 1;
                    value = parseValue(depth);
                end
            end
            result[key] = value;
            skipSpace();
            char = string.sub(source, position, position);
            if char == "," or char == ";" then
                position = position + 1; skipSpace();
            elseif char ~= "}" then
                fail("Expected table separator");
            end
        end
        position = position + 1;
        return result;
    end
    parseValue = function(depth)
        nodes = nodes + 1;
        if nodes > 200000 then fail("Export data has too many values"); end
        skipSpace();
        local char = string.sub(source, position, position);
        if char == "{" then return parseTable(depth+1); end
        if char == '"' or char == "'" then return parseString(); end
        if string.match(char, "[%d+%.%-]") then return parseNumber(); end
        local word = parseIdentifier();
        if word == "true" then return true; end
        if word == "false" then return false; end
        if word == "nil" then return nil; end
        fail("Only literal data is allowed");
    end
    local ok, value = pcall(function()
        local result = parseValue(0);
        skipSpace();
        if position <= length then fail("Unexpected trailing data"); end
        if type(result) ~= "table" then fail("Decoded data is not a table"); end
        return result;
    end);
    if not ok then return nil, tostring(value); end
    return value;
end
