-- ui/states.lua — G.STATE groupings shared by the overlays and screen keys.
-- Steamodded adds its own states: every booster opens in
-- SMODS_BOOSTER_OPENED (vanilla packs included) instead of the five vanilla
-- pack states, and redeeming a voucher passes through SMODS_REDEEM_VOUCHER.
-- Both are nil without Steamodded, so these checks reduce to vanilla's.
local M = {}

-- A booster pack is open (by state).
function M.is_pack(st)
    local S = G and G.STATES
    if not S or st == nil then return false end
    return st == S.TAROT_PACK or st == S.SPECTRAL_PACK or st == S.STANDARD_PACK
        or st == S.BUFFOON_PACK or st == S.PLANET_PACK
        or (S.SMODS_BOOSTER_OPENED ~= nil and st == S.SMODS_BOOSTER_OPENED)
end

-- Steamodded's transient voucher-redeem state (the shop comes back after).
function M.is_voucher_redeem(st)
    local S = G and G.STATES
    return S ~= nil and S.SMODS_REDEEM_VOUCHER ~= nil and st == S.SMODS_REDEEM_VOUCHER
end

-- The splash screen, before the main menu exists.
function M.splash()
    local S = G and G.STATES
    return S ~= nil and G.STATE == S.SPLASH
end

-- A screen wipe is covering the screen (run start, back to the menu, profile
-- load). The game holds this controller lock from wipe_on until wipe_off.
function M.wiping()
    local c = G and G.CONTROLLER
    return (c and c.locks and c.locks.wipe) and true or false
end

return M
