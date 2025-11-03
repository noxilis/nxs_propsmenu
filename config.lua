CONFIG = {}

-- Distance de placement
CONFIG.PREVIEW_DISTANCE = 1.5

-- Rotation et hauteur
CONFIG.HEADING_STEP = 15
CONFIG.Z_STEP = 0.1
CONFIG.MAX_Z = 5.0
CONFIG.MIN_Z = -1.0

-- Jobs autorisés
CONFIG.ALLOWED_JOBS = {
    "police",
    "saspn",
    "garage_octacyp",
    "garage_lscustom"
}

-- Liste des props
CONFIG.PROPS = {
    {label = "Barrière", model = "ba_prop_battle_barrier_02a", isBarrier = true, navmeshSize = {1.5, 0.5, 1.0}},
    {label = "Cône de signalisation", model = "prop_roadcone02a", isBarrier = false},
    --{label = "Cône lumineux bleu", model = "bzzz_police_props_cone_blue_anim", isBarrier = false},
    --{label = "Cône lumineux rouge", model = "bzzz_police_props_cone_red_anim", isBarrier = false},
    --{label = "barriere police (route fermer)", model = "bzzz_police_props_roadclosed_a", isBarrier = true, navmeshSize = {1.5, 0.5, 1.0} }
}
