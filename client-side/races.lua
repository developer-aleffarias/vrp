----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- SISTEMA DE CORRIDAS - CLIENT SIDE
----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

local currentRace = nil          -- dados da corrida atual
local raceState = "none"         -- none, lobby, countdown, racing, finished
local checkpoints = {}           -- checkpoints da pista
local currentCheckpoint = 0      -- checkpoint atual
local currentLap = 1             -- volta atual
local totalLaps = 1              -- total de voltas
local raceStartTime = 0          -- tempo de inicio
local ghostMode = false          -- modo fantasma
local checkpointBlips = {}       -- blips dos checkpoints
local checkpointMarkers = {}     -- dados dos markers
local raceId = nil               -- id da corrida
local positions = {}             -- posicoes dos jogadores
local myPosition = 1             -- minha posicao
local raceTimer = 0              -- timer da corrida
local speedKmh = 0               -- velocidade atual
local bestLapTime = nil          -- melhor volta

----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- CONSTANTES
----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
local CHECKPOINT_RADIUS = 12.0
local MARKER_HEIGHT = 2.0
local COLUMN_HEIGHT = 8.0

local COLORS = {
    checkpoint = { r = 140, g = 82, b = 255, a = 120 },       -- roxo
    nextCheckpoint = { r = 255, g = 215, b = 0, a = 180 },    -- dourado
    finishLine = { r = 0, g = 255, b = 100, a = 200 },        -- verde
    ghost = { r = 100, g = 100, b = 255, a = 80 },            -- azul translucido
}

----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- NUI COMUNICACAO
----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
local function sendNUI(action, data)
    if not data then data = {} end
    data.action = action
    SendNUIMessage(data)
end

----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- FUNCOES DE CHECKPOINT
----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
local function clearCheckpoints()
    for _, blip in ipairs(checkpointBlips) do
        if DoesBlipExist(blip) then
            RemoveBlip(blip)
        end
    end
    checkpointBlips = {}
    checkpointMarkers = {}
end

