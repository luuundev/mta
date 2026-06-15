-- ⚙️ 1. CORE BRIDGE
-- ⚙️ CORE
Core = {}

function Core.isReady(player)
    return isElement(player) and getElementData(player, "char:loaded") == true
end

function isPlayerReady(player)
    return Core.isReady(player)
end

outputDebugString("[VCC-CORE] Bridge module loaded.")