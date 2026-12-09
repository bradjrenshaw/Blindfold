-- overlay/tabs.lua — notices a menu's tab being switched by the GAME: the
-- bracket keys / shoulder buttons go to the engine's own handling, which
-- swaps the tab's content inside the same overlay menu. Nothing about the
-- menu's identity changes, and the tab strip is the same element as before
-- with a new label, so without this the switch was silent.
--
-- The engine finds the tabs through the overlay's "tab_shoulders" element
-- (the strip; each child holds one tab button, the open tab's marked chosen),
-- and so does this. Our own left/right on a tab strip speaks for itself and
-- calls sync() so it is not announced a second time.
local M = { box = nil, index = nil, strip = nil }

local function current()
    local ok, box, index, strip = pcall(function()
        local menu = G and G.OVERLAY_MENU
        if type(menu) ~= "table" or not menu.get_UIE_by_ID then return nil end
        local s = menu:get_UIE_by_ID("tab_shoulders")
        if type(s) ~= "table" or type(s.children) ~= "table" then return menu end
        for k, v in ipairs(s.children) do
            local button = type(v) == "table" and v.children and v.children[1]
            if button and button.config and button.config.chosen then return menu, k, s end
        end
        return menu, nil, s
    end)
    if not ok then return nil end
    return box, index, strip
end

-- Take the menu as it is now for known: a switch we made ourselves.
function M.sync()
    M.box, M.index, M.strip = current()
end

-- Once per tick. Returns the tab strip element when the same menu shows a
-- different tab than at the last poll (and nobody called sync() since).
function M.poll()
    local box, index, strip = current()
    local switched = box ~= nil and box == M.box and index ~= nil and M.index ~= nil
        and index ~= M.index
    M.box, M.index, M.strip = box, index, strip
    return switched and strip or nil
end

return M
