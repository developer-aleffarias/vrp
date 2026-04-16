local cfg = {}

--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- CONFIGURACOES GERAIS
--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
cfg.command = "corrida"                    -- comando para abrir menu de corridas
cfg.adminPermission = "perm.admin"         -- permissao para criar/gerenciar corridas
cfg.organizerPermission = "perm.corridas"  -- permissao para organizar corridas

cfg.currency = "bank"                      -- "bank" ou "money" (carteira)
cfg.minBet = 500                           -- aposta minima
cfg.maxBet = 50000                         -- aposta maxima
cfg.entryFee = 1000                        -- taxa de inscricao padrao
cfg.minPlayers = 2                         -- minimo de jogadores para iniciar
cfg.maxPlayers = 12                        -- maximo de jogadores por corrida

cfg.countdownTime = 10                     -- tempo de contagem regressiva (segundos)
cfg.dnfTime = 300                          -- tempo maximo para DNF (segundos)
cfg.ghostModeTime = 5                      -- tempo de ghost mode apos largada (segundos)
cfg.checkpointRadius = 12.0                -- raio do checkpoint

cfg.rewards = {
    [1] = { multiplier = 3.0, xp = 100 }, -- 1o lugar: 3x a taxa de inscricao + 100xp
    [2] = { multiplier = 1.5, xp = 50 },  -- 2o lugar: 1.5x + 50xp
    [3] = { multiplier = 1.0, xp = 25 },  -- 3o lugar: 1x + 25xp
}

cfg.blipColor = 5                          -- cor do blip (amarelo)
cfg.blipSprite = 315                       -- sprite do blip

