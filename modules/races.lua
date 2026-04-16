local cfg = module("cfg/races")

--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- VARIAVEIS
--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
local ActiveRaces = {}      -- corridas ativas { [raceId] = raceData }
local PlayerRaces = {}      -- jogador -> raceId
local RaceIdCounter = 0     -- contador de IDs
local RaceBets = {}         -- apostas { [raceId] = { [passport] = amount } }
local RaceHistory = {}      -- historico de corridas

--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- FUNCOES AUXILIARES
--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
local function generateRaceId()
    RaceIdCounter = RaceIdCounter + 1
    return "RACE_" .. RaceIdCounter
end

local function getOnlinePassport(source)
    local passport = vRP.Passport(source)
    if not passport then
        passport = vRP.getUserId(source)
    end
    return passport
end

local function formatTime(ms)
    local totalSeconds = math.floor(ms / 1000)
    local minutes = math.floor(totalSeconds / 60)
    local seconds = totalSeconds % 60
    local millis = ms % 1000
    return string.format("%02d:%02d.%03d", minutes, seconds, millis)
end

local function payPlayer(passport, amount)
    if cfg.currency == "bank" then
        if vRP.giveBankMoney then
            vRP.giveBankMoney(passport, amount)
        elseif vRP.GiveBank then
            vRP.GiveBank(passport, amount)
        end
    else
        if vRP.giveMoney then
            vRP.giveMoney(passport, amount)
        end
    end
end

local function chargePlayer(passport, amount)
    if cfg.currency == "bank" then
        if vRP.tryFullPayment then
            return vRP.tryFullPayment(passport, amount)
        elseif vRP.PaymentBank then
            return vRP.PaymentBank(passport, amount)
        elseif vRP.tryWithdraw then
            return vRP.tryWithdraw(passport, amount)
        end
    else
        if vRP.tryPayment then
            return vRP.tryPayment(passport, amount)
        end
    end
    return false
end

local function getPlayerName(passport)
    local identity = nil
    if vRP.Identity then
        identity = vRP.Identity(passport)
    elseif vRP.getUserIdentity then
        identity = vRP.getUserIdentity(passport)
    end
    if identity then
        return (identity.name or identity["name"] or "Desconhecido") .. " " .. (identity.name2 or identity["name2"] or identity.firstname or "")
    end
    return "Piloto #" .. passport
end

local function getPlayerSource(passport)
    if vRP.Source then
        return vRP.Source(passport)
    elseif vRP.getUserSource then
        return vRP.getUserSource(passport)
    end
    return nil
end

local function notifyPlayer(source, msg, msgType, duration)
    if not duration then duration = 5000 end
    if not msgType then msgType = "info" end
    TriggerClientEvent("Notify", source, msgType, msg, duration)
    TriggerClientEvent("cr_races:notify", source, msg, msgType, duration)
end

local function broadcastToRace(raceId, eventName, ...)
    local race = ActiveRaces[raceId]
    if not race then return end
    for passport, data in pairs(race.participants) do
        local src = getPlayerSource(passport)
        if src then
            TriggerClientEvent(eventName, src, ...)
        end
    end
end

local function broadcastToRaceSpectators(raceId, eventName, ...)
    local race = ActiveRaces[raceId]
    if not race then return end
    for _, src in pairs(race.spectators or {}) do
        TriggerClientEvent(eventName, src, ...)
    end
end

--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- CRIAR CORRIDA
--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
function vRP.createRace(source, trackId, entryFee, allowBets)
    local passport = getOnlinePassport(source)
    if not passport then return false, "Passaporte invalido" end

    if PlayerRaces[passport] then
        return false, "Voce ja esta em uma corrida"
    end

    local track = cfg.tracks[trackId]
    if not track then
        return false, "Pista nao encontrada"
    end

    if not entryFee then entryFee = cfg.entryFee end
    if entryFee < 0 then entryFee = 0 end

    local raceId = generateRaceId()

    ActiveRaces[raceId] = {
        id = raceId,
        trackId = trackId,
        track = track,
        host = passport,
        hostSource = source,
        entryFee = entryFee,
        allowBets = allowBets or false,
        state = "lobby",          -- lobby, countdown, racing, finished
        participants = {},
        spectators = {},
        finishOrder = {},
        startTime = nil,
        createdAt = os.time(),
        maxPlayers = cfg.maxPlayers,
    }

    RaceBets[raceId] = {}

    -- host entra automaticamente
    vRP.joinRace(source, raceId)

    -- notificar todos os jogadores online
    local players = vRP.Players and vRP.Players() or GetPlayers()
    for _, src in pairs(players) do
        local s = tonumber(src)
        if s and s ~= source then
            local playerName = getPlayerName(passport)
            TriggerClientEvent("cr_races:raceCreated", s, raceId, track.name, entryFee, playerName)
        end
    end

    return true, raceId
