-- overlays/menu_mirror.lua — the generic owned overlay for the game's native
-- menus. Instead of hand-writing an overlay per menu, it wraps a live UIBox
-- (the main menu's, or whatever G.OVERLAY_MENU holds) and re-presents its
-- interactive controls as ONE FLAT VERTICAL LIST in tree (reading) order —
-- per Brad: no mixed rows-and-singles geometry, up/down is the only movement.
--
-- Labels come from the existing proxy layer (which already reads every native
-- control type: buttons, toggles, tabs, cycles incl. deck/stake, sliders, text
-- inputs), so all of its coverage work applies unchanged. Acting goes through
-- the nodes' own machinery:
--   Enter       -> UIElement:click() (self-contained: FUNCS dispatch, choice
--                  groups, one_press, back-button stack handling — ui.lua:965)
--   left/right  -> value adjust on sliders (G.FUNCS.slider_descreet, the same
--                  call the engine's dpad path makes), cycles (click the arrow
--                  children), and tab strips (click the prev/next choice)
--   [ / ]       -> not handled here: they fall through to the engine's
--                  shoulder handling, which resolves tabs via the overlay's
--                  own tab_shoulders id — no native focus needed
--
-- CardAreas embedded in a menu (deck view, collection) are inlined: their
-- cards become list items, labeled by the card proxies; the deferred
-- description follow-up comes from core's overlay-result handler as usual.
--
-- One UIBox = one screen generation: sub_identity is the UIBox object, so a
-- tab switch or sub-screen swap behaves as a fresh open (focus to the first
-- control). Node identity within a generation is positional (structural key =
-- list index) + the UIElement ref for tier-1 recovery.
local require = ...
local Id = require("overlay.id")
local Message = require("ui.message")
local Factory = require("ui.factory")
local Proxy = require("ui.proxies").Proxy
local Hints = require("api.hints")
local Tabs = require("overlay.tabs")

-- The engine's dynamic focusability gates (Controller:is_node_focusable,
-- controller.lua:1082): a control must be hoverable and visible. Without these
-- the walk picks up decorative nodes the engine itself would never focus —
-- e.g. button-hint pips, whose focus_args carry only a gamepad button.
-- Deliberately NOT checked: `under_overlay` — it is sampled at DRAW time
-- (node.lua:92) and flip-flops per frame for elements of nested UIBoxes, which
-- churned the settle signature into a permanent "pending" (silent, keys
-- swallowed). Our walk is already scoped to the overlay's own tree, which is
-- the situation that flag exists to approximate.
local function focusable_state(node)
    if node.REMOVED then return false end
    local st = node.states
    if not st then return false end
    if st.visible == false then return false end
    return st.hover and st.hover.can and true or false
end

-- The engine's card rule (controller.lua:1090): face-down cards are only
-- focusable in the hand/jokers. Excludes decorative face-down piles (the
-- run-setup deck preview) while keeping deck-view / collection cards.
local function card_focusable(card)
    if not focusable_state(card) then return false end
    return card.facing == "front" or card.area == G.hand or card.area == G.jokers
end

-- Children iteration that survives what the game does to children tables:
-- remove_group NILS array entries (holes stop ipairs dead, hiding every later
-- sibling), and several funcs attach STRING-KEYED children (children.alert).
-- Numeric keys are visited in order first, then keyed extras.
local function each_child(children, visit)
    local maxn = 0
    for k in pairs(children) do
        if type(k) == "number" and k > maxn then maxn = k end
    end
    -- A mod's decorative nodes (api/hints hidden) are skipped outright.
    for i = 1, maxn do
        if children[i] ~= nil and not Hints.hidden(children[i]) then visit(children[i]) end
    end
    for k, v in pairs(children) do
        if type(k) ~= "number" and not Hints.hidden(v) then visit(v) end
    end
end

