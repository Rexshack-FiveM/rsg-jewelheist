-- The Vangelico store, from the game's own script jewelry_heist.c. The interior (V_JEWEL2) is part of the base game.
Vangelico = {
    centre = vector3(-625.17, -232.84, 38.0),
    inside = { a = vector3(-617.0469, -227.0004, 35.4), b = vector3(-631.6362, -237.8731, 42.1), width = 17.25 }, -- the shop floor
    front = vector3(-633.0, -239.0, 38.1),
    doors = { { model = 'p_jewel_door_r1', pos = vector3(-630.39, -238.51, 38.96) }, { model = 'p_jewel_door_l', pos = vector3(-632.05, -236.19, 38.96) } },
    vent = vector3(-622.4311, -233.6549, 58.4126), -- the air vent on the roof
    roof = 50.0,                                   -- anything above this is on the roof; the shop floor is at 37
    fog = vector3(-622.0, -231.0, 38.0),
    -- The way up, from the building site south-east of the store.
    climb = { vector3(-583.6948, -283.4582, 34.2523), vector3(-596.4763, -284.1328, 40.6868), vector3(-596.0881, -293.9532, 40.6868),
        vector3(-596.8112, -294.6171, 47.0676), vector3(-616.3251, -239.7347, 54.6582), vector3(-625.7886, -216.2038, 58.1056) },
    -- Meeting points in the storm drain, where the crew of the story comes out.
    buyers = { vector3(722.6227, -441.2054, 16.2914), vector3(743.0473, -463.6686, 16.4246), vector3(745.7171, -427.7663, 18.2352) },
}

-- The people in the store. looks: { component, drawable, texture }. asleep and down: animations in missheist_jewel.
Vangelico.guard = { model = 'u_m_m_jewelsec_01', pos = vector4(-629.0375, -232.8257, 37.208, 103.25), idle = 'WORLD_HUMAN_GUARD_STAND', asleep = 'gassed_npc_guard', down = '2b_guard_onfloor_loop' }
Vangelico.staff = {
    { model = 'a_f_y_business_02', pos = vector4(-622.0082, -230.5164, 37.208, 57.44), idle = 'WORLD_HUMAN_STAND_IMPATIENT', asleep = 'gassed_npc_assistant', down = 'JH_2B_EndLoop_Male2',
        looks = { { 0, 1, 0 }, { 2, 0, 0 }, { 3, 0, 0 }, { 4, 1, 0 }, { 8, 0, 0 } } },
    { model = 'ig_jewelass', pos = vector4(-625.4323, -235.8507, 37.208, 41.51), idle = 'WORLD_HUMAN_STAND_IMPATIENT', asleep = 'gassed_npc_customer1', down = 'JH_2B_EndLoop_female1' },
    { model = 'a_m_y_bevhills_01', pos = vector4(-626.0464, -236.6019, 37.208, 18.8), idle = 'WORLD_HUMAN_WINDOW_SHOP_BROWSE', asleep = 'gassed_npc_customer2', down = 'JH_2B_EndLoop_female2', shift = -0.85,
        looks = { { 0, 0, 0 }, { 2, 0, 0 }, { 3, 1, 0 }, { 4, 1, 0 }, { 8, 0, 0 } } },
    { model = 'a_m_y_bevhills_01', pos = vector4(-623.9794, -232.241, 37.208, 6.11), idle = 'WORLD_HUMAN_WINDOW_SHOP_BROWSE', asleep = 'gassed_npc_customer3', down = 'JH_2B_EndLoop_Male3',
        looks = { { 0, 1, 0 }, { 2, 1, 0 }, { 3, 0, 5 }, { 4, 1, 2 }, { 8, 0, 0 } } },
    { model = 'a_m_y_bevhills_01', pos = vector4(-623.5299, -234.9338, 37.208, 337.51), idle = 'WORLD_HUMAN_WINDOW_SHOP_BROWSE', asleep = 'gassed_npc_customer4', down = 'JH_2B_EndLoop_Male1' },
}
-- Where those animations are played from.
Vangelico.asleepAt = { pos = vector3(-631.96, -236.34, 38.21), turn = 125.98 }
Vangelico.downAt = { pos = vector3(-625.444, -234.01, 37.72), turn = 36.0 }