end

--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- ENTRAR NA CORRIDA
--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
function vRP.joinRace(source, raceId)
    local passport = getOnlinePassport(source)
    if not passport then return false, "Passaporte invalido" end

    if PlayerRaces[passport] then
        return false, "Voce ja esta em uma corrida"
    end

    local race = ActiveRaces[raceId]
    if not race then
        return false, "Corrida nao encontrada"
    end

    if race.state ~= "lobby" then
        return false, "A corrida ja comecou"
    end

    local count = 0
    for _ in pairs(race.participants) do count = count + 1 end
    if count >= race.maxPlayers then
        return false, "Corrida lotada"
    end

    -- cobrar taxa de inscricao
    if race.entryFee > 0 and passport ~= race.host then
        local paid = chargePlayer(passport, race.entryFee)
        if not paid then
            return false, "Dinheiro insuficiente para a inscricao ($" .. race.entryFee .. ")"
        end
    elseif race.entryFee > 0 and passport == race.host then
        local paid = chargePlayer(passport, race.entryFee)
        if not paid then
            return false, "Dinheiro insuficiente para a inscricao ($" .. race.entryFee .. ")"
        end
    end

    local gridIndex = count + 1
    local gridPos = race.track.gridPositions[gridIndex] or race.track.startPosition

    race.participants[passport] = {
        source = source,
        passport = passport,
        name = getPlayerName(passport),
        checkpoint = 0,
        lap = 1,
        totalCheckpoints = 0,
        bestLap = nil,
        currentLapStart = nil,
        finishTime = nil,
        position = gridIndex,
        dnf = false,
        gridPosition = gridPos,
    }

    PlayerRaces[passport] = raceId

    -- teleportar jogador para grid
    TriggerClientEvent("cr_races:joinedRace", source, raceId, race.trackId, race.track, gridPos, race.entryFee, race.allowBets)

    -- atualizar lobby para todos
    local participants = {}
    for p, data in pairs(race.participants) do
        table.insert(participants, { passport = p, name = data.name, position = data.position })
    end

    broadcastToRace(raceId, "cr_races:updateLobby", participants, count + 1, race.maxPlayers)

    notifyPlayer(source, "Voce entrou na corrida: " .. race.track.name, "sucesso")

    return true
end

--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- SAIR DA CORRIDA
--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
function vRP.leaveRace(source)
    local passport = getOnlinePassport(source)
    if not passport then return end

    local raceId = PlayerRaces[passport]
    if not raceId then return end

    local race = ActiveRaces[raceId]
    if not race then
        PlayerRaces[passport] = nil
        return
    end

    if race.state == "lobby" then
        race.participants[passport] = nil
        PlayerRaces[passport] = nil

        TriggerClientEvent("cr_races:leftRace", source)

        -- se host saiu, cancelar corrida
        if passport == race.host then
            for p, data in pairs(race.participants) do
                local src = getPlayerSource(p)
                if src then
                    -- devolver taxa
                    if race.entryFee > 0 then
                        payPlayer(p, race.entryFee)
                    end
                    PlayerRaces[p] = nil
                    TriggerClientEvent("cr_races:raceCancelled", src, "O organizador cancelou a corrida")
                end
            end
            ActiveRaces[raceId] = nil
            RaceBets[raceId] = nil
        else
            -- devolver taxa
            if race.entryFee > 0 then
                payPlayer(passport, race.entryFee)
                notifyPlayer(source, "Taxa de inscricao devolvida: $" .. race.entryFee, "sucesso")
            end

            -- atualizar lobby
            local participants = {}
            local count = 0
            for p, data in pairs(race.participants) do
                count = count + 1
                table.insert(participants, { passport = p, name = data.name, position = data.position })
            end
            broadcastToRace(raceId, "cr_races:updateLobby", participants, count, race.maxPlayers)
        end
    elseif race.state == "racing" then
        local pData = race.participants[passport]
        if pData then
            pData.dnf = true
            pData.finishTime = -1
        end
        PlayerRaces[passport] = nil
        TriggerClientEvent("cr_races:leftRace", source)
        notifyPlayer(source, "Voce abandonou a corrida (DNF)", "negado")
    end
