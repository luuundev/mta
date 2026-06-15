--[[
    Inventory System - Client
    Author: Luuuundev
]]

local sx, sy = guiGetScreenSize()

local browser    = nil
local uiVisible  = false
local loaded     = false
local canOpen    = false

-- ============ BROWSER SETUP ============

addEventHandler("onClientResourceStart", resourceRoot, function()
    browser = createBrowser(sx, sy, true, true)

    addEventHandler("onClientBrowserCreated", browser, function()
        loadBrowserURL(browser, "http://mta/local/html/index.html")
    end)
end)

addEventHandler("onClientBrowserDocumentReady", root, function()
    if source == browser then
        loaded   = true
        canOpen  = true
    end
end)

-- Render browser lên màn hình
addEventHandler("onClientRender", root, function()
    if browser and loaded and uiVisible then
        dxDrawImage(0, 0, sx, sy, browser)
    end
end)

-- ============ TOGGLE UI ============

bindKey("i", "down", function()
    if not canOpen then return end

    uiVisible = not uiVisible
    showCursor(uiVisible)

    -- Thông báo tới CEF
    if browser then
        executeBrowserJavascript(browser, "setVisible(" .. tostring(uiVisible) .. ")")
    end
end)

-- ============ NHẬN DỮ LIỆU TỪ SERVER ============

addEvent("inv:sync", true)
addEventHandler("inv:sync", root, function(inventory, weight, maxWeight, itemDb)
    if not browser or not loaded then return end

    local invJson    = toJSON(inventory)
    local dbJson     = toJSON(itemDb)

    executeBrowserJavascript(browser,
        "syncInventory(" .. invJson .. ", " .. weight .. ", " .. maxWeight .. ", " .. dbJson .. ")"
    )
end)

-- ============ FORWARD TỪ CEF → SERVER ============

-- CEF gửi event "mta:useItem"
addEvent("cef:useItem", true)
addEventHandler("cef:useItem", root, function(slotIndex)
    triggerServerEvent("inv:useItem", localPlayer, slotIndex)
end)

addEvent("cef:dropItem", true)
addEventHandler("cef:dropItem", root, function(slotIndex, amount)
    triggerServerEvent("inv:dropItem", localPlayer, slotIndex, amount)
end)

addEvent("cef:moveItem", true)
addEventHandler("cef:moveItem", root, function(fromSlot, toSlot)
    triggerServerEvent("inv:moveItem", localPlayer, fromSlot, toSlot)
end)

-- Browser → Lua bridge
addEventHandler("onClientBrowserNavigate", root, function() end)

-- Nhận JS call từ browser
function triggerFromBrowser(eventName, ...)
    triggerEvent(eventName, localPlayer, ...)
end