--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- PISTAS DE CORRIDA
--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
cfg.tracks = {
    ["ls_airport"] = {
        name = "Aeroporto LS",
        description = "Circuito rapido ao redor do aeroporto de Los Santos",
        laps = 2,
        category = "street",
        thumbnail = "airport",
        startPosition = vector4(-1034.37, -2733.64, 20.17, 240.0),
        checkpoints = {
            vector3(-1161.92, -2894.72, 13.95),
            vector3(-1479.51, -2866.27, 13.95),
            vector3(-1630.73, -2688.95, 13.95),
            vector3(-1696.49, -2478.20, 13.95),
            vector3(-1572.46, -2290.54, 13.95),
            vector3(-1282.80, -2267.21, 13.95),
            vector3(-1082.96, -2344.62, 13.95),
            vector3(-954.18, -2546.76, 13.95),
            vector3(-1034.37, -2733.64, 20.17),
        },
        gridPositions = {
            vector4(-1034.37, -2733.64, 20.17, 240.0),
            vector4(-1030.37, -2737.64, 20.17, 240.0),
            vector4(-1038.37, -2729.64, 20.17, 240.0),
            vector4(-1026.37, -2741.64, 20.17, 240.0),
            vector4(-1042.37, -2725.64, 20.17, 240.0),
            vector4(-1022.37, -2745.64, 20.17, 240.0),
            vector4(-1046.37, -2721.64, 20.17, 240.0),
            vector4(-1018.37, -2749.64, 20.17, 240.0),
            vector4(-1050.37, -2717.64, 20.17, 240.0),
            vector4(-1014.37, -2753.64, 20.17, 240.0),
            vector4(-1054.37, -2713.64, 20.17, 240.0),
            vector4(-1010.37, -2757.64, 20.17, 240.0),
        }
    },
    ["vinewood_hills"] = {
        name = "Vinewood Hills",
        description = "Subida perigosa pelas colinas de Vinewood",
        laps = 1,
        category = "offroad",
        thumbnail = "hills",
        startPosition = vector4(253.75, 218.46, 106.29, 160.0),
        checkpoints = {
            vector3(307.91, 168.79, 104.49),
            vector3(415.51, 110.23, 100.06),
            vector3(556.53, 50.63, 96.45),
            vector3(651.54, 18.62, 87.99),
            vector3(757.30, 30.67, 78.61),
            vector3(867.85, -2.63, 78.80),
            vector3(938.17, 28.26, 71.17),
            vector3(1040.15, 48.52, 79.96),
            vector3(1163.32, 106.90, 81.77),
            vector3(1197.95, 222.14, 82.19),
        },
        gridPositions = {
            vector4(253.75, 218.46, 106.29, 160.0),
            vector4(257.75, 222.46, 106.29, 160.0),
            vector4(249.75, 214.46, 106.29, 160.0),
            vector4(261.75, 226.46, 106.29, 160.0),
            vector4(245.75, 210.46, 106.29, 160.0),
            vector4(265.75, 230.46, 106.29, 160.0),
            vector4(241.75, 206.46, 106.29, 160.0),
            vector4(269.75, 234.46, 106.29, 160.0),
            vector4(237.75, 202.46, 106.29, 160.0),
            vector4(273.75, 238.46, 106.29, 160.0),
            vector4(233.75, 198.46, 106.29, 160.0),
            vector4(277.75, 242.46, 106.29, 160.0),
        }
    },
    ["docks_sprint"] = {
        name = "Sprint dos Docks",
        description = "Corrida intensa pelos docas de LS",
        laps = 3,
        category = "sprint",
        thumbnail = "docks",
        startPosition = vector4(779.39, -2950.12, 5.80, 90.0),
        checkpoints = {
            vector3(901.75, -2972.78, 5.80),
            vector3(1035.28, -3008.99, 5.80),
            vector3(1158.64, -2974.52, 5.80),
            vector3(1216.39, -2879.60, 5.80),
            vector3(1178.84, -2738.35, 5.80),
            vector3(1022.31, -2696.20, 5.80),
            vector3(876.43, -2760.44, 5.80),
            vector3(779.39, -2850.12, 5.80),
            vector3(779.39, -2950.12, 5.80),
        },
        gridPositions = {
            vector4(779.39, -2950.12, 5.80, 90.0),
            vector4(779.39, -2954.12, 5.80, 90.0),
            vector4(779.39, -2946.12, 5.80, 90.0),
            vector4(779.39, -2958.12, 5.80, 90.0),
            vector4(779.39, -2942.12, 5.80, 90.0),
            vector4(779.39, -2962.12, 5.80, 90.0),
            vector4(779.39, -2938.12, 5.80, 90.0),
            vector4(779.39, -2966.12, 5.80, 90.0),
            vector4(779.39, -2934.12, 5.80, 90.0),
            vector4(779.39, -2970.12, 5.80, 90.0),
            vector4(779.39, -2930.12, 5.80, 90.0),
            vector4(779.39, -2974.12, 5.80, 90.0),
        }
    },
    ["highway_blitz"] = {
        name = "Highway Blitz",
        description = "Alta velocidade na rodovia principal",
        laps = 1,
        category = "highway",
        thumbnail = "highway",
        startPosition = vector4(2566.70, 4659.43, 34.08, 315.0),
        checkpoints = {
            vector3(2413.10, 4835.93, 41.47),
            vector3(2186.47, 4882.62, 41.14),
            vector3(1936.69, 4909.53, 48.79),
            vector3(1686.17, 4880.67, 42.06),
            vector3(1427.71, 4756.04, 42.96),
            vector3(1229.37, 4601.36, 37.24),
            vector3(1047.32, 4479.22, 33.95),
            vector3(839.79, 4379.44, 33.22),
        },
        gridPositions = {
            vector4(2566.70, 4659.43, 34.08, 315.0),
            vector4(2570.70, 4655.43, 34.08, 315.0),
            vector4(2562.70, 4663.43, 34.08, 315.0),
            vector4(2574.70, 4651.43, 34.08, 315.0),
            vector4(2558.70, 4667.43, 34.08, 315.0),
            vector4(2578.70, 4647.43, 34.08, 315.0),
            vector4(2554.70, 4671.43, 34.08, 315.0),
            vector4(2582.70, 4643.43, 34.08, 315.0),
            vector4(2550.70, 4675.43, 34.08, 315.0),
            vector4(2586.70, 4639.43, 34.08, 315.0),
            vector4(2546.70, 4679.43, 34.08, 315.0),
            vector4(2590.70, 4635.43, 34.08, 315.0),
        }
    },
    ["city_circuit"] = {
        name = "Circuito Urbano",
        description = "Corrida pelas ruas do centro de Los Santos",
        laps = 2,
        category = "street",
        thumbnail = "city",
        startPosition = vector4(-73.98, -818.63, 36.02, 340.0),
        checkpoints = {
            vector3(-104.22, -689.41, 33.93),
            vector3(-227.14, -589.53, 33.56),
            vector3(-380.09, -524.16, 31.85),
            vector3(-547.39, -569.88, 28.17),
            vector3(-624.09, -711.44, 30.21),
            vector3(-558.92, -867.70, 25.52),
            vector3(-411.70, -935.36, 30.73),
            vector3(-244.79, -1011.78, 29.25),
            vector3(-119.56, -939.72, 28.83),
            vector3(-73.98, -818.63, 36.02),
        },
        gridPositions = {
            vector4(-73.98, -818.63, 36.02, 340.0),
            vector4(-77.98, -818.63, 36.02, 340.0),
            vector4(-69.98, -818.63, 36.02, 340.0),
            vector4(-81.98, -818.63, 36.02, 340.0),
            vector4(-65.98, -818.63, 36.02, 340.0),
            vector4(-85.98, -818.63, 36.02, 340.0),
            vector4(-61.98, -818.63, 36.02, 340.0),
            vector4(-89.98, -818.63, 36.02, 340.0),
            vector4(-57.98, -818.63, 36.02, 340.0),
            vector4(-93.98, -818.63, 36.02, 340.0),
            vector4(-53.98, -818.63, 36.02, 340.0),
            vector4(-97.98, -818.63, 36.02, 340.0),
        }
    },
}

--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- CATEGORIAS
--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
cfg.categories = {
    ["street"]  = { name = "Rua", icon = "road", color = "#e74c3c" },
    ["offroad"] = { name = "Off-Road", icon = "mountain", color = "#e67e22" },
    ["sprint"]  = { name = "Sprint", icon = "bolt", color = "#3498db" },
    ["highway"] = { name = "Rodovia", icon = "route", color = "#2ecc71" },
}

return cfg