end

--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- INICIAR CORRIDA
--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
function vRP.startRace(source, raceId)
    local passport = getOnlinePassport(source)
    if not passport then return false, "Passaporte invalido" end

    local race = ActiveRaces[raceId]
    if not race then return false, "Corrida nao encontrada" end

    if passport ~= race.host then
        return false, "Apenas o organizador pode iniciar"
    end

    if race.state ~= "lobby" then
        return false, "A corrida ja foi iniciada"
    end

    local count = 0
    for _ in pairs(race.participants) do count = count + 1 end
    if count < cfg.minPlayers then
        return false, "Minimo de " .. cfg.minPlayers .. " jogadores necessarios"
    end

    race.state = "countdown"

    -- enviar countdown para todos
    broadcastToRace(raceId, "cr_races:countdown", cfg.countdownTime)

    -- timer para inicio
    SetTimeout(cfg.countdownTime * 1000, function()
        if not ActiveRaces[raceId] then return end
        if race.state ~= "countdown" then return end

        race.state = "racing"
        race.startTime = GetGameTimer()

        for p, data in pairs(race.participants) do
            data.currentLapStart = race.startTime
        end

        broadcastToRace(raceId, "cr_races:raceStart", cfg.ghostModeTime)

        -- DNF timer
        SetTimeout(cfg.dnfTime * 1000, function()
            if not ActiveRaces[raceId] then return end
            if race.state ~= "racing" then return end
            -- DNF para quem nao terminou
            for p, data in pairs(race.participants) do
                if not data.finishTime then
                    data.dnf = true
                    data.finishTime = -1
                    local src = getPlayerSource(p)
                    if src then
                        TriggerClientEvent("cr_races:dnf", src)
                        notifyPlayer(src, "Tempo esgotado! DNF", "negado")
                    end
                end
            end
            vRP.finishRace(raceId)
        end)
    end)

    return true
end

--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- CHECKPOINT ATINGIDO
--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
function vRP.raceCheckpoint(source, raceId, checkpointIndex)
    local passport = getOnlinePassport(source)
    if not passport then return end

    local race = ActiveRaces[raceId]
    if not race or race.state ~= "racing" then return end

    local pData = race.participants[passport]
    if not pData or pData.dnf or pData.finishTime then return end

    local totalCheckpoints = #race.track.checkpoints
    local expectedCheckpoint = pData.checkpoint + 1

    if checkpointIndex ~= expectedCheckpoint then return end

    pData.checkpoint = checkpointIndex
    pData.totalCheckpoints = pData.totalCheckpoints + 1

    -- verificar se completou a volta
    if checkpointIndex >= totalCheckpoints then
        local now = GetGameTimer()
        local lapTime = now - (pData.currentLapStart or race.startTime)

        if not pData.bestLap or lapTime < pData.bestLap then
            pData.bestLap = lapTime
        end

        if pData.lap >= race.track.laps then
            -- TERMINOU A CORRIDA
            pData.finishTime = now - race.startTime
            table.insert(race.finishOrder, passport)

            local position = #race.finishOrder
            TriggerClientEvent("cr_races:finished", source, position, formatTime(pData.finishTime))
            notifyPlayer(source, position .. "o lugar! Tempo: " .. formatTime(pData.finishTime), "sucesso")

            broadcastToRace(raceId, "cr_races:playerFinished", pData.name, position, formatTime(pData.finishTime))

            -- verificar se todos terminaram
            local allDone = true
            for p, d in pairs(race.participants) do
                if not d.finishTime and not d.dnf then
                    allDone = false
                    break
                end
            end

            if allDone then
                vRP.finishRace(raceId)
            end
        else
            -- proxima volta
            pData.lap = pData.lap + 1
            pData.checkpoint = 0
            pData.currentLapStart = now

            TriggerClientEvent("cr_races:newLap", source, pData.lap, race.track.laps, formatTime(lapTime))

            if pData.bestLap == lapTime then
                broadcastToRace(raceId, "cr_races:bestLap", pData.name, formatTime(lapTime))
            end
        end
    end

    -- atualizar posicoes de todos
    vRP.updateRacePositions(raceId)
