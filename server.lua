AddEventHandler('explosionEvent', function(sender, ev)

    if Config.debug == true then
        print(('[custom_smoke] explosion from %s | type=%s | pos=%.2f %.2f %.2f'):format(
            tostring(sender),
            tostring(ev.explosionType),
            ev.posX, ev.posY, ev.posZ
        ))
    end

    local x, y, z = ev.posX, ev.posY, ev.posZ

    TriggerClientEvent('custom_smoke:startSmoke', -1, x, y, z)
end)
