local SMOKE_DICT   = "core"
local SMOKE_FX     = "exp_grd_grenade_smoke"
local SMOKE_TIME   = Config.smokeTime       
local SMOKE_RADIUS = Config.smokeRadius         
local CIRCLE_POINTS  = Config.smokePoints        
local activeSmokes = {}          
local isInSmoke = false          
local radarWasShown = true       

CreateThread(function()
    local hash = GetHashKey("WEAPON_SMOKEGRENADE")

    while true do
        Citizen.InvokeNative(0x4757F00BC6323CFE, hash, 0.0)
        Wait(1000) 
    end
end)

local function ensurePtfxDict(dict)
    if not HasNamedPtfxAssetLoaded(dict) then
        RequestNamedPtfxAsset(dict)
        while not HasNamedPtfxAssetLoaded(dict) do
            Wait(0)
        end
    end
end

local function registerSmokeZone(coords)
    local expireAt = GetGameTimer() + SMOKE_TIME
    table.insert(activeSmokes, {
        coords   = coords,
        radius   = SMOKE_RADIUS,
        expireAt = expireAt
    })
end

local function startSmokeAt(coords)
    ensurePtfxDict(SMOKE_DICT)

    local fxHandles = {}

    UseParticleFxAssetNextCall(SMOKE_DICT)
    local centerFx = StartParticleFxLoopedAtCoord(
        SMOKE_FX,
        coords.x, coords.y, coords.z + 0.0,
        0.0, 0.0, 0.0,
        1.8,  
        false, false, false, false
    )
    if centerFx ~= -1 then
        table.insert(fxHandles, centerFx)
    end

    for i = 1, CIRCLE_POINTS do
        local angle = (i / CIRCLE_POINTS) * (2.0 * math.pi)
        local offsetX = math.cos(angle) * 0.0
        local offsetY = math.sin(angle) * 0.0

        UseParticleFxAssetNextCall(SMOKE_DICT)
        local fx = StartParticleFxLoopedAtCoord(
            SMOKE_FX,
            coords.x + offsetX,
            coords.y + offsetY,
            coords.z + 0.0,
            0.0, 0.0, 0.0,
            1.5, 
            false, false, false, false
        )

        if fx ~= -1 then
            table.insert(fxHandles, fx)
        end
    end

    registerSmokeZone(coords)

    CreateThread(function()
        Wait(SMOKE_TIME)
        for _, fx in ipairs(fxHandles) do
            StopParticleFxLooped(fx, false)
        end
    end)
end

local function applySmokeEffects()
    if isInSmoke then return end
    isInSmoke = true

    local ped = PlayerPedId()

    SetTimecycleModifier("NG_foggy")
    SetTimecycleModifierStrength(1.2)

    if Config.motionBlur == true then
        SetPedMotionBlur(ped, true)
    end

    if Config.cameraShake == true then
        ShakeGameplayCam("SMALL_EXPLOSION_SHAKE", 0.25)
    end

    radarWasShown = IsRadarEnabled()
    if radarWasShown then
        DisplayRadar(false)
    end
end

local function clearSmokeEffects()
    if not isInSmoke then return end
    isInSmoke = false

    local ped = PlayerPedId()

    ClearTimecycleModifier()

    if Config.motionBlur == true then
        SetPedMotionBlur(ped, false)
    end

    if Config.cameraShake == true then
        StopGameplayCamShaking(true)
    end

    if radarWasShown then
        DisplayRadar(true)
    end
end

CreateThread(function()
    while true do
        local ped = PlayerPedId()
        if DoesEntityExist(ped) and not IsEntityDead(ped) then
            local pCoords = GetEntityCoords(ped)
            local now = GetGameTimer()
            local inside = false

            for i = #activeSmokes, 1, -1 do
                local sm = activeSmokes[i]

                if now > sm.expireAt then
                    table.remove(activeSmokes, i)
                else
                    local dist = #(pCoords - sm.coords)
                    if dist <= sm.radius then
                        inside = true
                    end
                end
            end

            if inside then
                applySmokeEffects()
            else
                clearSmokeEffects()
            end
        else
            clearSmokeEffects()
        end

        Wait(150) 
    end
end)

RegisterNetEvent('custom_smoke:startSmoke', function(x, y, z)
    if Config.debug == true then
        print(('[custom_smoke] Start smoke at %.2f %.2f %.2f'):format(x, y, z)) 
    end
    local coords = vector3(x, y, z)
    startSmokeAt(coords)
end)