end

--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- ATUALIZAR POSICOES
--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
function vRP.updateRacePositions(raceId)
    local race = ActiveRaces[raceId]
    if not race then return end

    local standings = {}
    for p, data in pairs(race.participants) do
        table.insert(standings, {
            passport = p,
            name = data.name,
            checkpoint = data.totalCheckpoints,
            lap = data.lap,
            finishTime = data.finishTime,
            dnf = data.dnf,
            bestLap = data.bestLap and formatTime(data.bestLap) or "--:--:---",
        })
    end

    -- ordenar por progresso (quem terminou primeiro, depois por checkpoints)
    table.sort(standings, function(a, b)
        if a.finishTime and b.finishTime then
            if a.finishTime == -1 then return false end
            if b.finishTime == -1 then return true end
            return a.finishTime < b.finishTime
        end
        if a.finishTime and not b.finishTime then return true end
        if not a.finishTime and b.finishTime then return false end
        if a.dnf and not b.dnf then return false end
        if not a.dnf and b.dnf then return true end
        if a.checkpoint ~= b.checkpoint then return a.checkpoint > b.checkpoint end
        return a.lap > b.lap
    end)

    -- atribuir posicoes
    for i, s in ipairs(standings) do
        s.position = i
    end

    broadcastToRace(raceId, "cr_races:updatePositions", standings)
end

--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- FINALIZAR CORRIDA
--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
function vRP.finishRace(raceId)
    local race = ActiveRaces[raceId]
    if not race then return end
    if race.state == "finished" then return end

    race.state = "finished"

    -- calcular pool de premios
    local totalPool = 0
    local participantCount = 0
    for p, _ in pairs(race.participants) do
        participantCount = participantCount + 1
        totalPool = totalPool + race.entryFee
    end

    -- distribuir premios
    local results = {}
    for i, passport in ipairs(race.finishOrder) do
        local pData = race.participants[passport]
        local reward = cfg.rewards[i]
        local prize = 0

        if reward and totalPool > 0 then
            prize = math.floor(race.entryFee * reward.multiplier)
        end

        if prize > 0 then
            payPlayer(passport, prize)
        end

        table.insert(results, {
            position = i,
            name = pData.name,
            passport = passport,
            time = pData.finishTime and formatTime(pData.finishTime) or "DNF",
            prize = prize,
            bestLap = pData.bestLap and formatTime(pData.bestLap) or "--:--:---",
            dnf = pData.dnf or false,
        })

        local src = getPlayerSource(passport)
        if src and prize > 0 then
            notifyPlayer(src, "Premio: $" .. prize, "sucesso")
        end
    end

    -- adicionar DNFs
    for p, data in pairs(race.participants) do
        if data.dnf or not data.finishTime then
            local alreadyAdded = false
            for _, r in ipairs(results) do
                if r.passport == p then alreadyAdded = true break end
            end
            if not alreadyAdded then
                table.insert(results, {
                    position = #results + 1,
                    name = data.name,
                    passport = p,
                    time = "DNF",
                    prize = 0,
                    bestLap = data.bestLap and formatTime(data.bestLap) or "--:--:---",
                    dnf = true,
                })
            end
        end
    end

    -- processar apostas
    if race.allowBets and RaceBets[raceId] then
        local winner = race.finishOrder[1]
        if winner then
            for passport, betData in pairs(RaceBets[raceId]) do
                if betData.target == winner then
                    local winnings = math.floor(betData.amount * 2.5)
                    payPlayer(passport, winnings)
                    local src = getPlayerSource(passport)
                    if src then
                        notifyPlayer(src, "Aposta vencedora! Ganhou $" .. winnings, "sucesso")
                    end
                end
            end
        end
    end

    -- enviar resultados finais
    broadcastToRace(raceId, "cr_races:raceResults", results, race.track.name)

    -- salvar historico
    table.insert(RaceHistory, {
        raceId = raceId,
        trackName = race.track.name,
        results = results,
        totalPool = totalPool,
        date = os.time(),
    })

    -- limpar apos 30 segundos
    SetTimeout(30000, function()
        if ActiveRaces[raceId] then
            for p, _ in pairs(race.participants) do
                PlayerRaces[p] = nil
                local src = getPlayerSource(p)
                if src then
                    TriggerClientEvent("cr_races:cleanup", src)
                end
            end
            ActiveRaces[raceId] = nil
            RaceBets[raceId] = nil
        end
    end)