-- The game's label-colon-value stat rows (the profile's "Wins : 12", the
-- Continue tab's Round/Ante/Money/Best Hand/Seed): columns whose middle cell
-- is a literal ': ' text node. Pure renders, not controls — invisible to the
-- mirror without this.
local function is_stat_row(node)
    if not (G.UIT and node.UIT == G.UIT.R and type(node.children) == "table") then
        return false
    end
    for _, col in pairs(node.children) do
        if type(col) == "table" and type(col.children) == "table" then
            for _, t in pairs(col.children) do
                if type(t) == "table" and t.config and t.config.text == ": " then
                    return true
                end
            end
        end
    end
    return false
end

-- Depth-first, reading-order collection of interactive nodes. The outermost
-- control wins — no descent inside one (a tab strip's inner choice buttons are
-- reached by adjusting the strip, not as separate items). Embedded objects are
-- entered: CardAreas inline their focusable cards, and nested UIBoxes — how
-- the game embeds ALL tab contents (create_tabs' tab_contents object) and
-- panels like the deck/stake column — are walked through their UIRoot.
local function collect(node, out, depth, seen)
    if type(node) ~= "table" or (depth or 0) > 30 then return end
    if seen[node] then return end
    seen[node] = true
    if node.states and node.states.visible == false then return end
    if Hints.hidden(node) then return end

    if Proxy.node_is_control(node) then
        -- Steamodded's scrollbars (SMODS.GUI.scrollbar) only scroll the
        -- view; the walk already reads a scroll box's whole content.
        local fa = node.config and node.config.focus_args
        if focusable_state(node) and not (fa and fa.type == "scrollbar") then
            out[#out + 1] = node
        end
        return
    end

    -- Progress bars (challenge unlocked/completed counts, collection
    -- progress) are pure renders with their reading inside as text — surface
    -- each as a readable item.
    if node.config and node.config.progress_bar then
        out[#out + 1] = node
        return
    end

    -- Label-colon-value stat rows, same treatment.
    if is_stat_row(node) then
        out[#out + 1] = node
        return
    end

    local obj = node.config and node.config.object
    if obj and obj.is then
        if CardArea and obj:is(CardArea) then
            for _, card in ipairs(obj.cards or {}) do
                if card_focusable(card) then out[#out + 1] = card end
            end
            return
        end
        if UIBox and obj:is(UIBox) then
            local before = #out
            collect(obj.UIRoot, out, (depth or 0) + 1, seen)
            -- A nested box that yielded NO items is a pure information panel
            -- (e.g. the locked Challenges tab's explanation text): surface
            -- its text as one readable item instead of an "empty" screen.
            if #out == before and obj.UIRoot then
                local okt, text = pcall(Proxy.all_text, obj.UIRoot)
                if okt and type(text) == "string" and text ~= "" then
                    out[#out + 1] = obj.UIRoot
                end
            end
            return
        end
    end

    if node.children then
        each_child(node.children, function(ch)
            collect(ch, out, (depth or 0) + 1, seen)
        end)
    end
end

-- Speak a control's current value (after an adjust / toggle), if it has one.
local function speak_value(ctx, node)
    local ok = pcall(function()
        local proxy = Factory.create(node)
        local m = proxy and proxy.get_value_message and proxy:get_value_message()
        if m then ctx.message:fragment(m) end
    end)
    return ok
end

-- Port of the engine's tab handling (controller.lua:1317): find the strip's
-- choice group, click the previous/next chosen neighbor (with wraparound).
local function tab_adjust(node, sign)
    pcall(function()
        local group = node.children[1].children[1].config.group
        local proto = node.UIBox:get_group(nil, group)
        local choices = {}
        for _, v in ipairs(proto) do
            if v.config and v.config.choice and v.config.button then choices[#choices + 1] = v end
        end
        for k, v in ipairs(choices) do
            if v.config.chosen then
                local next_i = k + sign
                if next_i < 1 then next_i = #choices elseif next_i > #choices then next_i = 1 end
                choices[next_i]:click()
                return
            end
        end
    end)
end

-- Spoken names for icon-only buttons (sprite, no text — the proxies would
-- read a bare "button"). Keyed by config.button.
local BUTTON_LABELS = {
    go_to_discord = "MENU.DISCORD",
    go_to_twitter = "MENU.TWITTER",
}

-- The overlay's infotip slot content (a UIBox swapped in by two-stage
-- confirm buttons like Unlock All), or nil.
local function infotip_box()
    local ok, box = pcall(function()
        local slot = G.OVERLAY_MENU and G.OVERLAY_MENU.get_UIE_by_ID
            and G.OVERLAY_MENU:get_UIE_by_ID("overlay_menu_infotip")
        return slot and slot.config and slot.config.object or nil
    end)
    return ok and box or nil
end

-- The other two-stage confirm mechanism (Delete/Reset Profile): an invisible
-- "Select again to confirm" line (id warning_text, colour CLEAR) that the
-- first press turns WHITE.
local function warning_node(node)
    local ok, w = pcall(function()
        return node.UIBox and node.UIBox.get_UIE_by_ID
            and node.UIBox:get_UIE_by_ID("warning_text") or nil
    end)
    return ok and w or nil
end

local function warning_visible(w)
    return w and w.config and w.config.colour == G.C.WHITE or false
end

local function vtable_for(node)
    -- Text panels pushed by collect (a controls-free nested box, or a
    -- progress bar): read-only, label = their rendered text, re-read live.
    local pcfg = node.config
    if (pcfg and pcfg.progress_bar) or is_stat_row(node)
        or (node.UIT and G.UIT and node.UIT == G.UIT.ROOT
            and not (pcfg and (pcfg.button or pcfg.focus_args))) then
        return {
            label = function(ctx)
                local parts = {}
                -- A bar's naming label often sits in a SIBLING column of its
                -- row (profile progress: "Collection" | bar "62% (212/340)");
                -- prefix it, but only when the parent row holds no other
                -- control — then its text can only belong to this bar.
                if pcfg and pcfg.progress_bar and node.parent
                    and not Proxy.has_other_control(node.parent, node) then
                    local okp, prefix = pcall(Proxy.static_text, node.parent, node)
                    if okp and type(prefix) == "string" and prefix ~= "" then
                        parts[#parts + 1] = prefix
                    end
                end
                local ok, text = pcall(Proxy.all_text, node)
                if ok and type(text) == "string" and text ~= "" then
                    parts[#parts + 1] = text
                end
                if parts[1] then
                    ctx.message:fragment(Message.raw(table.concat(parts, ", ")))
                end
            end,
        }
    end

    -- Cards (from an inlined CardArea): label + the game's own click (the
    -- title-screen card, collection highlights); description follows via the
    -- deferred path.
    if node.is and Card and node:is(Card) then
        return {
            label = function(ctx)
                local proxy = Factory.create(node)
                local m = proxy and proxy:get_focus_message()
                if m then ctx.message:fragment(m) end
            end,
            on_click = function(ctx)
                pcall(function() node:click() end)
            end,
        }
    end

    local vt = {
        label = function(ctx)
            local proxy = Factory.create(node)
            if not proxy then return end
            local override = node.config and node.config.button and BUTTON_LABELS[node.config.button]
            if override then proxy.override_label = Message.localized(override):resolve() end
            local m = proxy:get_focus_message()
            if m then ctx.message:fragment(m) end
        end,
    }

    local cfg = node.config or {}
    local ftype = cfg.focus_args and cfg.focus_args.type

    -- Enter: the node's own click. Only for genuinely clickable nodes, so
    -- everything else keeps the read-the-label fallback.
    if cfg.button or cfg.button_UIE then
        vt.on_click = function(ctx)
            local tip_before = infotip_box()
            local warn = warning_node(node)
            local warn_before = warning_visible(warn)
            node:click()
            -- A toggle speaks its new state; buttons that swap the screen are
            -- announced by the fresh-open path instead.
            speak_value(ctx, node)
            -- Two-stage confirms must SPEAK their first press, or it reads as
            -- doing nothing: a newly attached overlay infotip (Unlock All's
            -- achievements warning) ...
            local tip_after = infotip_box()
            if tip_after and tip_after ~= tip_before and tip_after.UIRoot then
                local ok, text = pcall(Proxy.all_text, tip_after.UIRoot)
                if ok and type(text) == "string" and text ~= "" then
                    ctx.message:fragment(Message.raw(text))
                end
            end
            -- ... or the warning_text line turning visible (Delete/Reset
            -- Profile's "Select again to confirm").
            if not warn_before and warning_visible(warn) then
                local text = warn.config and warn.config.text
                if type(text) == "string" and text ~= "" then
                    ctx.message:fragment(Message.raw(text))
                end
            end
        end
    end

    -- Left/right: adjust value controls in place (engine dpad semantics).
    if ftype == "slider" then
        vt.on_horizontal_adjust = function(ctx, sign, large)
            pcall(function()
                local bar = node.children[1]
                G.FUNCS.slider_descreet(bar, sign * (large and 0.05 or 0.01))
                -- slider_descreet moves the value but, unlike a mouse drag,
                -- never fires the slider's callback; sliders that persist or
                -- apply their value (the mod's own) need it.
                local rt = bar and bar.children and bar.children[1]
                rt = rt and rt.config and rt.config.ref_table
                if rt and rt.callback and G.FUNCS[rt.callback] then G.FUNCS[rt.callback](rt) end
            end)
            speak_value(ctx, node)
        end
    elseif ftype == "cycle" then
        vt.on_horizontal_adjust = function(ctx, sign)
            pcall(function()
                local arrow = node.children[sign > 0 and 3 or 1]
                if arrow then arrow:click() end
            end)
            speak_value(ctx, node)
        end
    elseif ftype == "tab" then
        vt.on_horizontal_adjust = function(ctx, sign)
            tab_adjust(node, sign)
            speak_value(ctx, node)
            -- Spoken here: not a switch for the dispatcher to announce.
            Tabs.sync()
        end
    end

    return vt
end

-- --- Unlock overlays ---------------------------------------------------------
--
-- create_UIBox_card_unlock / create_UIBox_deck_unlock (UI_definitions.lua:4143)
-- put everything that matters in pure renders: the "<name> Unlocked!" headline
-- is a DynaText behind UIT.O, the criteria/description are plain text rows,
-- and the unlocked card sits in a CardArea with clicking disabled — so the
-- control walk sees nothing but the Continue button. Detected via that
-- button's func (continue_unlock), the whole overlay is scraped in visual
-- order into one readable summary item instead.

local function dyna_string(obj)
    if type(obj.strings) == "table" then
        local e = obj.strings[obj.focused_string or 1]
        local s = type(e) == "table" and e.string or nil
        if type(s) == "string" then return s end
    end
    return type(obj.string) == "string" and obj.string or nil
end

-- The card unlock's reveal animation keeps a dissolving "locked" placeholder
-- card in the area (and hides the real one until it materializes); name the
-- FINAL state the animation lands on, never the placeholder.
local LOCKED_CENTERS = { j_locked = true, v_locked = true }

local function card_display_name(card)
    local center = card.config and card.config.center
    if card.facing == "back" or LOCKED_CENTERS[center and center.key or ""] then return nil end
    local ok, name = pcall(function()
        local proxy = Factory.create(card)
        local m = proxy and proxy.get_label and proxy:get_label()
        return m and m:resolve() or nil
    end)
    return ok and name or nil
end

local function unlock_text(root)
    local parts = {}
    local function visit(node, depth)
        if type(node) ~= "table" or depth > 30 then return end
        if node.states and node.states.visible == false then return end
        if Proxy.node_is_control(node) then return end   -- the Continue button
        local c = node.config
        if c then
            if G.UIT and node.UIT == G.UIT.T then
                local t = (type(c.text) == "string" and c.text)
                    or (type(c.text) == "number" and tostring(c.text)) or nil
                if not t and type(c.ref_table) == "table" and c.ref_value ~= nil then
                    local v = c.ref_table[c.ref_value]
                    t = v ~= nil and tostring(v) or nil
                end
                if t and t ~= "" then parts[#parts + 1] = t end
            end
            local obj = c.object
            if obj then
                if obj.is and CardArea and obj:is(CardArea) then
                    for _, card in ipairs(obj.cards or {}) do
                        local name = card_display_name(card)
                        if name then parts[#parts + 1] = name end
                    end
                elseif obj.is and UIBox and obj:is(UIBox) then
                    visit(obj.UIRoot, depth + 1)
                else
                    local s = dyna_string(obj)
                    if s and s ~= "" then parts[#parts + 1] = s end
                end
            end
        end
        if node.children then
            each_child(node.children, function(ch) visit(ch, depth + 1) end)
        end
    end
    visit(root, 0)
    return #parts > 0 and table.concat(parts, " ") or nil
end

local function is_unlock_overlay(items)
    for _, n in ipairs(items) do
        if type(n) == "table" and n.config and n.config.button == "continue_unlock" then
            return true
        end
    end
    return false
end

-- --- Text panels, line by line ---------------------------------------------
--
-- A controls-free text panel (a mod's description and credits, a locked
-- tab's explanation, a challenge's rules) reads one item per RENDERED LINE:
-- a node is one line when no deeper row beneath it carries text; colored
-- fragments within a row stay joined. Embedded newlines read as spaces.

local function ordered_kids(n)
    local kids = {}
    if type(n.children) == "table" then
        each_child(n.children, function(ch) kids[#kids + 1] = ch end)
    end
    return kids
end

local function has_text(n, depth)
    if type(n) ~= "table" or (depth or 0) > 8 then return false end
    if Hints.text(n) then return true end
    local c = n.config
    if c and G.UIT and n.UIT == G.UIT.T
        and (type(c.text) == "string" or type(c.text) == "number") then
        return true
    end
    if c and type(c.object) == "table" and type(c.object.string) == "string" then
        return true
    end
    for _, ch in ipairs(ordered_kids(n)) do
        if has_text(ch, (depth or 0) + 1) then return true end
    end
    return false
end

local function has_deeper_text_row(n, depth)
    if type(n) ~= "table" or (depth or 0) > 8 then return false end
    if Hints.text(n) then return false end   -- its own text stands for it
    for _, ch in ipairs(ordered_kids(n)) do
        if type(ch) == "table" then
            if G.UIT and ch.UIT == G.UIT.R and has_text(ch) then return true end
            if has_deeper_text_row(ch, (depth or 0) + 1) then return true end
        end
    end
    return false
end

local function collect_lines(node, out, depth)
    if type(node) ~= "table" or (depth or 0) > 8 then return end
    if not has_deeper_text_row(node) then
        if has_text(node) then
            local ok, t = pcall(Proxy.ordered_text, node)
            if ok and type(t) == "string" then
                t = t:gsub("%s*\n%s*", " "):gsub("^%s+", ""):gsub("%s+$", "")
                if t ~= "" then out[#out + 1] = t end
            end
        end
        return
    end
    for _, ch in ipairs(ordered_kids(node)) do
        collect_lines(ch, out, (depth or 0) + 1)
    end
end

-- Rejoin a sentence the layout wrapped across rows: a line starting with a
-- lowercase letter continues the previous one ("Required score scales" +
-- "faster for each Ante"). List entries ("- name"), capitalized lines and
-- caseless scripts stay as drawn.
local function merge_wrapped(lines)
    local out = {}
    for _, l in ipairs(lines) do
        if out[1] and l:match("^%l") then
            out[#out] = out[#out] .. " " .. l
        else
            out[#out + 1] = l
        end
    end
    return out
end

local function text_lines(root)
    local lines = {}
    collect_lines(root, lines, 0)
    if lines[1] then return merge_wrapped(lines) end
    local ok, t = pcall(Proxy.all_text, root)
    if ok and type(t) == "string" and t ~= "" then return { (t:gsub("%s*\n%s*", " ")) } end
    return {}
end

-- A panel that MIXES text and controls (Steamodded's credits tab: lines of
-- text around one button), in reading order: { text = line } entries for
-- the rendered text lines and { node = control } entries for the controls.
-- Opt-in for screens whose surrounding text matters; the generic walk reads
-- controls only (their captions come through their own labels). With
-- opts.boxes, a nested UIBox (tab contents, an embedded panel) is reported
-- in place as a { box = uibox } entry instead of being skipped.
local function panel_items(root, opts)
    local out = {}
    local boxes = opts and opts.boxes
    -- The nested boxes under a node the walk doesn't otherwise descend.
    local function find_boxes(m, d)
        if type(m) ~= "table" or d > 12 then return end
        if m.states and m.states.visible == false then return end
        local o = m.config and m.config.object
        if type(o) == "table" and o.is and UIBox and o:is(UIBox) then
            out[#out + 1] = { box = o }
            return
        end
        for _, ch in ipairs(ordered_kids(m)) do find_boxes(ch, d + 1) end
    end
    local function walk(n, depth)
        if type(n) ~= "table" or depth > 12 then return end
        if n.states and n.states.visible == false then return end
        if Proxy.node_is_control(n) then
            if focusable_state(n) then out[#out + 1] = { node = n } end
            -- A control can hold a box (the tab strip holds the tab's
            -- contents): report it after the control.
            if boxes then
                for _, ch in ipairs(ordered_kids(n)) do find_boxes(ch, 1) end
            end
            return
        end
        local has_control = false
        local function scan(m, d)
            if has_control or type(m) ~= "table" or d > 12 then return end
            if Proxy.node_is_control(m) then has_control = true; return end
            for _, ch in ipairs(ordered_kids(m)) do scan(ch, d + 1) end
        end
        scan(n, 0)
        if not has_control and not has_deeper_text_row(n) then
            if has_text(n) then
                local lines = {}
                collect_lines(n, lines, 0)
                -- A wrapped continuation joins the text entry before it.
                for _, l in ipairs(merge_wrapped(lines)) do
                    local prev = out[#out]
                    if prev and prev.text and l:match("^%l") then
                        prev.text = prev.text .. " " .. l
                    else
                        out[#out + 1] = { text = l }
                    end
                end
            elseif boxes then
                find_boxes(n, 0)
            end
            return
        end
        for _, ch in ipairs(ordered_kids(n)) do walk(ch, depth + 1) end
    end
    walk(root, 0)
    return out
end

-- A controls-free nested box the collector pushed as one readable item.
local function is_text_root(node)
    local c = node.config
    return node.UIT and G.UIT and node.UIT == G.UIT.ROOT
        and not (c and (c.button or c.focus_args))
        and not (node.is and Card and node:is(Card))
end

-- Gather the focusable controls from a list of sources, in order: UIBoxes
-- (walked via UIRoot) and/or CardAreas (inlined).
local function gather(sources)
    local nodes, seen = {}, {}
    for _, src in ipairs(sources) do
        if type(src) == "table" then
            if src.is and CardArea and src:is(CardArea) then
                for _, card in ipairs(src.cards or {}) do
                    if card_focusable(card) then nodes[#nodes + 1] = card end
                end
            else
                collect(src.UIRoot or src, nodes, 0, seen)
            end
        end
    end
    return nodes
end

-- Build one mirror instance. get_sources returns a list of roots to walk; the
-- first source is the screen's identity anchor.
local function make(id, get_sources, is_active)
    local M = { id = id }

    -- Menus materialize over several frames (run setup attaches its panels via
    -- per-frame funcs; tab contents swap in), and announcing those transitional
    -- states reads as a stutter of unrelated controls. So the handler reports
    -- "pending" — engaged but quiet, nav keys swallowed — until the collected
    -- control list is IDENTICAL on two consecutive ticks (the screen has
    -- settled), and only then goes active: one clean announcement of the final
    -- start node, ~a frame late. LIVENESS CAP: a screen that never stabilizes
    -- (some element churning per frame) goes active after MAX_PENDING ticks
    -- anyway — pending-forever would mean silence with every key swallowed.
    local MAX_PENDING = 30
    local last_sig = nil
    local pending_ticks = 0
    local forced = false   -- cap fired: stay live through continued churn

    local function signature()
        local ok, sources = pcall(get_sources)
        if not ok or type(sources) ~= "table" then return "none" end
        local nodes = gather(sources)
        local parts = { tostring(sources[1]), tostring(#nodes) }
        for _, n in ipairs(nodes) do parts[#parts + 1] = tostring(n) end
        return table.concat(parts, "|")
    end

    function M:handler()
        local ok, active = pcall(is_active)
        if not (ok and active) then
            last_sig, pending_ticks, forced = nil, 0, false
            return "inactive"
        end
        local ok2, sig = pcall(signature)
        sig = ok2 and sig or "error"
        local changed = sig ~= last_sig
        last_sig = sig
        if not changed then
            -- Settled normally; a later churn burst gets a fresh settle window.
            pending_ticks, forced = 0, false
            return "active"
        end
        if forced then return "active" end
        pending_ticks = pending_ticks + 1
        if pending_ticks >= MAX_PENDING then
            -- Never settled: go live with what we have rather than stay mute.
            forced = true
            pending_ticks = 0
            return "active"
        end
        return "pending"
    end

    -- Screen identity, for the fresh-open (reset to start) behavior. Keyed on
    -- the SCREEN, not the UIBox instance: a tagged screen that rebuilds its
    -- UIBox in place (the keybinds screen does after every rebind) keeps its
    -- identity, so the positional reconcile silently keeps the cursor on the
    -- same row instead of resetting. Untagged game menus fall back to instance
    -- identity — for those, a new UIBox is a new screen.
    function M:sub_identity()
        local ok, sources = pcall(get_sources)
        local src = ok and sources and sources[1]
        if type(src) ~= "table" then return "nil" end
        if src.blindfold_title_key then return "tag:" .. tostring(src.blindfold_title_key) end
        return tostring(src)
    end

    -- The source INSTANCE, separate from the screen identity above. For a
    -- tagged screen a rebuilt UIBox keeps the identity (cursor survives), but
    -- the dispatcher re-announces the focused row, whose text the rebuild may
    -- have changed (the keybinds screen after every rebind).
    function M:refresh_identity()
        local ok, sources = pcall(get_sources)
        local src = ok and sources and sources[1]
        return tostring(src)
    end

    function M:build(b)
        b:capture_input()
        local ok, sources = pcall(get_sources)
        if not ok or type(sources) ~= "table" then return end
        local items = gather(sources)
        -- Unlock overlays carry their payload in pure renders; lead with the
        -- scraped summary so opening one announces what was unlocked, with
        -- Continue one step away.
        if is_unlock_overlay(items) then
            local root = sources[1]
            b:add_item(Id.structural("unlock_summary"), {
                label = function(ctx)
                    local ok2, text = pcall(unlock_text, root.UIRoot or root)
                    if ok2 and text then ctx.message:fragment(text) end
                end,
            })
        end
        for i, n in ipairs(items) do
            local lines = is_text_root(n) and text_lines(n) or nil
            if lines and #lines > 1 then
                for j, line in ipairs(lines) do
                    b:add_label(Id.structural("m:" .. i .. ":" .. j), function(ctx)
                        ctx.message:fragment(Message.raw(line))
                    end)
                end
            else
                b:add_item(Id.referenced(n, "m:" .. i), vtable_for(n))
            end
        end
    end

    return M
end

local M = {}

-- Reused by bespoke overlays (the main menu) that want the mirror's control
-- discovery and per-control behavior but their own layout.
M.gather = gather
M.vtable_for = vtable_for
M.text_lines = text_lines
M.panel_items = panel_items
M.is_text_root = is_text_root

-- Whatever modal overlay menu is up (options tree, run setup, run info, deck
-- view, our own keybinds/announcements screens, ...).
M.overlay = make("menu",
    function() return { G.OVERLAY_MENU } end,
    function() return type(G.OVERLAY_MENU) == "table" end)

return M