local function createCheckpointBlips()
    clearCheckpoints()
    for i, cp in ipairs(checkpoints) do
        local blip = AddBlipForCoord(cp.x, cp.y, cp.z)
        SetBlipSprite(blip, 1)
        SetBlipScale(blip, 0.6)

        if i == #checkpoints then
            SetBlipSprite(blip, 38) -- bandeira de chegada
            SetBlipColour(blip, 2)  -- verde
            SetBlipScale(blip, 0.9)
        else
            SetBlipColour(blip, 5) -- amarelo
        end

        SetBlipDisplay(blip, 2)
        SetBlipAsShortRange(blip, true)
        BeginTextCommandSetBlipName("STRING")
        if i == #checkpoints then
            AddTextComponentString("Chegada")
        else
            AddTextComponentString("CP " .. i)
        end
        EndTextCommandSetBlipName(blip)

        table.insert(checkpointBlips, blip)

        table.insert(checkpointMarkers, {
            x = cp.x, y = cp.y, z = cp.z,
            isFinish = (i == #checkpoints),
            index = i,
        })
    end
end

local function highlightNextCheckpoint()
    local nextIdx = currentCheckpoint + 1
    if nextIdx > #checkpoints then return end

    -- atualizar blip do proximo checkpoint
    for i, blip in ipairs(checkpointBlips) do
        if DoesBlipExist(blip) then
            if i == nextIdx then
                SetBlipScale(blip, 1.0)
                SetBlipColour(blip, 46) -- rosa/magenta
                SetBlipRoute(blip, true)
                SetBlipRouteColour(blip, 46)
            elseif i > nextIdx then
                SetBlipScale(blip, 0.5)
                SetBlipColour(blip, 5)
                SetBlipRoute(blip, false)
            else
                SetBlipScale(blip, 0.3)
                SetBlipColour(blip, 39) -- cinza
                SetBlipRoute(blip, false)
            end
        end
    end
end

----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- GHOST MODE
----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
local function enableGhostMode(duration)
    ghostMode = true
    local ped = PlayerPedId()
    SetEntityAlpha(ped, 150, false)

    local veh = GetVehiclePedIsIn(ped, false)
    if veh ~= 0 then
        SetEntityAlpha(veh, 150, false)
        SetEntityCollision(veh, false, false)
    end

    sendNUI("ghostMode", { active = true, duration = duration })

    SetTimeout(duration * 1000, function()
        ghostMode = false
        local p = PlayerPedId()
        ResetEntityAlpha(p)
        local v = GetVehiclePedIsIn(p, false)
        if v ~= 0 then
            ResetEntityAlpha(v)
            SetEntityCollision(v, true, true)
        end
        sendNUI("ghostMode", { active = false })
    end)
end

----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- DRAW 3D TEXT
----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
local function Draw3DText(x, y, z, text, scale, r, g, b, a)
    local onScreen, _x, _y = World3dToScreen2d(x, y, z + 2.0)
    if onScreen then
        SetTextScale(scale or 0.35, scale or 0.35)
        SetTextFont(4)
        SetTextProportional(1)
        SetTextColour(r or 255, g or 255, b or 255, a or 255)
        SetTextDropshadow(0, 0, 0, 0, 255)
        SetTextEdge(2, 0, 0, 0, 150)
        SetTextDropShadow()
        SetTextOutline()
        SetTextEntry("STRING")
        SetTextCentre(1)
        AddTextComponentString(text)
        DrawText(_x, _y)
    end
end

----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- EVENTOS: ENTRAR NA CORRIDA
----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
RegisterNetEvent("cr_races:joinedRace")
AddEventHandler("cr_races:joinedRace", function(_raceId, _trackId, _track, _gridPos, _entryFee, _allowBets)
    raceId = _raceId
    raceState = "lobby"
    checkpoints = _track.checkpoints
    totalLaps = _track.laps
    currentCheckpoint = 0
    currentLap = 1
    positions = {}
    myPosition = 1
    bestLapTime = nil

    currentRace = {
        id = _raceId,
        trackId = _trackId,
        track = _track,
        entryFee = _entryFee,
        allowBets = _allowBets,
    }

    -- teleportar para grid position
    local ped = PlayerPedId()
    local veh = GetVehiclePedIsIn(ped, false)

    if veh ~= 0 then
        SetEntityCoords(veh, _gridPos.x, _gridPos.y, _gridPos.z, false, false, false, false)
        SetEntityHeading(veh, _gridPos.w)
        FreezeEntityPosition(veh, true)
    else
        SetEntityCoords(ped, _gridPos.x, _gridPos.y, _gridPos.z, false, false, false, false)
        SetEntityHeading(ped, _gridPos.w)
    end

    createCheckpointBlips()

    sendNUI("showLobby", {
        trackName = _track.name,
        laps = _track.laps,
        entryFee = _entryFee,
        allowBets = _allowBets,
        raceId = _raceId,
        checkpoints = #_track.checkpoints,
    })
end)

----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- EVENTOS: ATUALIZAR LOBBY
----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
RegisterNetEvent("cr_races:updateLobby")
AddEventHandler("cr_races:updateLobby", function(participants, count, maxPlayers)
    sendNUI("updateLobby", {
        participants = participants,
        count = count,
        maxPlayers = maxPlayers,
    })
end)

----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- EVENTOS: CONTAGEM REGRESSIVA
----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
RegisterNetEvent("cr_races:countdown")
AddEventHandler("cr_races:countdown", function(seconds)
    raceState = "countdown"

    sendNUI("countdown", { seconds = seconds })

    -- efeito sonoro e visual
    for i = seconds, 1, -1 do
        SetTimeout((seconds - i) * 1000, function()
            if raceState == "countdown" then
                PlaySoundFrontend(-1, "3_2_1", "HUD_MINI_GAME_SOUNDSET", false)
                sendNUI("countdownTick", { remaining = i })
            end
        end)
    end
end)

----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- EVENTOS: INICIO DA CORRIDA
----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
RegisterNetEvent("cr_races:raceStart")
AddEventHandler("cr_races:raceStart", function(ghostDuration)
    raceState = "racing"
    raceStartTime = GetGameTimer()
    currentCheckpoint = 0
    currentLap = 1

    -- descongelar veiculo
    local ped = PlayerPedId()
    local veh = GetVehiclePedIsIn(ped, false)
    if veh ~= 0 then
        FreezeEntityPosition(veh, false)
    end

    -- som de largada
    PlaySoundFrontend(-1, "GO", "HUD_MINI_GAME_SOUNDSET", false)

    -- ghost mode
    if ghostDuration and ghostDuration > 0 then
        enableGhostMode(ghostDuration)
    end

    highlightNextCheckpoint()

    sendNUI("raceStart", {
        totalLaps = totalLaps,
        totalCheckpoints = #checkpoints,
    })
end)

----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- EVENTOS: NOVA VOLTA
----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
RegisterNetEvent("cr_races:newLap")
AddEventHandler("cr_races:newLap", function(lap, total, lapTime)
    currentLap = lap
    currentCheckpoint = 0

    highlightNextCheckpoint()

    PlaySoundFrontend(-1, "CHECKPOINT_PERFECT", "HUD_MINI_GAME_SOUNDSET", false)

    sendNUI("newLap", {
        lap = lap,
        totalLaps = total,
        lastLapTime = lapTime,
    })
end)

----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- EVENTOS: ATUALIZAR POSICOES
----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
RegisterNetEvent("cr_races:updatePositions")
AddEventHandler("cr_races:updatePositions", function(standings)
    positions = standings

    local passport = nil
    if vRPserver and vRPserver.getPassport then
        passport = vRPserver.getPassport()
    end

    for i, s in ipairs(standings) do
        if s.passport == passport then
            myPosition = i
            break
        end
    end

    sendNUI("updatePositions", {
        standings = standings,
        myPosition = myPosition,
        totalRacers = #standings,
    })
end)

----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- EVENTOS: CORRIDA TERMINADA (pessoal)
----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
RegisterNetEvent("cr_races:finished")
AddEventHandler("cr_races:finished", function(position, time)
    raceState = "finished"
    PlaySoundFrontend(-1, "CHECKPOINT_PERFECT", "HUD_MINI_GAME_SOUNDSET", false)

    sendNUI("personalFinish", {
        position = position,
        time = time,
    })
end)

----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- EVENTOS: JOGADOR TERMINOU
----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
RegisterNetEvent("cr_races:playerFinished")
AddEventHandler("cr_races:playerFinished", function(name, position, time)
    sendNUI("playerFinished", {
        name = name,
        position = position,
        time = time,
    })
end)

----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- EVENTOS: MELHOR VOLTA
----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
RegisterNetEvent("cr_races:bestLap")
AddEventHandler("cr_races:bestLap", function(name, time)
    sendNUI("bestLap", { name = name, time = time })
end)

----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- EVENTOS: DNF
----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
RegisterNetEvent("cr_races:dnf")
AddEventHandler("cr_races:dnf", function()
    raceState = "finished"
    sendNUI("dnf", {})
end)

----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- EVENTOS: RESULTADOS FINAIS
----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
RegisterNetEvent("cr_races:raceResults")
AddEventHandler("cr_races:raceResults", function(results, trackName)
    sendNUI("raceResults", {
        results = results,
        trackName = trackName,
    })
end)

----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- EVENTOS: CORRIDA CANCELADA
----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
RegisterNetEvent("cr_races:raceCancelled")
AddEventHandler("cr_races:raceCancelled", function(reason)
    raceState = "none"
    currentRace = nil
    raceId = nil
    clearCheckpoints()
    sendNUI("raceCancelled", { reason = reason })
end)

----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- EVENTOS: SAIU DA CORRIDA
----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
RegisterNetEvent("cr_races:leftRace")
AddEventHandler("cr_races:leftRace", function()
    raceState = "none"
    currentRace = nil
    raceId = nil
    clearCheckpoints()
    sendNUI("hideAll", {})
end)

----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- EVENTOS: LIMPEZA
----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
RegisterNetEvent("cr_races:cleanup")
AddEventHandler("cr_races:cleanup", function()
    raceState = "none"
    currentRace = nil
    raceId = nil
    currentCheckpoint = 0
    currentLap = 1
    positions = {}
    clearCheckpoints()
    sendNUI("hideAll", {})
end)

----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- EVENTOS: CORRIDA CRIADA (NOTIFICACAO GLOBAL)
----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
RegisterNetEvent("cr_races:raceCreated")
AddEventHandler("cr_races:raceCreated", function(_raceId, trackName, entryFee, hostName)
    sendNUI("raceInvite", {
        raceId = _raceId,
        trackName = trackName,
        entryFee = entryFee,
        hostName = hostName,
    })
end)

----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- EVENTOS: NOTIFICACAO
----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
RegisterNetEvent("cr_races:notify")
AddEventHandler("cr_races:notify", function(msg, msgType, duration)
    sendNUI("notify", { message = msg, type = msgType, duration = duration })
end)

----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- THREAD PRINCIPAL - CHECKPOINTS E HUD
----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
Citizen.CreateThread(function()
    while true do
        local sleep = 500

        if raceState == "racing" then
            sleep = 0
            local ped = PlayerPedId()
            local pCoords = GetEntityCoords(ped)
            local veh = GetVehiclePedIsIn(ped, false)

            -- velocidade
            if veh ~= 0 then
                local speed = GetEntitySpeed(veh)
                speedKmh = math.floor(speed * 3.6)
            else
                speedKmh = 0
            end

            -- timer
            raceTimer = GetGameTimer() - raceStartTime

            -- enviar HUD data
            sendNUI("updateHUD", {
                speed = speedKmh,
                time = raceTimer,
                lap = currentLap,
                totalLaps = totalLaps,
                checkpoint = currentCheckpoint,
                totalCheckpoints = #checkpoints,
                position = myPosition,
                totalRacers = #positions,
            })

            -- verificar checkpoints
            local nextIdx = currentCheckpoint + 1
            if nextIdx <= #checkpoints then
                local cp = checkpoints[nextIdx]
                local dist = #(pCoords - vector3(cp.x, cp.y, cp.z))

                if dist < CHECKPOINT_RADIUS then
                    currentCheckpoint = nextIdx
                    vRPserver._raceCheckpoint(raceId, nextIdx)
                    PlaySoundFrontend(-1, "CHECKPOINT_NORMAL", "HUD_MINI_GAME_SOUNDSET", false)
                    highlightNextCheckpoint()

                    sendNUI("checkpointHit", {
                        current = nextIdx,
                        total = #checkpoints,
                    })
                end
            end

            -- enviar velocidade para server (throttled)
            if GetGameTimer() % 2000 < 50 then
                vRPserver._updateRaceSpeed(raceId, speedKmh)
            end

        elseif raceState == "lobby" then
            sleep = 100
            -- freeze veiculo no lobby
            local ped = PlayerPedId()
            local veh = GetVehiclePedIsIn(ped, false)
            if veh ~= 0 then
                FreezeEntityPosition(veh, true)
            end

        elseif raceState == "countdown" then
            sleep = 0
            -- manter congelado
            local ped = PlayerPedId()
            local veh = GetVehiclePedIsIn(ped, false)
            if veh ~= 0 then
                FreezeEntityPosition(veh, true)
            end
        end

        Citizen.Wait(sleep)
    end
end)

----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- THREAD DE MARKERS 3D
----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
Citizen.CreateThread(function()
    while true do
        local sleep = 500

        if raceState == "racing" and #checkpointMarkers > 0 then
            sleep = 0
            local ped = PlayerPedId()
            local pCoords = GetEntityCoords(ped)
            local nextIdx = currentCheckpoint + 1

            for i, marker in ipairs(checkpointMarkers) do
                if i >= nextIdx and i <= nextIdx + 2 then
                    local dist = #(pCoords - vector3(marker.x, marker.y, marker.z))

                    if dist < 200.0 then
                        local color
                        if i == nextIdx then
                            if marker.isFinish and currentLap >= totalLaps then
                                color = COLORS.finishLine
                            else
                                color = COLORS.nextCheckpoint
                            end
                        else
                            color = COLORS.checkpoint
                        end

                        -- cilindro no chao
                        DrawMarker(1,
                            marker.x, marker.y, marker.z - 1.0,
                            0.0, 0.0, 0.0,
                            0.0, 0.0, 0.0,
                            CHECKPOINT_RADIUS * 2, CHECKPOINT_RADIUS * 2, MARKER_HEIGHT,
                            color.r, color.g, color.b, color.a,
                            false, true, 2, false, nil, nil, false
                        )

                        -- coluna de luz vertical (proximo checkpoint)
                        if i == nextIdx then
                            DrawMarker(1,
                                marker.x, marker.y, marker.z,
                                0.0, 0.0, 0.0,
                                0.0, 0.0, 0.0,
                                2.0, 2.0, COLUMN_HEIGHT,
                                color.r, color.g, color.b, 40,
                                false, true, 2, false, nil, nil, false
                            )
                        end

                        -- texto 3D
                        if dist < 80.0 then
                            local label
                            if marker.isFinish and currentLap >= totalLaps then
                                label = "CHEGADA"
                            elseif marker.isFinish then
                                label = "VOLTA " .. currentLap .. "/" .. totalLaps
                            else
                                label = "CP " .. i .. "/" .. #checkpointMarkers
                            end

                            if i == nextIdx then
                                Draw3DText(marker.x, marker.y, marker.z + 2.0, label, 0.45, color.r, color.g, color.b, 255)
                            end
                        end
                    end
                end
            end
        end

        Citizen.Wait(sleep)
    end
end)

----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- NUI CALLBACKS
----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
RegisterNUICallback("race_action", function(data, cb)
    if data.type == "startRace" then
        if raceId then
            vRPserver._startCurrentRace(raceId)
        end
    elseif data.type == "leaveRace" then
        vRPserver._leaveCurrentRace()
    elseif data.type == "joinRace" then
        -- nao faz nada no client, menu faz via server
    elseif data.type == "placeBet" then
        if raceId and data.target and data.amount then
            vRPserver._placeBet(raceId, data.target, data.amount)
        end
    end
    cb("ok")
end)

----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- COMANDOS LOCAIS
----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
RegisterCommand("sairCorrida", function()
    if raceState ~= "none" then
        vRPserver._leaveCurrentRace()
    end
end, false)

print("^2[CR-RACES]^0 Client-side carregado com sucesso!")