end

--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- APOSTAR
--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
function vRP.placeBet(source, raceId, targetPassport, amount)
    local passport = getOnlinePassport(source)
    if not passport then return false, "Passaporte invalido" end

    local race = ActiveRaces[raceId]
    if not race then return false, "Corrida nao encontrada" end
    if not race.allowBets then return false, "Apostas nao permitidas nesta corrida" end
    if race.state ~= "lobby" then return false, "Apostas so podem ser feitas no lobby" end

    if amount < cfg.minBet then return false, "Aposta minima: $" .. cfg.minBet end
    if amount > cfg.maxBet then return false, "Aposta maxima: $" .. cfg.maxBet end

    if not race.participants[targetPassport] then
        return false, "Piloto nao encontrado na corrida"
    end

    local paid = chargePlayer(passport, amount)
    if not paid then return false, "Dinheiro insuficiente" end

    RaceBets[raceId][passport] = {
        amount = amount,
        target = targetPassport,
    }

    notifyPlayer(source, "Aposta de $" .. amount .. " registrada!", "sucesso")
    return true
end

--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- LISTAR CORRIDAS DISPONIVEIS
--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
function vRP.getAvailableRaces()
    local available = {}
    for raceId, race in pairs(ActiveRaces) do
        if race.state == "lobby" then
            local count = 0
            for _ in pairs(race.participants) do count = count + 1 end
            table.insert(available, {
                id = raceId,
                trackName = race.track.name,
                trackId = race.trackId,
                category = race.track.category,
                entryFee = race.entryFee,
                hostName = getPlayerName(race.host),
                players = count,
                maxPlayers = race.maxPlayers,
                allowBets = race.allowBets,
                laps = race.track.laps,
            })
        end
    end
    return available
end

function vRP.getTrackList()
    local tracks = {}
    for id, track in pairs(cfg.tracks) do
        table.insert(tracks, {
            id = id,
            name = track.name,
            description = track.description,
            laps = track.laps,
            category = track.category,
            checkpoints = #track.checkpoints,
        })
    end
    return tracks
end

--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- TUNNEL CALLBACKS (CLIENT -> SERVER)
--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
function tvRP.openRaceMenu()
    local source = source
    local passport = getOnlinePassport(source)
    if not passport then return end

    -- construir menu
    local menudata = { name = "CORRIDAS" }

    menudata["Criar Corrida"] = { function(player)
        tvRP.openCreateRaceMenu(player)
    end, "Organizar uma nova corrida" }

    menudata["Corridas Disponiveis"] = { function(player)
        tvRP.openAvailableRacesMenu(player)
    end, "Ver corridas abertas para entrar" }

    menudata["Minhas Estatisticas"] = { function(player)
        -- placeholder para stats
        notifyPlayer(player, "Em breve!", "info")
    end, "Ver suas estatisticas de corrida" }

    vRP.openMenu(source, menudata)
end

