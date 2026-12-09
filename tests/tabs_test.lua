-- Harness: a tab the GAME switches (bracket keys / shoulder buttons) is
-- announced. The engine swaps the tab's content inside the same overlay menu,
-- and the tab strip is the same element with a new label, so neither a new
-- screen identity nor a focus change gives it away (overlay/tabs.lua).
local ROOT = arg[1] or "."
local loaded = {}
local function ba_require(name)
    if loaded[name] then return loaded[name] end
    local f = assert(io.open(ROOT .. "/src/" .. name:gsub("%.", "/") .. ".lua", "rb"))
    local code = f:read("*a"); f:close()
    local chunk = assert(load(code, "@" .. name, "t"))
    loaded[name] = true
    loaded[name] = chunk(ba_require) or true
    return loaded[name]
end

local D = ba_require("overlay.dispatcher")
local Id = ba_require("overlay.id")
local Message = ba_require("ui.message")
local Tabs = ba_require("overlay.tabs")

-- An overlay menu with a three-tab strip, shaped as the engine reads it:
-- get_UIE_by_ID("tab_shoulders").children[k].children[1].config.chosen.
local names = { "Game", "Video", "Audio" }
local strip = { children = {} }
for k = 1, 3 do strip.children[k] = { children = { { config = { chosen = k == 1 } } } } end
local function open_tab()
    for k = 1, 3 do if strip.children[k].children[1].config.chosen then return k end end
end
local function choose(k)
    for i = 1, 3 do strip.children[i].children[1].config.chosen = (i == k) end
end
G = { OVERLAY_MENU = { get_UIE_by_ID = function(_, id) return id == "tab_shoulders" and strip or nil end } }

-- A mirror-shaped overlay: the strip first, then the open tab's two rows.
local ov = {
    id = "menu",
    handler = function() return "active" end,
    sub_identity = function() return "box" end,
    build = function(self, b)
        b:capture_input()
        b:add_item(Id.referenced(strip, "m:1"), {
            label = function(ctx) ctx.message:fragment(Message.raw(names[open_tab()] .. ", tab")) end,
            on_horizontal_adjust = function(ctx, sign)
                choose((open_tab() - 1 + sign) % 3 + 1)
                ctx.message:fragment(Message.raw(names[open_tab()]))
                Tabs.sync()
            end,
        })
        for i = 1, 2 do
            b:add_item(Id.structural("m:" .. (i + 1)), { label = function(ctx)
                ctx.message:fragment(Message.raw(names[open_tab()] .. " row " .. i))
            end })
        end
    end,
}
D.register(ov)

local failures = 0
local function check(cond, label, got)
    if cond then print("ok   " .. label)
    else failures = failures + 1; print("FAIL " .. label .. " (got: " .. tostring(got) .. ")") end
end

local res = D.tick(nil)
check(res and res.message == "Game, tab", "fresh open speaks the strip", res and res.message)
res = D.tick(nil)
check(res == nil, "steady state stays silent", res and res.message)

-- The game switches the tab while the cursor sits on the strip.
choose(2)
res = D.tick(nil)
check(res and res.message == "Video, tab", "a game tab switch is announced from the strip", res and res.message)
res = D.tick(nil)
check(res == nil, "and only once", res and res.message)

-- From inside a tab's content: the cursor returns to the strip.
res = D.tick({ kind = "move", dir = "down" })
res = D.tick({ kind = "move", dir = "down" })
check(res and res.message == "Video row 2", "moved into the content", res and res.message)
choose(3)
res = D.tick(nil)
check(res and res.message == "Audio, tab", "a switch from inside the content lands on the strip", res and res.message)
res = D.tick({ kind = "move", dir = "down" })
check(res and res.message == "Audio row 1", "the cursor is on the strip afterwards", res and res.message)

-- Our own left/right on the strip speaks the tab itself: no second announcement.
res = D.tick({ kind = "move", dir = "up" })
res = D.tick({ kind = "move", dir = "right" })
check(res and res.message == "Game", "arrows on the strip speak the new tab", res and res.message)
res = D.tick(nil)
check(res == nil, "and the dispatcher adds nothing", res and res.message)

-- Another menu opening on a different tab is not a switch.
choose(2)
G.OVERLAY_MENU = { get_UIE_by_ID = G.OVERLAY_MENU.get_UIE_by_ID }
res = D.tick(nil)
check(res == nil, "a different menu box is not a tab switch", res and res.message)

print(failures == 0 and "ALL PASS" or (failures .. " FAILURES"))
os.exit(failures == 0 and 0 or 1)