-- The four kinds of case. All numbers are parts of the animation, 0 to 1. broken: where it starts when the glass is already gone;
-- smash: the glass breaks; grab and stow: the jewels are in the hand from and until.
Vangelico.kinds = {
    { glass = 'DES_Jewel_Cab', anim = 'smash_case_necklace', prop = 'prop_jewel_04a', broken = 0.49, smash = 0.2, grab = 0.4, stow = 0.71 },
    { glass = 'DES_Jewel_Cab2', anim = 'smash_case_e', prop = 'prop_jewel_04b', broken = 0.319, smash = 0.143, grab = 0.625, stow = 0.786 },
    { glass = 'DES_Jewel_Cab3', anim = 'smash_case_tray_a', prop = 'prop_jewel_02a', broken = 0.269, smash = 0.168, grab = 0.483, stow = 0.753 },
    { glass = 'DES_Jewel_Cab4', anim = 'smash_case_tray_b', prop = 'prop_j_neck_disp_02', broken = 0.25, smash = 0.041, grab = 0.415, stow = 0.738 },
}
-- pos: the glass. stand: where the animation is played, and its heading. value: dollars in the story.
Vangelico.cases = {
    { pos = vector3(-627.735, -234.439, 37.875), stand = vector4(-628.187, -233.538, 37.0946, -144.0), value = 99750, kind = 1 },
    { pos = vector3(-626.716, -233.685, 37.8583), stand = vector4(-627.136, -232.775, 37.0946, -144.0), value = 159600, kind = 1 },
    { pos = vector3(-627.35, -234.947, 37.8531), stand = vector4(-626.62, -235.725, 37.0946, 36.0), value = 104737, kind = 3 },
    { pos = vector3(-626.298, -234.193, 37.8492), stand = vector4(-625.57, -234.962, 37.0946, 36.0), value = 154613, kind = 4 },
    { pos = vector3(-626.399, -239.132, 37.8616), stand = vector4(-626.894, -238.2, 37.0856, -144.0), value = 39900, kind = 2 },
    { pos = vector3(-625.376, -238.358, 37.8687), stand = vector4(-625.867, -237.458, 37.0946, -144.0), value = 59850, kind = 3 },
    { pos = vector3(-625.517, -227.421, 37.86), stand = vector4(-624.738, -228.2, 37.0946, 36.0), value = 219450, kind = 3 },
    { pos = vector3(-624.467, -226.653, 37.861), stand = vector4(-623.688, -227.437, 37.0946, 36.0), value = 299250, kind = 4 },
    { pos = vector3(-623.8118, -228.6336, 37.8522), stand = vector4(-624.293, -227.831, 37.0946, -143.511), value = 305235, kind = 2 },
    { pos = vector3(-624.1267, -230.7476, 37.8618), stand = vector4(-624.939, -231.247, 37.0946, -54.13), value = 448793, kind = 4 },
    { pos = vector3(-621.7181, -228.9636, 37.8425), stand = vector4(-620.864, -228.481, 37.0946, 126.925), value = 546125, kind = 3 },
    { pos = vector3(-622.7541, -232.614, 37.8638), stand = vector4(-623.3596, -233.2296, 37.0946, -52.984), value = 498750, kind = 1 },
    { pos = vector3(-620.3262, -230.829, 37.8578), stand = vector4(-619.408, -230.1969, 37.0946, 126.352), value = 685775, kind = 1 },
    { pos = vector3(-620.6465, -232.9308, 37.8407), stand = vector4(-620.184, -233.729, 37.0946, 36.398), value = 118450, kind = 4 },
    { pos = vector3(-619.978, -234.93, 37.8537), stand = vector4(-620.44, -234.084, 37.0946, -144.0), value = 449375, kind = 1 },
    { pos = vector3(-618.937, -234.16, 37.8425), stand = vector4(-619.39, -233.32, 37.0946, -144.0), value = 59250, kind = 3 },
    { pos = vector3(-620.163, -226.212, 37.8266), stand = vector4(-620.797, -226.79, 37.0946, -54.0), value = 59350, kind = 1 },
    { pos = vector3(-619.384, -227.259, 37.8342), stand = vector4(-620.055, -227.817, 37.0856, -54.0), value = 99250, kind = 2 },
    { pos = vector3(-618.019, -229.115, 37.8302), stand = vector4(-618.679, -229.704, 37.0946, -54.0), value = 99250, kind = 3 },
    { pos = vector3(-617.249, -230.156, 37.8201), stand = vector4(-617.937, -230.731, 37.0856, -54.0), value = 439400, kind = 2 },
}