function tvRP.openCreateRaceMenu(playerSource)
    local source = playerSource or source
    local passport = getOnlinePassport(source)
    if not passport then return end

    local menudata = { name = "CRIAR CORRIDA" }

    for trackId, track in pairs(cfg.tracks) do
        local cat = cfg.categories[track.category] or { name = "?" }
        menudata[track.name .. " (" .. cat.name .. ")"] = { function(player)
            -- submenu de config
            local submenu = { name = track.name }

            submenu["Iniciar (Taxa: $" .. cfg.entryFee .. ")"] = { function(p)
                local ok, result = vRP.createRace(p, trackId, cfg.entryFee, false)
                if ok then
                    notifyPlayer(p, "Corrida criada! ID: " .. result, "sucesso")
                    vRP.closeMenu(p)
                else
                    notifyPlayer(p, result, "negado")
                end
            end, "Criar com taxa padrao" }

            submenu["Iniciar com Apostas ($" .. cfg.entryFee .. ")"] = { function(p)
                local ok, result = vRP.createRace(p, trackId, cfg.entryFee, true)
                if ok then
                    notifyPlayer(p, "Corrida com apostas criada! ID: " .. result, "sucesso")
                    vRP.closeMenu(p)
                else
                    notifyPlayer(p, result, "negado")
                end
            end, "Criar com apostas habilitadas" }

            submenu["Corrida Gratuita"] = { function(p)
                local ok, result = vRP.createRace(p, trackId, 0, false)
                if ok then
                    notifyPlayer(p, "Corrida gratuita criada!", "sucesso")
                    vRP.closeMenu(p)
                else
                    notifyPlayer(p, result, "negado")
                end
            end, "Sem taxa de inscricao" }

            vRP.openMenu(player, submenu)
        end, track.description .. " | " .. track.laps .. " volta(s) | " .. #track.checkpoints .. " checkpoints" }
    end

    vRP.openMenu(source, menudata)
end

function tvRP.openAvailableRacesMenu(playerSource)
    local source = playerSource or source
    local passport = getOnlinePassport(source)
    if not passport then return end

    local races = vRP.getAvailableRaces()

    if #races == 0 then
        notifyPlayer(source, "Nenhuma corrida disponivel no momento", "info")
        return
    end

    local menudata = { name = "CORRIDAS DISPONIVEIS" }

    for _, race in ipairs(races) do
        local cat = cfg.categories[race.category] or { name = "?" }
        local label = race.trackName .. " [" .. race.players .. "/" .. race.maxPlayers .. "]"
        menudata[label] = { function(player)
            local ok, err = vRP.joinRace(player, race.id)
            if ok then
                vRP.closeMenu(player)
            else
                notifyPlayer(player, err, "negado")
            end
        end, "Host: " .. race.hostName .. " | Taxa: $" .. race.entryFee .. " | " .. cat.name .. " | " .. race.laps .. " volta(s)" }
    end

    vRP.openMenu(source, menudata)
end

function tvRP.raceCheckpoint(raceId, checkpointIndex)
    local source = source
    vRP.raceCheckpoint(source, raceId, checkpointIndex)
end

function tvRP.leaveCurrentRace()
    local source = source
    vRP.leaveRace(source)
end

function tvRP.startCurrentRace(raceId)
    local source = source
    local ok, err = vRP.startRace(source, raceId)
    if not ok then
        notifyPlayer(source, err, "negado")
    end
end

function tvRP.placeBet(raceId, targetPassport, amount)
    local source = source
    local ok, err = vRP.placeBet(source, raceId, targetPassport, parseInt(amount))
    if not ok then
        notifyPlayer(source, err, "negado")
    end
end

function tvRP.getRaceParticipants(raceId)
    local race = ActiveRaces[raceId]
    if not race then return {} end
    local list = {}
    for p, data in pairs(race.participants) do
        table.insert(list, { passport = p, name = data.name })
    end
    return list
end

function tvRP.updateRaceSpeed(raceId, speed)
    local source = source
    local passport = getOnlinePassport(source)
    if not passport then return end
    local race = ActiveRaces[raceId]
    if not race then return end
    local pData = race.participants[passport]
    if pData then
        pData.speed = speed
    end
end

--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- COMANDO
--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
RegisterCommand(cfg.command, function(source, args)
    if source > 0 then
        tvRP.openRaceMenu()
    end
end, false)

--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- DESCONEXAO
--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
AddEventHandler("playerDropped", function()
    local source = source
    local passport = getOnlinePassport(source)
    if passport and PlayerRaces[passport] then
        vRP.leaveRace(source)
    end
end)

--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- LOG
--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
print("^2[CR-RACES]^0 Sistema de corridas carregado com sucesso! (" .. cfg.command .. ")")
