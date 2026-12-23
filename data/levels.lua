-- Built-in example levels. Add new entries here to expose them in the menu.
-- Each entry: { id = file_key, name = menu_label, data = level data in Setup:toData() shape }.
return {
    {
            id = "zoo_features",
            name = "Zoo · Feature Tour",
            data = {
                playerSpawn = {
                    archetype = "walk_jump_ranged",
                    tx = 7,
                    ty = 19,
                    stats = {
                        maxHp = 220,
                        moveSpeed = 270,
                        damage = 22,
                        cooldown = 0.42
                    }
                },
                enemySpawns = {
                    { archetype = "walk_melee", tx = 20, ty = 19, stats = { maxHp = 85, moveSpeed = 165, damage = 17, cooldown = 0.68 } },
                    { archetype = "walk_ranged", tx = 36, ty = 14, stats = { maxHp = 70, moveSpeed = 165, damage = 10, cooldown = 0.95 } },
                    { archetype = "jump_melee", tx = 19, ty = 19, stats = { maxHp = 70, moveSpeed = 190, damage = 17, cooldown = 0.68 } },
                    { archetype = "jump_ranged", tx = 46, ty = 8, stats = { maxHp = 62, moveSpeed = 190, damage = 10, cooldown = 0.95 } },
                    { archetype = "walk_jump_melee", tx = 57, ty = 19, stats = { maxHp = 80, moveSpeed = 195, damage = 17, cooldown = 0.68 } },
                    { archetype = "walk_jump_ranged", tx = 56, ty = 11, stats = { maxHp = 65, moveSpeed = 195, damage = 10, cooldown = 0.95 } },
                    { archetype = "fly_melee", tx = 33, ty = 5, stats = { maxHp = 60, moveSpeed = 180, damage = 16, cooldown = 0.7 } },
                    { archetype = "fly_ranged", tx = 60, ty = 6, stats = { maxHp = 55, moveSpeed = 180, damage = 9, cooldown = 0.98 } }
                },
                tileLayout = { "################################################################", "#............#...............#...................#.............#", "#............#...............#...................#.............#", "#............#...............#...................#.............#", "#............#...............#...................#.............#", "#............#...............#...................#.............#", "#............#...............#...................#.............#", "#............#...............#...................#.............#", "#............#...............#.............====..#.............#", "#............#............---#...................#.........--..#", "#......======#...............#...................#.............#", "#............#...............#..======...........#.....--......#", "#............#...............#...................#.--..........#", "#............#...........====#.........---.......#.............#", "#......======#...............#..-----............#.........--..#", "#............#...............#....|..............#.....--......#", "#..............................|..|............................#", "#..............................|..|............................#", "#........^_~...................|..|............................#", "################################################################" },
                platforms = {
                    { kind = "swing", pivotX = 1264, pivotY = 48, length = 152, maxAngle = 0.5, omega = 1.8, phase = 0, w = 68, h = 12, oneWay = true },
                    { kind = "glide", x1 = 1328, y1 = 368, x2 = 1488, y2 = 368, w = 72, h = 12, period = 4.4, phase = 0, oneWay = true },
                    { kind = "glide", x1 = 1680, y1 = 528, x2 = 1680, y2 = 304, w = 52, h = 12, period = 4.2, phase = 0.2, oneWay = true }
                },
                hazards = {
                    { kind = "gate", x = 432, y = 560, w = 32, h = 96, channel = "A" },
                    { kind = "lever", x = 368, y = 590, w = 28, h = 36, channel = "A" },
                    { kind = "echo_sensor", x = 1392, y = 240, w = 28, h = 28, channel = "B" },
                    { kind = "gate", x = 1584, y = 560, w = 32, h = 96, channel = "B" },
                    { kind = "bounce", x = 1424, y = 600, w = 96, h = 16, angle = 270, strength = 900, channel = "B", redirectAngle = 0 },
                    { kind = "gate", x = 944, y = 560, w = 32, h = 96, channel = "C" },
                    { kind = "lever", x = 880, y = 590, w = 28, h = 36, channel = "C" },
                    { kind = "plate", x = 816, y = 602, w = 64, h = 12, channel = "C" },
                    { kind = "bounce", x = 528, y = 600, w = 96, h = 16, angle = 270, strength = 900, channel = "C", redirectAngle = 180 },
                    { kind = "attack_switch", x = 1264, y = 496, w = 28, h = 28, channel = "D" },
                    { kind = "spike", x = 1744, y = 600, w = 64, h = 16, damage = 15, channel = "D" },
                    { kind = "bounce", x = 1840, y = 600, w = 96, h = 16, angle = 270, strength = 900, channel = "D", redirectAngle = 180 },
                    { kind = "water", x = 704, y = 560, w = 112, h = 96, buoyancy = 700 },
                    { kind = "spike", x = 1936, y = 600, w = 48, h = 16, damage = 15, channel = "" }
                },
                decor = {
                    { kind = "hill", layer = "background", x = 140, y = 560, scale = 1.8, flip = false },
                    { kind = "hill", layer = "background", x = 900, y = 590, scale = 2.2, flip = false },
                    { kind = "hill", layer = "background", x = 1700, y = 600, scale = 2, flip = false },
                    { kind = "star", layer = "background", x = 360, y = 80, scale = 0.7, flip = false },
                    { kind = "star", layer = "background", x = 1200, y = 60, scale = 0.8, flip = false },
                    { kind = "star", layer = "background", x = 1850, y = 100, scale = 0.7, flip = false },
                    { kind = "tree", layer = "midground", x = 90, y = 570, scale = 1, flip = false },
                    { kind = "tree", layer = "midground", x = 1540, y = 600, scale = 1.1, flip = false },
                    { kind = "tree", layer = "foreground", x = 60, y = 680, scale = 1.3, flip = false }
                },
                objective = {
                    enabled = true,
                    carrierIndex = 1,
                    doghouse = {
                        tx = 4,
                        ty = 19
                    }
                }
            }
        },

    {
            id = "zoo_traversal",
            name = "Zoo · Traversal Gym",
            data = {
                playerSpawn = {
                    archetype = "walk_jump_ranged",
                    tx = 6,
                    ty = 19,
                    stats = {
                        maxHp = 220,
                        moveSpeed = 270,
                        damage = 22,
                        cooldown = 0.42
                    }
                },
                enemySpawns = {
                    { archetype = "walk_jump_melee", tx = 49, ty = 19, stats = { maxHp = 80, moveSpeed = 195, damage = 14, cooldown = 0.68 } },
                    { archetype = "jump_melee", tx = 14, ty = 19, stats = { maxHp = 70, moveSpeed = 190, damage = 14, cooldown = 0.68 } },
                    { archetype = "jump_ranged", tx = 16, ty = 12, stats = { maxHp = 62, moveSpeed = 190, damage = 8, cooldown = 0.95 } },
                    { archetype = "walk_jump_ranged", tx = 41, ty = 10, stats = { maxHp = 65, moveSpeed = 195, damage = 8, cooldown = 0.95 } },
                    { archetype = "walk_melee", tx = 36, ty = 19, stats = { maxHp = 85, moveSpeed = 165, damage = 14, cooldown = 0.68 } },
                    { archetype = "fly_melee", tx = 23, ty = 5, stats = { maxHp = 60, moveSpeed = 180, damage = 13, cooldown = 0.7 } },
                    { archetype = "fly_ranged", tx = 47, ty = 6, stats = { maxHp = 55, moveSpeed = 180, damage = 7, cooldown = 0.98 } }
                },
                tileLayout = { "########################################################", "#......................................................#", "#......................................................#", "#......................................................#", "#......................................................#", "#......................................................#", "#......................................................#", "#................................------................#", "#.............................................======...#", "#.......................====...........................#", "#.......................#..#.........=======...........#", "#.......................#..#....................--.....#", "#............=====......#..#...........................#", "#.......................#..#.................=======...#", "#....................|..#..#.=======...................#", "#..........-----.....|..#..#...........................#", "#.................|..|.............................--..#", "#.................|..|.................................#", "#.......^_~#......|..|.................................#", "########################################################" },
                platforms = {
                    { kind = "swing", pivotX = 528, pivotY = 48, length = 150, maxAngle = 0.55, omega = 1.9, phase = 0, w = 68, h = 12, oneWay = true },
                    { kind = "swing", pivotX = 848, pivotY = 48, length = 170, maxAngle = 0.45, omega = 1.7, phase = 1.2, w = 68, h = 12, oneWay = true },
                    { kind = "glide", x1 = 912, y1 = 400, x2 = 1168, y2 = 400, w = 72, h = 12, period = 4.8, phase = 0, oneWay = true },
                    { kind = "glide", x1 = 1264, y1 = 528, x2 = 1264, y2 = 240, w = 56, h = 12, period = 4.2, phase = 0.3, oneWay = true },
                    { kind = "glide", x1 = 1392, y1 = 368, x2 = 1616, y2 = 368, w = 72, h = 12, period = 4.4, phase = 0.5, oneWay = true }
                },
                hazards = {
                    { kind = "water", x = 448, y = 552, w = 128, h = 112, buoyancy = 700 },
                    { kind = "bounce", x = 1040, y = 600, w = 96, h = 16, angle = 270, strength = 1050, channel = "", redirectAngle = 270 },
                    { kind = "lever", x = 144, y = 590, w = 28, h = 36, channel = "A" },
                    { kind = "bounce", x = 1328, y = 600, w = 96, h = 16, angle = 270, strength = 850, channel = "A", redirectAngle = 0 },
                    { kind = "spike", x = 1456, y = 600, w = 64, h = 16, damage = 15, channel = "A" },
                    { kind = "echo_sensor", x = 976, y = 368, w = 28, h = 28, channel = "B" },
                    { kind = "bounce", x = 944, y = 600, w = 96, h = 16, angle = 270, strength = 950, channel = "B", redirectAngle = 180 }
                },
                decor = {
                    { kind = "hill", layer = "background", x = 120, y = 560, scale = 1.7, flip = false },
                    { kind = "hill", layer = "background", x = 820, y = 600, scale = 2.3, flip = false },
                    { kind = "hill", layer = "background", x = 1500, y = 590, scale = 1.9, flip = false },
                    { kind = "star", layer = "background", x = 420, y = 70, scale = 0.7, flip = false },
                    { kind = "star", layer = "background", x = 1100, y = 90, scale = 0.8, flip = false },
                    { kind = "tree", layer = "midground", x = 80, y = 600, scale = 1, flip = false },
                    { kind = "tree", layer = "midground", x = 1720, y = 590, scale = 1.1, flip = false }
                },
                objective = {
                    enabled = true,
                    carrierIndex = 1,
                    doghouse = {
                        tx = 3,
                        ty = 19
                    }
                }
            }
        },

    {
            id = "zoo_devices",
            name = "Zoo · Contraption Lab",
            data = {
                playerSpawn = {
                    archetype = "walk_jump_ranged",
                    tx = 7,
                    ty = 19,
                    stats = {
                        maxHp = 220,
                        moveSpeed = 270,
                        damage = 22,
                        cooldown = 0.42
                    }
                },
                enemySpawns = {
                    { archetype = "walk_ranged", tx = 14, ty = 19, stats = { maxHp = 70, moveSpeed = 165, damage = 10, cooldown = 0.95 } },
                    { archetype = "walk_jump_melee", tx = 29, ty = 14, stats = { maxHp = 80, moveSpeed = 195, damage = 17, cooldown = 0.68 } },
                    { archetype = "jump_ranged", tx = 43, ty = 14, stats = { maxHp = 62, moveSpeed = 190, damage = 10, cooldown = 0.95 } },
                    { archetype = "walk_jump_ranged", tx = 54, ty = 13, stats = { maxHp = 65, moveSpeed = 195, damage = 10, cooldown = 0.95 } },
                    { archetype = "fly_melee", tx = 33, ty = 6, stats = { maxHp = 60, moveSpeed = 180, damage = 16, cooldown = 0.7 } },
                    { archetype = "fly_ranged", tx = 47, ty = 5, stats = { maxHp = 55, moveSpeed = 180, damage = 9, cooldown = 0.98 } }
                },
                tileLayout = { "################################################################", "#..................#.................#...........#.......#.....#", "#..................#.................#...........#.......#.....#", "#..................#.................#...........#.......#.....#", "#..................#.................#...........#.......#.....#", "#..................#.................#...........#.......#.....#", "#..................#.................#...........#.......#.....#", "#..................#.................#...........#.......#.....#", "#..................#.................#...........#.......#.....#", "#..................#.................#...........#.......#.....#", "#..................#.................#...........#.......#.....#", "#..................#.................#...........#.......#.....#", "#..................#.................#...........#.......#.....#", "#..................#.................#...........#..===..#.....#", "#.....====.........#......=====......#...----....#.......#..--.#", "#..................#.................#...........#.......#.....#", "#..............................................................#", "#..............................................................#", "#..............................................................#", "################################################################" },
                platforms = {
                    { kind = "glide", x1 = 944, y1 = 368, x2 = 1136, y2 = 368, w = 64, h = 12, period = 4.6, phase = 0, oneWay = true },
                    { kind = "swing", pivotX = 1456, pivotY = 48, length = 150, maxAngle = 0.45, omega = 1.8, phase = 0.8, w = 68, h = 12, oneWay = true }
                },
                hazards = {
                    { kind = "gate", x = 624, y = 560, w = 32, h = 96, channel = "A" },
                    { kind = "lever", x = 144, y = 590, w = 28, h = 36, channel = "A" },
                    { kind = "bounce", x = 336, y = 600, w = 96, h = 16, angle = 270, strength = 900, channel = "A", redirectAngle = 0 },
                    { kind = "spike", x = 464, y = 600, w = 64, h = 16, damage = 15, channel = "A" },
                    { kind = "gate", x = 1200, y = 560, w = 32, h = 96, channel = "B" },
                    { kind = "lever", x = 720, y = 590, w = 28, h = 36, channel = "B" },
                    { kind = "plate", x = 976, y = 602, w = 64, h = 12, channel = "B" },
                    { kind = "bounce", x = 848, y = 600, w = 96, h = 16, angle = 270, strength = 900, channel = "B", redirectAngle = 0 },
                    { kind = "echo_sensor", x = 1360, y = 400, w = 28, h = 28, channel = "C" },
                    { kind = "gate", x = 1584, y = 560, w = 32, h = 96, channel = "C" },
                    { kind = "bounce", x = 1392, y = 600, w = 96, h = 16, angle = 270, strength = 900, channel = "C", redirectAngle = 180 },
                    { kind = "spike", x = 1488, y = 600, w = 64, h = 16, damage = 15, channel = "C" },
                    { kind = "attack_switch", x = 1424, y = 528, w = 28, h = 28, channel = "D" },
                    { kind = "gate", x = 1840, y = 560, w = 32, h = 96, channel = "D" },
                    { kind = "bounce", x = 1936, y = 600, w = 96, h = 16, angle = 270, strength = 900, channel = "D", redirectAngle = 180 },
                    { kind = "spike", x = 1776, y = 600, w = 48, h = 16, damage = 15, channel = "D" }
                },
                decor = {
                    { kind = "hill", layer = "background", x = 160, y = 570, scale = 1.7, flip = false },
                    { kind = "hill", layer = "background", x = 950, y = 610, scale = 2.1, flip = false },
                    { kind = "hill", layer = "background", x = 1780, y = 600, scale = 1.8, flip = false },
                    { kind = "star", layer = "background", x = 500, y = 70, scale = 0.7, flip = false },
                    { kind = "star", layer = "background", x = 1300, y = 90, scale = 0.8, flip = false },
                    { kind = "tree", layer = "midground", x = 70, y = 590, scale = 1, flip = false },
                    { kind = "tree", layer = "midground", x = 1900, y = 600, scale = 1, flip = false }
                },
                objective = {
                    enabled = true,
                    carrierIndex = 1,
                    doghouse = {
                        tx = 3,
                        ty = 19
                    }
                }
            }
        },

    {
            id = "puzzle_echo_funnel",
            name = "Puzzle · Echo Funnel",
            data = {
                playerSpawn = {
                    archetype = "walk_jump_ranged",
                    tx = 7,
                    ty = 17,
                    stats = {
                        maxHp = 220,
                        moveSpeed = 270,
                        damage = 22,
                        cooldown = 0.42
                    }
                },
                enemySpawns = {
                    { archetype = "walk_jump_melee", tx = 25, ty = 17, stats = { maxHp = 80, moveSpeed = 195, damage = 17, cooldown = 0.68 } },
                    { archetype = "walk_ranged", tx = 12, ty = 17, stats = { maxHp = 70, moveSpeed = 165, damage = 10, cooldown = 0.95 } },
                    { archetype = "fly_melee", tx = 21, ty = 5, stats = { maxHp = 60, moveSpeed = 180, damage = 16, cooldown = 0.7 } }
                },
                tileLayout = { "################################################", "#............................#.................#", "#............................#.................#", "#............................#.................#", "#............................#.................#", "#............................#.................#", "#............................#.................#", "#............................#.................#", "#........................----#.................#", "#............................#.................#", "#........=======.............#.................#", "#............................#.................#", "#..................======....#.................#", "#............................###################", "#..............................................#", "#..............................................#", "#..............................................#", "################################################" },
                platforms = {
                    { kind = "swing", pivotX = 432, pivotY = 48, length = 145, maxAngle = 0.45, omega = 1.8, phase = 0, w = 68, h = 12, oneWay = true },
                    { kind = "glide", x1 = 560, y1 = 208, x2 = 816, y2 = 208, w = 68, h = 12, period = 4, phase = 0, oneWay = true }
                },
                hazards = {
                    { kind = "echo_sensor", x = 688, y = 464, w = 28, h = 28, channel = "A" },
                    { kind = "gate", x = 944, y = 496, w = 32, h = 96, channel = "A" },
                    { kind = "spike", x = 1264, y = 536, w = 128, h = 16, damage = 25, channel = "A" },
                    { kind = "lever", x = 272, y = 526, w = 28, h = 36, channel = "B" },
                    { kind = "bounce", x = 496, y = 536, w = 96, h = 16, angle = 270, strength = 1000, channel = "B", redirectAngle = 0 },
                    { kind = "water", x = 80, y = 500, w = 80, h = 88, buoyancy = 700 }
                },
                decor = {
                    { kind = "hill", layer = "background", x = 120, y = 520, scale = 1.6, flip = false },
                    { kind = "hill", layer = "background", x = 980, y = 550, scale = 2, flip = false },
                    { kind = "star", layer = "background", x = 410, y = 70, scale = 0.7, flip = false },
                    { kind = "star", layer = "background", x = 1200, y = 80, scale = 0.8, flip = false },
                    { kind = "tree", layer = "midground", x = 60, y = 530, scale = 0.9, flip = false },
                    { kind = "tree", layer = "foreground", x = 1460, y = 600, scale = 1.2, flip = false }
                },
                objective = {
                    enabled = true,
                    carrierIndex = 1,
                    doghouse = {
                        tx = 5,
                        ty = 17
                    }
                }
            }
        },

    {
            id = "puzzle_bounce_lane",
            name = "Puzzle · Redirect Lane",
            data = {
                playerSpawn = {
                    archetype = "walk_jump_ranged",
                    tx = 6,
                    ty = 17,
                    stats = {
                        maxHp = 220,
                        moveSpeed = 270,
                        damage = 22,
                        cooldown = 0.42
                    }
                },
                enemySpawns = {
                    { archetype = "walk_ranged", tx = 28, ty = 17, stats = { maxHp = 70, moveSpeed = 165, damage = 10, cooldown = 0.95 } },
                    { archetype = "walk_jump_melee", tx = 16, ty = 17, stats = { maxHp = 80, moveSpeed = 195, damage = 17, cooldown = 0.68 } },
                    { archetype = "jump_ranged", tx = 45, ty = 6, stats = { maxHp = 62, moveSpeed = 190, damage = 10, cooldown = 0.95 } },
                    { archetype = "fly_ranged", tx = 23, ty = 5, stats = { maxHp = 55, moveSpeed = 180, damage = 9, cooldown = 0.98 } }
                },
                tileLayout = { "##################################################", "#................................................#", "#................................................#", "#................................................#", "#................................................#", "#................................................#", "#.........................................=====..#", "#....................--------....................#", "#................................................#", "#................................................#", "#..........=======...............========........#", "#................................................#", "#................................................#", "#................................................#", "#...................|.....................|......#", "#...................|.....................|......#", "#...................|.....................|......#", "##################################################" },
                platforms = {
                    { kind = "swing", pivotX = 848, pivotY = 48, length = 145, maxAngle = 0.45, omega = 1.8, phase = 0.4, w = 68, h = 12, oneWay = true },
                    { kind = "glide", x1 = 976, y1 = 240, x2 = 1200, y2 = 240, w = 68, h = 12, period = 4.2, phase = 0, oneWay = true }
                },
                hazards = {
                    { kind = "plate", x = 976, y = 538, w = 72, h = 12, channel = "A" },
                    { kind = "bounce", x = 1136, y = 536, w = 96, h = 16, angle = 270, strength = 1050, channel = "A", redirectAngle = 0 },
                    { kind = "spike", x = 1296, y = 536, w = 96, h = 16, damage = 25, channel = "A" },
                    { kind = "lever", x = 208, y = 526, w = 28, h = 36, channel = "A" },
                    { kind = "echo_sensor", x = 528, y = 400, w = 28, h = 28, channel = "B" },
                    { kind = "bounce", x = 400, y = 536, w = 96, h = 16, angle = 270, strength = 900, channel = "B", redirectAngle = 180 }
                },
                decor = {
                    { kind = "hill", layer = "background", x = 130, y = 530, scale = 1.6, flip = false },
                    { kind = "hill", layer = "background", x = 900, y = 560, scale = 2, flip = false },
                    { kind = "star", layer = "background", x = 420, y = 70, scale = 0.7, flip = false },
                    { kind = "tree", layer = "midground", x = 70, y = 540, scale = 0.9, flip = false },
                    { kind = "tree", layer = "midground", x = 1480, y = 570, scale = 1, flip = false }
                },
                objective = {
                    enabled = true,
                    carrierIndex = 1,
                    doghouse = {
                        tx = 2,
                        ty = 17
                    }
                }
            }
        },

    {
            id = "puzzle_bone_vault",
            name = "Puzzle · Vault Breaker",
            data = {
                playerSpawn = {
                    archetype = "walk_jump_ranged",
                    tx = 14,
                    ty = 17,
                    stats = {
                        maxHp = 220,
                        moveSpeed = 270,
                        damage = 22,
                        cooldown = 0.42
                    }
                },
                enemySpawns = {
                    { archetype = "walk_melee", tx = 42, ty = 17, stats = { maxHp = 85, moveSpeed = 165, damage = 17, cooldown = 0.68 } },
                    { archetype = "walk_ranged", tx = 26, ty = 17, stats = { maxHp = 70, moveSpeed = 165, damage = 10, cooldown = 0.95 } },
                    { archetype = "fly_melee", tx = 40, ty = 7, stats = { maxHp = 60, moveSpeed = 180, damage = 16, cooldown = 0.7 } },
                    { archetype = "jump_melee", tx = 44, ty = 11, stats = { maxHp = 70, moveSpeed = 190, damage = 17, cooldown = 0.68 } }
                },
                tileLayout = { "##################################################", "#........#.......................#...............#", "#........#.......................#...............#", "#........#.......................#...............#", "#........#.......................#...............#", "#........#.......................#...............#", "#........#.......................#...............#", "#........#.......................#...............#", "#........#...........------......#...............#", "#........#.......................#...............#", "#........#.......................#...............#", "#........#....======.............#....======.....#", "#........#..................====.#...............#", "#........#.......................#...............#", "#................................................#", "#................................................#", "#................................................#", "##################################################" },
                platforms = {
                    { kind = "swing", pivotX = 592, pivotY = 48, length = 145, maxAngle = 0.45, omega = 1.8, phase = 0.2, w = 68, h = 12, oneWay = true },
                    { kind = "glide", x1 = 816, y1 = 304, x2 = 1040, y2 = 304, w = 68, h = 12, period = 4.4, phase = 0, oneWay = true }
                },
                hazards = {
                    { kind = "lever", x = 944, y = 526, w = 28, h = 36, channel = "A" },
                    { kind = "gate", x = 1072, y = 496, w = 32, h = 96, channel = "A" },
                    { kind = "spike", x = 1008, y = 536, w = 64, h = 16, damage = 20, channel = "A" },
                    { kind = "echo_sensor", x = 496, y = 400, w = 28, h = 28, channel = "B" },
                    { kind = "gate", x = 304, y = 496, w = 32, h = 96, channel = "B" },
                    { kind = "plate", x = 752, y = 538, w = 64, h = 12, channel = "C" },
                    { kind = "bounce", x = 848, y = 536, w = 96, h = 16, angle = 270, strength = 950, channel = "C", redirectAngle = 180 },
                    { kind = "spike", x = 688, y = 536, w = 64, h = 16, damage = 20, channel = "C" }
                },
                decor = {
                    { kind = "hill", layer = "background", x = 120, y = 520, scale = 1.7, flip = false },
                    { kind = "hill", layer = "background", x = 950, y = 550, scale = 2, flip = false },
                    { kind = "star", layer = "background", x = 420, y = 70, scale = 0.7, flip = false },
                    { kind = "star", layer = "background", x = 1300, y = 80, scale = 0.8, flip = false },
                    { kind = "tree", layer = "midground", x = 60, y = 530, scale = 0.9, flip = false },
                    { kind = "tree", layer = "midground", x = 1500, y = 560, scale = 1, flip = false }
                },
                objective = {
                    enabled = true,
                    carrierIndex = 1,
                    doghouse = {
                        tx = 3,
                        ty = 17
                    }
                }
            }
        },

    {
            id = "puzzle_lockstep",
            name = "Puzzle · Lockstep Vault",
            data = {
                playerSpawn = {
                    archetype = "walk_jump_ranged",
                    tx = 6,
                    ty = 19,
                    stats = {
                        maxHp = 220,
                        moveSpeed = 270,
                        damage = 22,
                        cooldown = 0.42
                    }
                },
                enemySpawns = {
                    { archetype = "walk_melee", tx = 52, ty = 19, stats = { maxHp = 70, moveSpeed = 150, damage = 12, cooldown = 0.78 } },
                    { archetype = "walk_ranged", tx = 58, ty = 19, stats = { maxHp = 60, moveSpeed = 140, damage = 8, cooldown = 1.1 } }
                },
                tileLayout = {
                    "################################################################",
                    "#..............................................................#",
                    "#..............................................................#",
                    "#..............................................................#",
                    "#..............................................................#",
                    "#..............................................................#",
                    "#..............................................................#",
                    "#..............................................................#",
                    "#..............................................................#",
                    "#..............................................................#",
                    "#..............................................................#",
                    "#..............................................................#",
                    "#..............................................................#",
                    "#..............................................................#",
                    "#..............................................................#",
                    "#..............................................................#",
                    "#..............................................................#",
                    "#..............................................................#",
                    "#..............................................................#",
                    "################################################################"
                },
                platforms = {},
                hazards = {
                    { kind = "gate", x = 320, y = 468, w = 32, h = 280, channel = "A", invert = true },
                    { kind = "lever", x = 460, y = 590, w = 28, h = 36, channel = "A" },
                    { kind = "gate", x = 600, y = 468, w = 32, h = 280, channel = "A" },
                    { kind = "gate", x = 820, y = 468, w = 32, h = 280, channel = "B", invert = true },
                    { kind = "lever", x = 960, y = 590, w = 28, h = 36, channel = "B" },
                    { kind = "gate", x = 1120, y = 468, w = 32, h = 280, channel = "B" },
                    { kind = "plate", x = 1250, y = 602, w = 72, h = 12, channel = "C", pulse = 5 },
                    { kind = "gate", x = 1420, y = 468, w = 32, h = 280, channel = "C" },
                    { kind = "plate", x = 1570, y = 602, w = 72, h = 12, channel = "C", pulse = 5 }
                },
                decor = {
                    { kind = "hill", layer = "background", x = 140, y = 560, scale = 1.7, flip = false },
                    { kind = "hill", layer = "background", x = 900, y = 600, scale = 2.2, flip = false },
                    { kind = "hill", layer = "background", x = 1750, y = 570, scale = 1.9, flip = false },
                    { kind = "star", layer = "background", x = 380, y = 80, scale = 0.7, flip = false },
                    { kind = "star", layer = "background", x = 1120, y = 64, scale = 0.8, flip = false },
                    { kind = "star", layer = "background", x = 1860, y = 96, scale = 0.7, flip = false },
                    { kind = "tree", layer = "midground", x = 84, y = 590, scale = 1, flip = false },
                    { kind = "tree", layer = "midground", x = 1960, y = 600, scale = 1.1, flip = false }
                },
                objective = {
                    enabled = true,
                    carrierIndex = 1,
                    doghouse = {
                        tx = 3,
                        ty = 19
                    }
                }
            }
        },

    {
            id = "traversal_canopy",
            name = "Traversal · Canopy Climb",
            data = {
                playerSpawn = {
                    archetype = "walk_jump_ranged",
                    tx = 8,
                    ty = 39,
                    stats = {
                        maxHp = 220,
                        moveSpeed = 270,
                        damage = 22,
                        cooldown = 0.42
                    }
                },
                enemySpawns = {
                    { archetype = "walk_melee", tx = 22, ty = 7, stats = { maxHp = 70, moveSpeed = 130, damage = 10, cooldown = 0.9 } },
                    { archetype = "walk_ranged", tx = 37, ty = 23, stats = { maxHp = 55, moveSpeed = 130, damage = 6, cooldown = 1.3 } },
                    { archetype = "fly_ranged", tx = 14, ty = 14, stats = { maxHp = 50, moveSpeed = 120, damage = 5, cooldown = 1.5 } }
                },
                tileLayout = {
                    "############################################",
                    "#..........................................#",
                    "#..........................................#",
                    "#..........................................#",
                    "#..........................................#",
                    "#..........................................#",
                    "#................#......#..................#",
                    "#................---------.................#",
                    "#..........................................#",
                    "#..........................................#",
                    "#..........................................#",
                    "#........................--------..........#",
                    "#..........................................#",
                    "#................................------....#",
                    "#..........................................#",
                    "#................--------..................#",
                    "#..........................................#",
                    "#..........................................#",
                    "#..........................................#",
                    "#........................--------..........#",
                    "#..........................................#",
                    "#..........................................#",
                    "#..........................................#",
                    "#................................--------..#",
                    "#..........................................#",
                    "#..........-----...........................#",
                    "#..........................................#",
                    "#........................--------..........#",
                    "#..........................................#",
                    "#..........................................#",
                    "#..........................................#",
                    "#................--------..................#",
                    "#..........................................#",
                    "#..................................-----...#",
                    "#..........................................#",
                    "#........................--------..........#",
                    "#..........................................#",
                    "#..........................................#",
                    "#..........................................#",
                    "############################################"
                },
                platforms = {},
                hazards = {},
                decor = {
                    { kind = "hill", layer = "background", x = 160, y = 1160, scale = 2.2, flip = false },
                    { kind = "hill", layer = "background", x = 900, y = 1200, scale = 2.6, flip = false },
                    { kind = "star", layer = "background", x = 380, y = 220, scale = 0.8, flip = false },
                    { kind = "star", layer = "background", x = 980, y = 360, scale = 0.7, flip = false },
                    { kind = "star", layer = "background", x = 620, y = 620, scale = 0.7, flip = false },
                    { kind = "star", layer = "background", x = 1080, y = 840, scale = 0.8, flip = false },
                    { kind = "tree", layer = "foreground", x = 80, y = 1260, scale = 1.5, flip = false }
                },
                objective = {
                    enabled = true,
                    carrierIndex = 1,
                    doghouse = {
                        tx = 4,
                        ty = 39
                    }
                }
            }
        },

    {
            id = "puzzle_echo_relay",
            name = "Puzzle · Echo Relay",
            data = {
                playerSpawn = {
                    archetype = "walk_jump_ranged",
                    tx = 6,
                    ty = 19,
                    stats = {
                        maxHp = 220,
                        moveSpeed = 270,
                        damage = 22,
                        cooldown = 0.42
                    }
                },
                enemySpawns = {
                    { archetype = "walk_melee", tx = 61, ty = 19, stats = { maxHp = 70, moveSpeed = 140, damage = 10, cooldown = 0.9 } },
                    { archetype = "walk_ranged", tx = 37, ty = 19, stats = { maxHp = 55, moveSpeed = 130, damage = 6, cooldown = 1.3 } }
                },
                tileLayout = {
                    "################################################################",
                    "#..............#.............#.............#...........#.......#",
                    "#..............#.............#.............#...........#.......#",
                    "#..............#.............#.............#...........#.......#",
                    "#..............#.............#.............#...........#.......#",
                    "#..............#.............#.............#...........#.......#",
                    "#..............#.............#.............#...........#.......#",
                    "#..............#.............#.............#...........#.......#",
                    "#..............#.............#.............#...........#.......#",
                    "#..............#.............#.............#...........#.......#",
                    "#..............#.............#.............#...........#.......#",
                    "#..............#.............#.............#...........#.......#",
                    "#..............#.............#.............#...........#.......#",
                    "#..............................................................#",
                    "#..............................................................#",
                    "#..............................................................#",
                    "#..............................................................#",
                    "#..............................................................#",
                    "#..............................................................#",
                    "################################################################"
                },
                platforms = {},
                hazards = {
                    { kind = "gate", x = 496, y = 512, w = 32, h = 192, channel = "A" },
                    { kind = "gate", x = 944, y = 512, w = 32, h = 192, channel = "B" },
                    { kind = "gate", x = 1392, y = 512, w = 32, h = 192, channel = "C" },
                    { kind = "gate", x = 1776, y = 512, w = 32, h = 192, channel = "D" },
                    { kind = "echo_sensor", x = 496, y = 408, w = 28, h = 28, channel = "A" },
                    { kind = "echo_sensor", x = 496, y = 376, w = 28, h = 28, channel = "B" },
                    { kind = "echo_sensor", x = 1392, y = 408, w = 28, h = 28, channel = "C", pulse = 8 },
                    { kind = "attack_switch", x = 1580, y = 320, w = 28, h = 28, channel = "D" }
                },
                decor = {
                    { kind = "hill", layer = "background", x = 160, y = 570, scale = 1.7, flip = false },
                    { kind = "hill", layer = "background", x = 950, y = 600, scale = 2.1, flip = false },
                    { kind = "hill", layer = "background", x = 1750, y = 570, scale = 1.8, flip = false },
                    { kind = "star", layer = "background", x = 440, y = 80, scale = 0.7, flip = false },
                    { kind = "star", layer = "background", x = 1180, y = 64, scale = 0.8, flip = false },
                    { kind = "star", layer = "background", x = 1860, y = 96, scale = 0.7, flip = false },
                    { kind = "tree", layer = "midground", x = 76, y = 590, scale = 1, flip = false },
                    { kind = "tree", layer = "midground", x = 1940, y = 600, scale = 1.1, flip = false }
                },
                objective = {
                    enabled = true,
                    carrierIndex = 1,
                    doghouse = {
                        tx = 3,
                        ty = 19
                    }
                }
            }
        },

    {
            id = "escape_lockdown",
            name = "Escape · Lockdown Lane",
            data = {
                playerSpawn = {
                    archetype = "walk_jump_ranged",
                    tx = 62,
                    ty = 19,
                    stats = {
                        maxHp = 220,
                        moveSpeed = 270,
                        damage = 22,
                        cooldown = 0.42
                    }
                },
                enemySpawns = {
                    { archetype = "walk_melee", tx = 66, ty = 19, stats = { maxHp = 60, moveSpeed = 130, damage = 8, cooldown = 1.1 } },
                    { archetype = "walk_ranged", tx = 39, ty = 19, stats = { maxHp = 50, moveSpeed = 110, damage = 5, cooldown = 1.6 } }
                },
                tileLayout = {
                    "####################################################################",
                    "#..................................................................#",
                    "#..................................................................#",
                    "#..................................................................#",
                    "#..................................................................#",
                    "#..................................................................#",
                    "#..................................................................#",
                    "#..................................................................#",
                    "#..................................................................#",
                    "#..................................................................#",
                    "#..................................................................#",
                    "#..................................................................#",
                    "#..................................................................#",
                    "#..................................................................#",
                    "#..................................................................#",
                    "#..................................................................#",
                    "#..................................................................#",
                    "#..................................................................#",
                    "#..................................................................#",
                    "####################################################################"
                },
                platforms = {},
                hazards = {
                    { kind = "gate", x = 200, y = 468, w = 32, h = 280, channel = "A" },
                    { kind = "lever", x = 340, y = 590, w = 28, h = 36, channel = "A" },
                    { kind = "gate", x = 480, y = 468, w = 32, h = 280, channel = "A", invert = true },
                    { kind = "gate", x = 640, y = 468, w = 32, h = 280, channel = "B" },
                    { kind = "lever", x = 780, y = 590, w = 28, h = 36, channel = "B" },
                    { kind = "gate", x = 920, y = 468, w = 32, h = 280, channel = "B", invert = true },
                    { kind = "gate", x = 1080, y = 468, w = 32, h = 280, channel = "C" },
                    { kind = "lever", x = 1220, y = 590, w = 28, h = 36, channel = "C" },
                    { kind = "gate", x = 1360, y = 468, w = 32, h = 280, channel = "C", invert = true },
                    { kind = "gate", x = 1520, y = 468, w = 32, h = 280, channel = "D" },
                    { kind = "lever", x = 1660, y = 590, w = 28, h = 36, channel = "D" },
                    { kind = "gate", x = 1800, y = 468, w = 32, h = 280, channel = "D", invert = true }
                },
                decor = {
                    { kind = "hill", layer = "background", x = 160, y = 560, scale = 1.7, flip = false },
                    { kind = "hill", layer = "background", x = 900, y = 600, scale = 2.2, flip = false },
                    { kind = "hill", layer = "background", x = 1750, y = 570, scale = 1.9, flip = false },
                    { kind = "star", layer = "background", x = 420, y = 80, scale = 0.7, flip = false },
                    { kind = "star", layer = "background", x = 1160, y = 64, scale = 0.8, flip = false },
                    { kind = "star", layer = "background", x = 1960, y = 96, scale = 0.7, flip = false },
                    { kind = "tree", layer = "midground", x = 76, y = 590, scale = 1, flip = false },
                    { kind = "tree", layer = "midground", x = 2080, y = 600, scale = 1.1, flip = false }
                },
                objective = {
                    enabled = true,
                    carrierIndex = 1,
                    startWithPlayer = true,
                    doghouse = {
                        tx = 4,
                        ty = 19
                    }
                }
            }
        },

    {
            id = "stealth_hush_hall",
            name = "Stealth · Hush Hall",
            data = {
                playerSpawn = {
                    archetype = "walk_jump_ranged",
                    tx = 6,
                    ty = 19,
                    stats = {
                        maxHp = 220,
                        moveSpeed = 270,
                        damage = 22,
                        cooldown = 0.42
                    }
                },
                enemySpawns = {
                    { archetype = "walk_melee", tx = 59, ty = 19, stats = { maxHp = 70, moveSpeed = 150, damage = 10, cooldown = 0.9 } },
                    { archetype = "walk_ranged", tx = 18, ty = 19,
                      stats = { maxHp = 55, moveSpeed = 120, damage = 5, cooldown = 1.5 },
                      patrol = { tx1 = 16, ty1 = 19, tx2 = 20, ty2 = 19, aggro = 130, aggroCooldown = 2.5, requiresLOS = true } },
                    { archetype = "walk_ranged", tx = 30, ty = 19,
                      stats = { maxHp = 55, moveSpeed = 120, damage = 5, cooldown = 1.5 },
                      patrol = { tx1 = 28, ty1 = 19, tx2 = 32, ty2 = 19, aggro = 130, aggroCooldown = 2.5, requiresLOS = true } },
                    { archetype = "walk_ranged", tx = 42, ty = 19,
                      stats = { maxHp = 55, moveSpeed = 120, damage = 5, cooldown = 1.5 },
                      patrol = { tx1 = 40, ty1 = 19, tx2 = 44, ty2 = 19, aggro = 130, aggroCooldown = 2.5, requiresLOS = true } },
                    { archetype = "walk_ranged", tx = 48, ty = 19,
                      stats = { maxHp = 55, moveSpeed = 120, damage = 5, cooldown = 1.5 },
                      patrol = { tx1 = 46, ty1 = 19, tx2 = 50, ty2 = 19, aggro = 130, aggroCooldown = 2.5, requiresLOS = true } }
                },
                tileLayout = {
                    "################################################################",
                    "#..............................................................#",
                    "#..............................................................#",
                    "#..............................................................#",
                    "#..............................................................#",
                    "#..............................................................#",
                    "#..............................................................#",
                    "#..............................................................#",
                    "#..............................................................#",
                    "#..............................................................#",
                    "#..............................................................#",
                    "#..........................=============.......................#",
                    "#..............................................................#",
                    "#..............................................................#",
                    "#..........=============...................=============.......#",
                    "#..............................................................#",
                    "#..............................................................#",
                    "#..............................................................#",
                    "#........|....|.....|.....|.....|.....|.....|.....|...|........#",
                    "################################################################"
                },
                platforms = {},
                hazards = {},
                decor = {
                    { kind = "hill", layer = "background", x = 140, y = 560, scale = 1.7, flip = false },
                    { kind = "hill", layer = "background", x = 940, y = 600, scale = 2.2, flip = false },
                    { kind = "hill", layer = "background", x = 1740, y = 570, scale = 1.9, flip = false },
                    { kind = "star", layer = "background", x = 380, y = 80, scale = 0.7, flip = false },
                    { kind = "star", layer = "background", x = 1120, y = 64, scale = 0.8, flip = false },
                    { kind = "star", layer = "background", x = 1860, y = 96, scale = 0.7, flip = false },
                    { kind = "tree", layer = "midground", x = 80, y = 590, scale = 1, flip = false },
                    { kind = "tree", layer = "midground", x = 1940, y = 600, scale = 1.1, flip = false }
                },
                objective = {
                    enabled = true,
                    carrierIndex = 1,
                    doghouse = {
                        tx = 3,
                        ty = 19
                    }
                }
            }
        },

    {
            id = "strategy_bait_and_weight",
            name = "Strategy · Bait and Weight",
            data = {
                playerSpawn = {
                    archetype = "walk_jump_ranged",
                    tx = 4,
                    ty = 13,
                    stats = {
                        maxHp = 220,
                        moveSpeed = 270,
                        damage = 22,
                        cooldown = 0.42
                    }
                },
                enemySpawns = {
                    { archetype = "walk_melee", tx = 16, ty = 13, guard = true, anchored = true, stats = { maxHp = 900, moveSpeed = 190, damage = 12, cooldown = 0.8 }, patrol = { tx1 = 16, ty1 = 13, tx2 = 16, ty2 = 13, aggro = 220, aggroCooldown = 8 } },
                    { archetype = "walk_melee", tx = 38, ty = 13, stats = { maxHp = 75, moveSpeed = 175, damage = 12, cooldown = 0.7 } },
                },
                tileLayout = {
                    "############################################",
                    "#..........................................#",
                    "#..........................................#",
                    "#..........................................#",
                    "#..........................................#",
                    "#..........................................#",
                    "#..........................................#",
                    "#..........................................#",
                    "#..........................................#",
                    "#..........................................#",
                    "#..........................................#",
                    "#..........................................#",
                    "#..........................................#",
                    "############################################"
                },
                platforms = {},
                hazards = {
                    { kind = "net", x = 304, y = 380, w = 80, h = 80, channel = "A" },
                    { kind = "plate", x = 304, y = 410, w = 64, h = 12, channel = "A" },
                    { kind = "gate", x = 912, y = 368, w = 32, h = 96, channel = "A" }
                },
                decor = {},
                objective = {
                    enabled = true,
                    carrierIndex = 2,
                    doghouse = {
                        tx = 2,
                        ty = 13
                    }
                },
                lure = {
                    enabled = true,
                    uses = 3,
                    cooldown = 0.8,
                    lifetime = 7,
                    range = 520,
                    noticeRadius = 620,
                    flightSpeed = 760
                }
            }
        },
    {
            id = "strategy_heel",
            name = "Strategy · Heel",
            data = {
                playerSpawn = {
                    archetype = "walk_jump_ranged",
                    tx = 4,
                    ty = 13,
                    stats = {
                        maxHp = 220,
                        moveSpeed = 270,
                        damage = 22,
                        cooldown = 0.42
                    }
                },
                enemySpawns = {
                    { archetype = "walk_melee", tx = 17, ty = 13, guard = true, anchored = true, stats = { maxHp = 900, moveSpeed = 165, damage = 10, cooldown = 0.8 }, patrol = { tx1 = 17, ty1 = 13, tx2 = 17, ty2 = 13, aggro = 140, aggroCooldown = 8 } },
                    { archetype = "walk_melee", tx = 38, ty = 13, stats = { maxHp = 75, moveSpeed = 175, damage = 12, cooldown = 0.7 } },
                },
                tileLayout = {
                    "############################################",
                    "#..........................................#",
                    "#..........................................#",
                    "#..........................................#",
                    "#..........................................#",
                    "#..........................................#",
                    "#..........................................#",
                    "#..........................................#",
                    "#..........................................#",
                    "#..........................................#",
                    "#..........................................#",
                    "#..........................................#",
                    "#..........................................#",
                    "############################################"
                },
                platforms = {},
                hazards = {
                    { kind = "net", x = 368, y = 380, w = 80, h = 80, channel = "A" },
                    { kind = "plate", x = 368, y = 410, w = 64, h = 12, channel = "A" },
                    { kind = "gate", x = 912, y = 368, w = 32, h = 96, channel = "A" }
                },
                decor = {},
                objective = {
                    enabled = true,
                    carrierIndex = 2,
                    doghouse = {
                        tx = 2,
                        ty = 13
                    }
                }
            }
        },
    {
            id = "strategy_off_the_post",
            name = "Strategy · Off the Post",
            data = {
                playerSpawn = {
                    archetype = "walk_jump_ranged",
                    tx = 4,
                    ty = 13,
                    stats = {
                        maxHp = 220,
                        moveSpeed = 270,
                        damage = 22,
                        cooldown = 0.42
                    }
                },
                enemySpawns = {
                    { archetype = "walk_melee", tx = 20, ty = 13, guard = true, anchored = true, stats = { maxHp = 900, moveSpeed = 190, damage = 10, cooldown = 0.8 }, patrol = { tx1 = 20, ty1 = 13, tx2 = 20, ty2 = 13, aggro = 120, aggroCooldown = 8 } },
                    { archetype = "walk_melee", tx = 53, ty = 13, stats = { maxHp = 75, moveSpeed = 175, damage = 12, cooldown = 0.7 } },
                },
                tileLayout = {
                    "########################################################",
                    "#......................................................#",
                    "#......................................................#",
                    "#......................................................#",
                    "#......................................................#",
                    "#......................................................#",
                    "#......................................................#",
                    "#......................................................#",
                    "#......................................................#",
                    "#......................................................#",
                    "#......................................................#",
                    "#......................................................#",
                    "#......................................................#",
                    "########################################################"
                },
                platforms = {},
                hazards = {
                    { kind = "net", x = 752, y = 380, w = 80, h = 80, channel = "B" },
                    { kind = "lever", x = 144, y = 398, w = 28, h = 36, channel = "B" },
                    { kind = "plate", x = 624, y = 410, w = 64, h = 12, channel = "A" },
                    { kind = "gate", x = 1520, y = 368, w = 32, h = 96, channel = "A", invert = true }
                },
                decor = {},
                objective = {
                    enabled = true,
                    carrierIndex = 2,
                    doghouse = {
                        tx = 2,
                        ty = 13
                    }
                },
                lure = {
                    enabled = true,
                    uses = 2,
                    cooldown = 0.6,
                    lifetime = 2.8,
                    range = 480,
                    noticeRadius = 700,
                    flightSpeed = 800
                }
            }
        },
    {
            id = "strategy_fetch_and_run",
            name = "Strategy · Fetch and Run",
            data = {
                playerSpawn = {
                    archetype = "walk_jump_ranged",
                    tx = 4,
                    ty = 13,
                    stats = {
                        maxHp = 220,
                        moveSpeed = 270,
                        damage = 22,
                        cooldown = 0.42
                    }
                },
                enemySpawns = {
                    { archetype = "walk_jump_melee", tx = 37, ty = 13, guard = true, stats = { maxHp = 900, moveSpeed = 285, damage = 6, cooldown = 1.2 }, patrol = { tx1 = 37, ty1 = 13, tx2 = 37, ty2 = 13, aggro = 700, aggroCooldown = 8 } },
                    { archetype = "walk_jump_melee", tx = 39, ty = 13, guard = true, stats = { maxHp = 900, moveSpeed = 285, damage = 6, cooldown = 1.2 }, patrol = { tx1 = 39, ty1 = 13, tx2 = 39, ty2 = 13, aggro = 700, aggroCooldown = 8 } },
                    { archetype = "walk_melee", tx = 44, ty = 13, stats = { maxHp = 80, moveSpeed = 175, damage = 10, cooldown = 0.8 } },
                },
                tileLayout = {
                    "################################################",
                    "#..............................................#",
                    "#..............................................#",
                    "#..............................................#",
                    "#..............................................#",
                    "#..............................................#",
                    "#..............................................#",
                    "#..............................................#",
                    "#..............................................#",
                    "#..............................................#",
                    "#..............................................#",
                    "#..............................................#",
                    "#..............................................#",
                    "################################################"
                },
                platforms = {},
                hazards = {
                    { kind = "lever", x = 208, y = 398, w = 28, h = 36, channel = "A" },
                    { kind = "gate", x = 368, y = 368, w = 32, h = 96, channel = "A" },
                    { kind = "net", x = 528, y = 310, w = 160, h = 200, channel = "A" }
                },
                decor = {},
                objective = {
                    enabled = true,
                    carrierIndex = 3,
                    doghouse = {
                        tx = 2,
                        ty = 13
                    }
                },
                lure = {
                    enabled = true,
                    uses = 2,
                    cooldown = 0.9,
                    lifetime = 3.5,
                    range = 460,
                    noticeRadius = 500,
                    flightSpeed = 760
                }
            }
        },

    {
            id = "strategy_bone_bait",
            name = "Strategy · Bone Bait",
            data = {
                playerSpawn = {
                    archetype = "walk_jump_ranged",
                    tx = 4,
                    ty = 13,
                    stats = {
                        maxHp = 220,
                        moveSpeed = 270,
                        damage = 22,
                        cooldown = 0.42
                    }
                },
                enemySpawns = {
                    { archetype = "walk_melee", tx = 24, ty = 13, stats = { maxHp = 65, moveSpeed = 120, damage = 10, cooldown = 0.8 } },
                    { archetype = "walk_jump_melee", tx = 44, ty = 13, guard = true, anchored = true, stats = { maxHp = 900, moveSpeed = 190, damage = 10, cooldown = 0.8 }, patrol = { tx1 = 44, ty1 = 13, tx2 = 44, ty2 = 13, aggro = 120, aggroCooldown = 8 } },
                },
                tileLayout = {
                    "################################################################",
                    "#..............................................................#",
                    "#..............................................................#",
                    "#..............................................................#",
                    "#..............................................................#",
                    "#..............................................................#",
                    "#..............................................................#",
                    "#..............................................................#",
                    "#..............................................................#",
                    "#..............................................................#",
                    "#..............................................................#",
                    "#.....................................############.............#",
                    "#....................................#.........................#",
                    "################################################################"
                },
                platforms = {},
                hazards = {
                    { kind = "lever", x = 240, y = 398, w = 28, h = 36, channel = "B" },
                    { kind = "net", x = 1328, y = 404, w = 80, h = 24, channel = "B" },
                    { kind = "plate", x = 1328, y = 410, w = 96, h = 12, channel = "A" },
                    { kind = "gate", x = 1616, y = 276, w = 32, h = 280, channel = "A" }
                },
                decor = {
                    { kind = "hill", layer = "background", x = 180, y = 430, scale = 1.7, flip = false },
                    { kind = "hill", layer = "background", x = 1000, y = 440, scale = 2.1, flip = false },
                    { kind = "hill", layer = "background", x = 1780, y = 430, scale = 1.8, flip = false },
                    { kind = "star", layer = "background", x = 420, y = 70, scale = 0.7, flip = false },
                    { kind = "star", layer = "background", x = 1200, y = 90, scale = 0.8, flip = false },
                    { kind = "tree", layer = "midground", x = 70, y = 420, scale = 1, flip = false },
                    { kind = "tree", layer = "midground", x = 1950, y = 430, scale = 1.1, flip = false }
                },
                objective = {
                    enabled = true,
                    carrierIndex = 1,
                    doghouse = {
                        tx = 60,
                        ty = 13
                    }
                }
            }
        },
    {
            id = "strategy_echo_snare",
            name = "Strategy · Echo Snare",
            data = {
                playerSpawn = {
                    archetype = "walk_jump_ranged",
                    tx = 5,
                    ty = 13,
                    stats = {
                        maxHp = 220,
                        moveSpeed = 270,
                        damage = 22,
                        cooldown = 0.42
                    }
                },
                enemySpawns = {
                    { archetype = "walk_jump_melee", tx = 17, ty = 13, guard = true, anchored = true, stats = { maxHp = 900, moveSpeed = 190, damage = 10, cooldown = 0.8 }, patrol = { tx1 = 17, ty1 = 13, tx2 = 17, ty2 = 13, aggro = 120, aggroCooldown = 8 } },
                    { archetype = "walk_melee", tx = 38, ty = 13, stats = { maxHp = 75, moveSpeed = 150, damage = 12, cooldown = 0.8 } },
                },
                tileLayout = {
                    "####################################################",
                    "#..................................................#",
                    "#..................................................#",
                    "#..................................................#",
                    "#..................................................#",
                    "#..................................................#",
                    "#..................................................#",
                    "#..................................................#",
                    "#..................................................#",
                    "#..................................................#",
                    "#..................................................#",
                    "#..................................................#",
                    "#..................................................#",
                    "####################################################"
                },
                platforms = {},
                hazards = {
                    { kind = "echo_sensor", x = 486, y = 400, w = 28, h = 28, channel = "B" },
                    { kind = "net", x = 608, y = 404, w = 96, h = 24, channel = "B" },
                    { kind = "plate", x = 608, y = 410, w = 96, h = 12, channel = "A" },
                    { kind = "gate", x = 848, y = 276, w = 32, h = 280, channel = "A" }
                },
                decor = {
                    { kind = "hill", layer = "background", x = 160, y = 430, scale = 1.7, flip = false },
                    { kind = "hill", layer = "background", x = 850, y = 440, scale = 2.1, flip = false },
                    { kind = "hill", layer = "background", x = 1500, y = 430, scale = 1.8, flip = false },
                    { kind = "star", layer = "background", x = 420, y = 70, scale = 0.7, flip = false },
                    { kind = "star", layer = "background", x = 1240, y = 86, scale = 0.8, flip = false },
                    { kind = "tree", layer = "midground", x = 70, y = 420, scale = 1, flip = false },
                    { kind = "tree", layer = "midground", x = 1600, y = 430, scale = 1.1, flip = false }
                },
                objective = {
                    enabled = true,
                    carrierIndex = 2,
                    doghouse = {
                        tx = 3,
                        ty = 13
                    }
                }
            }
        },
    {
            id = "escape_forked_yard",
            name = "Escape · Forked Yard",
            data = {
                playerSpawn = {
                    archetype = "walk_jump_ranged",
                    tx = 38,
                    ty = 19,
                    stats = {
                        maxHp = 220,
                        moveSpeed = 270,
                        damage = 22,
                        cooldown = 0.42
                    }
                },
                enemySpawns = {
                    { archetype = "walk_melee", tx = 44, ty = 19, guard = true, stats = { maxHp = 900, moveSpeed = 285, damage = 8, cooldown = 1.1 }, patrol = { tx1 = 30, ty1 = 19, tx2 = 46, ty2 = 19, aggro = 480, aggroCooldown = 10 } },
                    { archetype = "walk_ranged", tx = 29, ty = 10, stats = { maxHp = 65, moveSpeed = 150, damage = 8, cooldown = 0.9 }, patrol = { tx1 = 27, ty1 = 10, tx2 = 33, ty2 = 10, aggro = 240, aggroCooldown = 4, requiresLOS = true } },
                    { archetype = "walk_ranged", tx = 22, ty = 10, stats = { maxHp = 65, moveSpeed = 150, damage = 8, cooldown = 0.9 }, patrol = { tx1 = 20, ty1 = 10, tx2 = 25, ty2 = 10, aggro = 240, aggroCooldown = 4, requiresLOS = true } },
                    { archetype = "walk_ranged", tx = 15, ty = 10, stats = { maxHp = 65, moveSpeed = 150, damage = 8, cooldown = 0.9 }, patrol = { tx1 = 13, ty1 = 10, tx2 = 18, ty2 = 10, aggro = 240, aggroCooldown = 4, requiresLOS = true } },
                },
                tileLayout = {
                    "################################################",
                    "#..............................................#",
                    "#..............................................#",
                    "#..............................................#",
                    "#..............................................#",
                    "#..............................................#",
                    "#..............................................#",
                    "#..............................................#",
                    "#..........#......#......#.....................#",
                    "#...===============================............#",
                    "#..............................................#",
                    "#..............................................#",
                    "#.............................======...........#",
                    "#..............................................#",
                    "#..............................................#",
                    "#..................................=====.......#",
                    "#..............................................#",
                    "#..............................................#",
                    "#..............................................#",
                    "################################################"
                },
                platforms = {},
                hazards = {},
                decor = {
                    { kind = "hill", layer = "background", x = 160, y = 590, scale = 1.8, flip = false },
                    { kind = "hill", layer = "background", x = 800, y = 620, scale = 2.3, flip = false },
                    { kind = "hill", layer = "background", x = 1400, y = 600, scale = 1.9, flip = false },
                    { kind = "star", layer = "background", x = 360, y = 80, scale = 0.7, flip = false },
                    { kind = "star", layer = "background", x = 1000, y = 120, scale = 0.8, flip = false },
                    { kind = "tree", layer = "midground", x = 80, y = 600, scale = 1, flip = false },
                    { kind = "tree", layer = "midground", x = 1450, y = 610, scale = 1.1, flip = false },
                    { kind = "tree", layer = "foreground", x = 60, y = 660, scale = 1.2, flip = false }
                },
                objective = {
                    enabled = true,
                    carrierIndex = 1,
                    startWithPlayer = true,
                    doghouse = {
                        tx = 5,
                        ty = 19
                    }
                },
                lure = {
                    enabled = true,
                    uses = 2,
                    cooldown = 0.8,
                    lifetime = 4.0,
                    range = 500,
                    noticeRadius = 800,
                    flightSpeed = 2000
                }
            }
        },
    {
            id = "traversal_spring_circuit",
            name = "Traversal · Spring Circuit",
            data = {
                playerSpawn = {
                    archetype = "walk_ranged",
                    tx = 4,
                    ty = 25,
                    stats = {
                        maxHp = 220,
                        moveSpeed = 270,
                        damage = 22,
                        cooldown = 0.42
                    }
                },
                enemySpawns = {
                    { archetype = "walk_melee", tx = 6, ty = 9, stats = { maxHp = 45, moveSpeed = 120, damage = 6, cooldown = 1.2 } },
                },
                tileLayout = {
                    "##############################",
                    "#............................#",
                    "#............................#",
                    "#............................#",
                    "#............................#",
                    "#............................#",
                    "#............................#",
                    "#............................#",
                    "#...........#................#",
                    "############........#######..#",
                    "#............................#",
                    "#............................#",
                    "#............................#",
                    "#............................#",
                    "#............................#",
                    "#............................#",
                    "#............................#",
                    "#...........===========......#",
                    "#............................#",
                    "#............................#",
                    "#............................#",
                    "#............................#",
                    "#............................#",
                    "#............................#",
                    "#............................#",
                    "##############################"
                },
                platforms = {},
                hazards = {
                    { kind = "lever", x = 200, y = 782, w = 28, h = 36, channel = "A" },
                    { kind = "bounce", x = 496, y = 792, w = 64, h = 16, angle = 270, redirectAngle = 270, strength = 900, channel = "A" },
                    { kind = "lever", x = 690, y = 526, w = 28, h = 36, channel = "B" },
                    { kind = "bounce", x = 560, y = 536, w = 64, h = 16, angle = 255, redirectAngle = 255, strength = 900, channel = "B" },
                    { kind = "lever", x = 120, y = 270, w = 28, h = 36, channel = "C" },
                    { kind = "bounce", x = 350, y = 280, w = 64, h = 16, angle = 320, redirectAngle = 320, strength = 900, channel = "C" }
                },
                decor = {
                    { kind = "hill", layer = "background", x = 160, y = 800, scale = 1.9, flip = false },
                    { kind = "hill", layer = "background", x = 760, y = 820, scale = 2.3, flip = false },
                    { kind = "star", layer = "background", x = 280, y = 90, scale = 0.7, flip = false },
                    { kind = "star", layer = "background", x = 720, y = 180, scale = 0.8, flip = false },
                    { kind = "star", layer = "background", x = 540, y = 320, scale = 0.6, flip = false },
                    { kind = "tree", layer = "midground", x = 80, y = 780, scale = 1.0, flip = false },
                    { kind = "tree", layer = "midground", x = 860, y = 790, scale = 1.1, flip = false }
                },
                objective = {
                    enabled = true,
                    carrierIndex = 1,
                    doghouse = {
                        tx = 24,
                        ty = 9
                    }
                }
            }
        },
    {
            id = "strategy_doorbell",
            name = "Strategy · Doorbell",
            data = {
                playerSpawn = {
                    archetype = "walk_jump_ranged",
                    tx = 18,
                    ty = 13,
                    stats = {
                        maxHp = 220,
                        moveSpeed = 270,
                        damage = 22,
                        cooldown = 0.42
                    }
                },
                enemySpawns = {
                    { archetype = "walk_melee", tx = 52, ty = 13, stats = { maxHp = 60, moveSpeed = 170, damage = 10, cooldown = 0.8 } },
                    { archetype = "walk_melee", tx = 2, ty = 13, guard = true, anchored = true, stats = { maxHp = 900, moveSpeed = 190, damage = 12, cooldown = 0.8 }, patrol = { tx1 = 2, ty1 = 13, tx2 = 2, ty2 = 13, aggro = 160, aggroCooldown = 8 } },
                    { archetype = "walk_ranged", tx = 38, ty = 9, stats = { maxHp = 60, moveSpeed = 150, damage = 8, cooldown = 1.0 } },
                    { archetype = "walk_ranged", tx = 48, ty = 9, stats = { maxHp = 60, moveSpeed = 150, damage = 8, cooldown = 1.0 } },
                },
                tileLayout = {
                    "########################################################",
                    "#.............................#........................#",
                    "#.............................#........................#",
                    "#.............................#........................#",
                    "#.............................#........................#",
                    "#.............................#........................#",
                    "#.............................#........................#",
                    "#.............................#........................#",
                    "#.............................#........................#",
                    "#.............................#.....=====.....=====....#",
                    "#......................................................#",
                    "#......................................................#",
                    "#......................................................#",
                    "########################################################"
                },
                platforms = {},
                hazards = {
                    { kind = "plate", x = 430, y = 410, w = 64, h = 12, channel = "A", pulse = 0.8 },
                    { kind = "gate", x = 976, y = 368, w = 32, h = 96, channel = "A" }
                },
                decor = {
                    { kind = "hill", layer = "background", x = 200, y = 400, scale = 1.6, flip = false },
                    { kind = "hill", layer = "background", x = 1100, y = 420, scale = 2.0, flip = false },
                    { kind = "star", layer = "background", x = 520, y = 70, scale = 0.7, flip = false },
                    { kind = "tree", layer = "midground", x = 560, y = 410, scale = 1.0, flip = false }
                },
                objective = {
                    enabled = true,
                    carrierIndex = 1,
                    doghouse = {
                        tx = 16,
                        ty = 13
                    }
                },
                lure = {
                    enabled = true,
                    uses = 6,
                    cooldown = 0.8,
                    lifetime = 3,
                    range = 880,
                    noticeRadius = 260,
                    flightSpeed = 1600
                }
            }
        },
    {
            id = "strategy_night_watch",
            name = "Strategy · Night Watch",
            data = {
                playerSpawn = {
                    archetype = "walk_jump_ranged",
                    tx = 18,
                    ty = 15,
                    stats = {
                        maxHp = 220,
                        moveSpeed = 270,
                        damage = 22,
                        cooldown = 0.42
                    }
                },
                enemySpawns = {
                    { archetype = "walk_melee", tx = 61, ty = 15, stats = { maxHp = 60, moveSpeed = 170, damage = 10, cooldown = 0.8 } },
                    { archetype = "walk_melee", tx = 2, ty = 15, guard = true, anchored = true, stats = { maxHp = 900, moveSpeed = 190, damage = 12, cooldown = 0.8 }, patrol = { tx1 = 2, ty1 = 15, tx2 = 2, ty2 = 15, aggro = 160, aggroCooldown = 8 } },
                    { archetype = "walk_jump_melee", tx = 47, ty = 15, guard = true, stats = { maxHp = 900, moveSpeed = 265, damage = 14, cooldown = 0.75 }, patrol = { tx1 = 42, ty1 = 15, tx2 = 56, ty2 = 15, aggro = 340, aggroCooldown = 6 } },
                    { archetype = "walk_jump_melee", tx = 53, ty = 15, guard = true, stats = { maxHp = 900, moveSpeed = 255, damage = 14, cooldown = 0.75 }, patrol = { tx1 = 42, ty1 = 15, tx2 = 56, ty2 = 15, aggro = 340, aggroCooldown = 6 } },
                },
                tileLayout = {
                    "################################################################",
                    "#...........................#..................................#",
                    "#...........................#..................................#",
                    "#...........................#..................................#",
                    "#...........................#..................................#",
                    "#...........................#..................................#",
                    "#...........................#..................................#",
                    "#...........................#..................................#",
                    "#...........................#..................................#",
                    "#...........................#..................................#",
                    "#...........................#....=====................=====....#",
                    "#...........................#..................................#",
                    "#..............................................................#",
                    "#..............................................................#",
                    "#..............................................................#",
                    "################################################################"
                },
                platforms = {},
                hazards = {
                    { kind = "plate", x = 430, y = 474, w = 64, h = 12, channel = "A", pulse = 0.8 },
                    { kind = "gate", x = 912, y = 432, w = 32, h = 96, channel = "A" },
                    { kind = "lever", x = 1000, y = 462, w = 28, h = 36, channel = "B" },
                    { kind = "net", x = 1232, y = 448, w = 320, h = 64, channel = "B" },
                    { kind = "plate", x = 1232, y = 474, w = 96, h = 12, channel = "A" }
                },
                decor = {
                    { kind = "hill", layer = "background", x = 220, y = 470, scale = 1.7, flip = false },
                    { kind = "hill", layer = "background", x = 1500, y = 490, scale = 2.2, flip = false },
                    { kind = "star", layer = "background", x = 420, y = 70, scale = 0.7, flip = false },
                    { kind = "star", layer = "background", x = 1300, y = 90, scale = 0.8, flip = false },
                    { kind = "star", layer = "background", x = 1820, y = 60, scale = 0.6, flip = false },
                    { kind = "tree", layer = "midground", x = 700, y = 476, scale = 1.0, flip = false }
                },
                objective = {
                    enabled = true,
                    carrierIndex = 1,
                    doghouse = {
                        tx = 20,
                        ty = 15
                    }
                },
                lure = {
                    enabled = true,
                    uses = 4,
                    cooldown = 0.8,
                    lifetime = 3,
                    range = 880,
                    noticeRadius = 260,
                    flightSpeed = 1600
                }
            }
        },
    {
            id = "strategy_catapult_heist",
            name = "Strategy · Catapult Heist",
            data = {
                playerSpawn = {
                    archetype = "walk_jump_ranged",
                    tx = 20,
                    ty = 17,
                    stats = {
                        maxHp = 220,
                        moveSpeed = 270,
                        damage = 22,
                        cooldown = 0.42
                    }
                },
                enemySpawns = {
                    { archetype = "walk_melee", tx = 56, ty = 17, stats = { maxHp = 60, moveSpeed = 170, damage = 10, cooldown = 0.8 } },
                    { archetype = "walk_melee", tx = 2, ty = 17, guard = true, anchored = true, stats = { maxHp = 900, moveSpeed = 190, damage = 12, cooldown = 0.8 }, patrol = { tx1 = 2, ty1 = 17, tx2 = 2, ty2 = 17, aggro = 160, aggroCooldown = 8 } },
                    { archetype = "walk_ranged", tx = 40, ty = 12, stats = { maxHp = 60, moveSpeed = 150, damage = 8, cooldown = 1.0 } },
                    { archetype = "walk_melee", tx = 46, ty = 17, guard = true, stats = { maxHp = 900, moveSpeed = 262, damage = 14, cooldown = 0.75 }, patrol = { tx1 = 42, ty1 = 17, tx2 = 52, ty2 = 17, aggro = 320, aggroCooldown = 8 } },
                },
                tileLayout = {
                    "############################################################",
                    "#...............................#..........................#",
                    "#...............................#..........................#",
                    "#...............................#..........................#",
                    "#...............................#..........................#",
                    "#...............................#..........................#",
                    "#.............#.......#.........#..........................#",
                    "#.............#.......#.........#..........................#",
                    "#.............#########.........#..........................#",
                    "#...............................#..........................#",
                    "#...............................#..........................#",
                    "#...............................#..........................#",
                    "#...............................#.....=====.....=====......#",
                    "#...............................#..........................#",
                    "#..........................................................#",
                    "#..........................................................#",
                    "#..........................................................#",
                    "############################################################"
                },
                platforms = {},
                hazards = {
                    { kind = "lever", x = 420, y = 526, w = 28, h = 36, channel = "B" },
                    { kind = "bounce", x = 272, y = 536, w = 64, h = 16, angle = 295, redirectAngle = 295, strength = 1150, channel = "B" },
                    { kind = "bounce", x = 912, y = 536, w = 64, h = 16, angle = 245, redirectAngle = 245, strength = 1150, channel = "B" },
                    { kind = "plate", x = 592, y = 250, w = 224, h = 12, channel = "A" },
                    { kind = "net", x = 592, y = 224, w = 224, h = 64, channel = "A" },
                    { kind = "gate", x = 1040, y = 496, w = 32, h = 96, channel = "A" }
                },
                decor = {
                    { kind = "hill", layer = "background", x = 240, y = 540, scale = 1.8, flip = false },
                    { kind = "hill", layer = "background", x = 1500, y = 560, scale = 2.2, flip = false },
                    { kind = "star", layer = "background", x = 300, y = 80, scale = 0.7, flip = false },
                    { kind = "star", layer = "background", x = 1200, y = 110, scale = 0.8, flip = false },
                    { kind = "star", layer = "background", x = 1700, y = 70, scale = 0.6, flip = false },
                    { kind = "tree", layer = "midground", x = 860, y = 544, scale = 1.0, flip = false }
                },
                objective = {
                    enabled = true,
                    carrierIndex = 1,
                    doghouse = {
                        tx = 5,
                        ty = 17
                    }
                },
                lure = {
                    enabled = true,
                    uses = 2,
                    cooldown = 0.8,
                    lifetime = 4,
                    range = 760,
                    noticeRadius = 700,
                    flightSpeed = 1600
                }
            }
        },
        {
            id = "showcase_backyard_heist",
            name = "Showcase · The Great Backyard Heist",
            data = {
                playerSpawn = {
                    archetype = "walk_jump_ranged",
                    tx = 10,
                    ty = 23,
                    stats = { maxHp = 220, moveSpeed = 270, damage = 22, cooldown = 0.42 }
                },
                enemySpawns = {
                    { archetype = "walk_jump_melee", tx = 124, ty = 23, stats = { maxHp = 70, moveSpeed = 205, damage = 12, cooldown = 0.8 } },
                    { archetype = "walk_melee", tx = 75, ty = 23, guard = true, stats = { maxHp = 900, moveSpeed = 230, damage = 12, cooldown = 0.8 }, patrol = { tx1 = 71, ty1 = 23, tx2 = 77, ty2 = 23, aggro = 280, aggroCooldown = 8 } },
                    { archetype = "fly_ranged", tx = 34, ty = 9, stats = { maxHp = 45, moveSpeed = 160, damage = 7, cooldown = 1.3 } },
                    { archetype = "walk_ranged", tx = 92, ty = 15, stats = { maxHp = 55, moveSpeed = 140, damage = 8, cooldown = 1.1 } },
                    { archetype = "walk_ranged", tx = 104, ty = 15, stats = { maxHp = 55, moveSpeed = 140, damage = 8, cooldown = 1.1 } },
                    { archetype = "walk_jump_melee", tx = 124, ty = 23, guard = true, stats = { maxHp = 900, moveSpeed = 255, damage = 12, cooldown = 0.75 }, patrol = { tx1 = 114, ty1 = 23, tx2 = 133, ty2 = 23, aggro = 320, aggroCooldown = 8 } },
                    { archetype = "walk_jump_melee", tx = 131, ty = 23, guard = true, stats = { maxHp = 900, moveSpeed = 245, damage = 12, cooldown = 0.75 }, patrol = { tx1 = 114, ty1 = 23, tx2 = 133, ty2 = 23, aggro = 320, aggroCooldown = 8 } },
                },
                tileLayout = { "########################################################################################################################################", "#.................#............................................................#............................#..........................#", "#.................#............................................................#............................#..........................#", "#.................#............................................................#............................#..........................#", "#.................#............................................................#............................#..........................#", "#.................#............................................................#............................#..........................#", "#.................#............................................................#............................#..........................#", "#.................#............................................................#............................#..........................#", "#.................#............................................................#............................#..........................#", "#.................#............................................................#............................#..........................#", "#.................#............................................................#............................#..........................#", "#.................#.======================.....................................#.............======.........#..........................#", "#.................#.......................................#.......#............#............................#..........................#", "#.................#.......................................#.......#............#............................#..........................#", "#.................#..===..................................#########............#............................#..........................#", "#.................#............................................................#.........======......======.#.............=======......#", "#.................#............................................................#............................#..........................#", "#.................#..===.......................................................#............................#..........................#", "#.................#............................................................#............................#..........................#", "#..................................................................................=====.........=====...........======................#", "#....................===...===..====..===..............................................................................................#", "#......................._..................__..........................................................................................#", "#.......................#..................##..........................................................................................#", "########################################################################################################################################" },
                platforms = {
                    { kind = "swing", pivotX = 2736, pivotY = 32, length = 300, maxAngle = 0.4, omega = 1.5, phase = 0, w = 72, h = 12, oneWay = true },
                    { kind = "glide", x1 = 944, y1 = 560, x2 = 1264, y2 = 560, w = 72, h = 12, period = 5, phase = 0, oneWay = true },
                },
                hazards = {
                    { kind = "gate", x = 592, y = 672, w = 32, h = 128, channel = "A" },
                    { kind = "echo_sensor", x = 528, y = 586, w = 28, h = 28, channel = "A" },
                    { kind = "water", x = 1088, y = 704, w = 576, h = 64, buoyancy = 700 },
                    { kind = "plate", x = 2000, y = 442, w = 224, h = 12, channel = "B" },
                    { kind = "net", x = 2000, y = 416, w = 224, h = 64, channel = "B" },
                    { kind = "gate", x = 2544, y = 672, w = 32, h = 128, channel = "B" },
                    { kind = "attack_switch", x = 2000, y = 496, w = 28, h = 28, channel = "C" },
                    { kind = "bounce", x = 1680, y = 728, w = 64, h = 16, angle = 295, redirectAngle = 295, strength = 1150, channel = "C" },
                    { kind = "bounce", x = 2320, y = 728, w = 64, h = 16, angle = 245, redirectAngle = 245, strength = 1150, channel = "C" },
                    { kind = "bounce", x = 1408, y = 680, w = 64, h = 16, angle = 265, redirectAngle = 265, strength = 1240, channel = "C" },
                    { kind = "spike", x = 3056, y = 728, w = 160, h = 16, damage = 12, channel = "" },
                    { kind = "net", x = 3440, y = 672, w = 160, h = 128, channel = "D" },
                    { kind = "lever", x = 3248, y = 718, w = 28, h = 36, channel = "D" },
                },
                decor = {
                    { kind = "hill", layer = "background", x = 200, y = 720, scale = 2.0, flip = false },
                    { kind = "hill", layer = "background", x = 1100, y = 730, scale = 2.6, flip = false },
                    { kind = "hill", layer = "background", x = 2000, y = 720, scale = 2.2, flip = false },
                    { kind = "hill", layer = "background", x = 3100, y = 730, scale = 2.4, flip = false },
                    { kind = "hill", layer = "background", x = 3900, y = 720, scale = 2.0, flip = false },
                    { kind = "star", layer = "background", x = 300, y = 90, scale = 0.7, flip = false },
                    { kind = "star", layer = "background", x = 900, y = 60, scale = 0.8, flip = false },
                    { kind = "star", layer = "background", x = 1600, y = 110, scale = 0.6, flip = false },
                    { kind = "star", layer = "background", x = 2300, y = 70, scale = 0.8, flip = false },
                    { kind = "star", layer = "background", x = 3000, y = 120, scale = 0.7, flip = false },
                    { kind = "star", layer = "background", x = 3900, y = 80, scale = 0.9, flip = false },
                    { kind = "star", layer = "background", x = 4200, y = 100, scale = 0.6, flip = false },
                    { kind = "tree", layer = "midground", x = 120, y = 736, scale = 1.1, flip = false },
                    { kind = "tree", layer = "midground", x = 760, y = 736, scale = 1.0, flip = false },
                    { kind = "tree", layer = "midground", x = 1500, y = 736, scale = 1.2, flip = false },
                    { kind = "tree", layer = "midground", x = 2400, y = 736, scale = 0.9, flip = false },
                    { kind = "tree", layer = "foreground", x = 70, y = 800, scale = 1.3, flip = false },
                    { kind = "tree", layer = "foreground", x = 1450, y = 800, scale = 1.2, flip = false },
                },
                autoplayTimeLimit = 120, -- a multi-act tour: the autoplayer gets a longer budget
                objective = { enabled = true, carrierIndex = 1, doghouse = { tx = 5, ty = 23 } },
                lure = { enabled = true, uses = 3, cooldown = 0.8, lifetime = 4, range = 760, noticeRadius = 620, flightSpeed = 1600 }
            }
        },
        {
            id = "escape_hellhound",
            name = "Escape · Hellhound Run",
            data = {
                playerSpawn = {
                    archetype = "walk_jump_ranged",
                    tx = 8,
                    ty = 16,
                    stats = { maxHp = 200, moveSpeed = 270, damage = 16, cooldown = 0.42 }
                },
                enemySpawns = {},
                tileLayout = {
                    "################################################################################################################################################################################################################################################",
                    "#..........................................................................................................................................................................##........................................................##........#",
                    "#..........................................................................................................................................................................##........................................................##........#",
                    "#..........................................................................................................................................................................##........................................................##........#",
                    "#..........................................................................................................................................................................##........................................................##........#",
                    "#..........................................................................................................................................................................##........................................................##........#",
                    "#..............................................................................................................................................................................................................................................#",
                    "#..............................................................................................................................................................................................................................................#",
                    "#..............................................................................................................................................................................................................................................#",
                    "#..............................................................................................................................................................................................................................................#",
                    "#..............................................................................................................................................................................................................................................#",
                    "#.................................................................................................................================.........................................................##..................................................#",
                    "#..........................................................................................................................................................................................##..................................................#",
                    "#..........................................................................................................................................................................................##..................................................#",
                    "#......................##..................................................................................................................................................................##..................................................#",
                    "#..............##......##..................................................................................................................................................................##......#...........................................#",
                    "################################....###########.............#######...................###########..####..#######..####...........#########################...........#################################..............####........################",
                    "################################....###########.............#######...................###########..####..#######..####...........#########################...........#################################..............####........################",
                    "################################....###########.............#######...................###########..####..#######..####...........#########################...........#################################..............####........################",
                    "################################....###########.............#######...................###########..####..#######..####...........#########################...........#################################..............####........################",
                    "################################################################################################################################################################################################################################################",
                    "################################################################################################################################################################################################################################################"
                },
                platforms = {
                    { kind = "crumble", x = 1600, y = 518, w = 64, h = 12 },
                    { kind = "crumble", x = 1728, y = 518, w = 64, h = 12 },
                    { kind = "crumble", x = 1856, y = 518, w = 64, h = 12 },
                    { kind = "crumble", x = 2240, y = 518, w = 64, h = 12 },
                    { kind = "crumble", x = 2368, y = 486, w = 64, h = 12 },
                    { kind = "crumble", x = 2720, y = 518, w = 64, h = 12 },
                    { kind = "swing", pivotX = 2528, pivotY = 200, length = 300, maxAngle = 0.32, omega = 1.70, phase = 0.00, w = 88, h = 12, oneWay = true },
                    { kind = "glide", x1 = 2240, y1 = 534, x2 = 2688, y2 = 534, w = 80, h = 12, period = 6.0, phase = 0.10, oneWay = true },
                    { kind = "crumble", x = 3872, y = 518, w = 64, h = 12 },
                    { kind = "crumble", x = 4000, y = 518, w = 64, h = 12 },
                    { kind = "crumble", x = 6432, y = 518, w = 64, h = 12 },
                    { kind = "swing", pivotX = 6592, pivotY = 200, length = 300, maxAngle = 0.25, omega = 2.00, phase = 0.50, w = 88, h = 12, oneWay = true },
                    { kind = "crumble", x = 6752, y = 518, w = 64, h = 12 }
                },
                hazards = {
                    { kind = "spike", x = 896, y = 505, w = 56, h = 14, damage = 15 },
                    { kind = "lava", x = 1088, y = 592, w = 128, h = 96 },
                    { kind = "lava", x = 1712, y = 592, w = 416, h = 96 },
                    { kind = "spike", x = 2048, y = 505, w = 56, h = 14, damage = 15 },
                    { kind = "lava", x = 2448, y = 592, w = 608, h = 96 },
                    { kind = "lava", x = 3136, y = 592, w = 64, h = 96 },
                    { kind = "fireball", x = 3136, y = 576, rise = 190, flight = 1.1, period = 2.0, phase = 0.00 },
                    { kind = "lava", x = 3328, y = 592, w = 64, h = 96 },
                    { kind = "fireball", x = 3328, y = 576, rise = 190, flight = 1.1, period = 2.0, phase = 0.45 },
                    { kind = "bounce", x = 3488, y = 506, w = 64, h = 12, angle = 285, strength = 770 },
                    { kind = "lava", x = 3616, y = 592, w = 64, h = 96 },
                    { kind = "fireball", x = 3616, y = 576, rise = 190, flight = 1.1, period = 2.0, phase = 0.90 },
                    { kind = "lava", x = 3952, y = 592, w = 352, h = 96 },
                    { kind = "fireball", x = 3936, y = 576, rise = 190, flight = 1.1, period = 2.0, phase = 0.30 },
                    { kind = "fireball", x = 4064, y = 576, rise = 190, flight = 1.1, period = 2.0, phase = 0.75 },
                    { kind = "spike", x = 3920, y = 345, w = 24, h = 14, damage = 15 },
                    { kind = "shifter", x = 4592, y = 560, w = 96, h = 96, dx = 0, dy = -64, time = 0.50, triggerX = 4288 },
                    { kind = "shifter", x = 4752, y = 560, w = 96, h = 96, dx = 0, dy = -96, time = 0.60, triggerX = 4384 },
                    { kind = "lava", x = 5104, y = 592, w = 352, h = 96 },
                    { kind = "shifter", x = 5104, y = 528, w = 352, h = 32, dx = 0, dy = 64, time = 1.30, triggerX = 4832 },
                    { kind = "spike", x = 5360, y = 505, w = 24, h = 14, damage = 15 },
                    { kind = "shifter", x = 5504, y = 320, w = 64, h = 128, dx = 0, dy = 128, time = 0.75, triggerX = 5216 },
                    { kind = "shifter", x = 5696, y = 560, w = 64, h = 96, dx = 0, dy = -96, time = 0.50, triggerX = 5440 },
                    { kind = "bounce", x = 5888, y = 506, w = 64, h = 12, angle = 285, strength = 760 },
                    { kind = "lava", x = 6560, y = 592, w = 448, h = 96 },
                    { kind = "fireball", x = 6496, y = 576, rise = 190, flight = 1.1, period = 2.0, phase = 0.20 },
                    { kind = "fireball", x = 6688, y = 576, rise = 190, flight = 1.1, period = 2.0, phase = 0.70 },
                    { kind = "lava", x = 7040, y = 592, w = 256, h = 96 },
                    { kind = "shifter", x = 7040, y = 528, w = 256, h = 32, dx = 0, dy = 64, time = 1.00, triggerX = 6816 },
                    { kind = "spike", x = 7216, y = 505, w = 24, h = 14, damage = 15 },
                    { kind = "shifter", x = 7360, y = 320, w = 64, h = 128, dx = 0, dy = 128, time = 0.75, triggerX = 7008 }
                },
                decor = {},
                chase = {
                    startX = -160, delay = 1.5, gap = 340, minSpeed = 185, maxSpeed = 300,
                    sections = {
                        { tx = 1, speed = 205 },
                        { tx = 41, speed = 214 },
                        { tx = 91, speed = 222 },
                        { tx = 136, speed = 230 },
                        { tx = 194, speed = 238 },
                    }
                },
                objective = {
                    enabled = true,
                    carrierIndex = 1,
                    startWithPlayer = true,
                    doghouse = { tx = 236, ty = 16 }
                }
            }
        },

        {
            id = "escape_stampede",
            name = "Escape · Stampede",
            data = {
                playerSpawn = {
                    archetype = "walk_jump_ranged",
                    tx = 8,
                    ty = 16,
                    stats = { maxHp = 220, moveSpeed = 270, damage = 22, cooldown = 0.42 }
                },
                enemySpawns = {
                    { archetype = "walk_melee", tx = 22, ty = 16, stats = { maxHp = 40, moveSpeed = 130, damage = 6, cooldown = 1.3 }, patrol = { tx1 = 20, ty1 = 14, tx2 = 27, ty2 = 17, aggro = 420 } },
                    { archetype = "walk_melee", tx = 36, ty = 16, stats = { maxHp = 40, moveSpeed = 130, damage = 6, cooldown = 1.3 }, patrol = { tx1 = 33, ty1 = 14, tx2 = 38, ty2 = 17, aggro = 420 } },
                    { archetype = "walk_ranged", tx = 62, ty = 14, stats = { maxHp = 40, moveSpeed = 80, damage = 6, cooldown = 1.9, projectileSpeed = 330 }, patrol = { tx1 = 62, ty1 = 12, tx2 = 63, ty2 = 15, aggro = 420 } },
                    { archetype = "walk_ranged", tx = 83, ty = 11, stats = { maxHp = 40, moveSpeed = 80, damage = 6, cooldown = 1.9, projectileSpeed = 330 }, patrol = { tx1 = 80, ty1 = 9, tx2 = 85, ty2 = 12, aggro = 420 } },
                    { archetype = "walk_melee", tx = 90, ty = 16, stats = { maxHp = 400, moveSpeed = 120, damage = 6, cooldown = 1.3 }, patrol = { tx1 = 88, ty1 = 14, tx2 = 94, ty2 = 17, aggro = 420 }, guard = true },
                    { archetype = "fly_melee", tx = 107, ty = 10, stats = { maxHp = 40, moveSpeed = 120, damage = 6, cooldown = 1.3 }, patrol = { tx1 = 103, ty1 = 8, tx2 = 111, ty2 = 11, aggro = 420 } },
                    { archetype = "fly_ranged", tx = 114, ty = 8, stats = { maxHp = 30, moveSpeed = 90, damage = 6, cooldown = 2.0, projectileSpeed = 320 }, patrol = { tx1 = 109, ty1 = 6, tx2 = 118, ty2 = 9, aggro = 420 } },
                    { archetype = "walk_melee", tx = 125, ty = 16, stats = { maxHp = 400, moveSpeed = 150, damage = 6, cooldown = 1.3 }, patrol = { tx1 = 123, ty1 = 14, tx2 = 129, ty2 = 17, aggro = 420 }, guard = true },
                    { archetype = "jump_melee", tx = 137, ty = 16, stats = { maxHp = 35, moveSpeed = 130, damage = 6, cooldown = 1.3 }, patrol = { tx1 = 135, ty1 = 14, tx2 = 139, ty2 = 17, aggro = 420 } },
                    { archetype = "walk_melee", tx = 145, ty = 16, stats = { maxHp = 40, moveSpeed = 130, damage = 6, cooldown = 1.3 }, patrol = { tx1 = 145, ty1 = 14, tx2 = 154, ty2 = 17, aggro = 420 } },
                    { archetype = "walk_jump_melee", tx = 169, ty = 16, stats = { maxHp = 400, moveSpeed = 165, damage = 6, cooldown = 1.3 }, patrol = { tx1 = 166, ty1 = 14, tx2 = 173, ty2 = 17, aggro = 420 }, guard = true },
                    { archetype = "walk_ranged", tx = 184, ty = 11, stats = { maxHp = 40, moveSpeed = 80, damage = 6, cooldown = 1.9, projectileSpeed = 330 }, patrol = { tx1 = 184, ty1 = 9, tx2 = 185, ty2 = 12, aggro = 420 } },
                    { archetype = "walk_melee", tx = 194, ty = 16, stats = { maxHp = 30, moveSpeed = 190, damage = 6, cooldown = 1.3 }, patrol = { tx1 = 190, ty1 = 14, tx2 = 202, ty2 = 17, aggro = 560 } },
                    { archetype = "walk_melee", tx = 200, ty = 16, stats = { maxHp = 30, moveSpeed = 190, damage = 6, cooldown = 1.3 }, patrol = { tx1 = 190, ty1 = 14, tx2 = 202, ty2 = 17, aggro = 560 } },
                    { archetype = "walk_jump_melee", tx = 197, ty = 16, stats = { maxHp = 400, moveSpeed = 190, damage = 6, cooldown = 1.3 }, patrol = { tx1 = 190, ty1 = 14, tx2 = 202, ty2 = 17, aggro = 560 }, guard = true },
                    { archetype = "walk_jump_melee", tx = 219, ty = 16, stats = { maxHp = 40, moveSpeed = 170, damage = 6, cooldown = 1.3 }, patrol = { tx1 = 217, ty1 = 14, tx2 = 222, ty2 = 17, aggro = 420 } }
                },
                tileLayout = {
                    "################################################################################################################################################################################################################################################",
                    "#.................................................................................................................................................................##...........................................................................#",
                    "#.................................................................................................................................................................##...........................................................................#",
                    "#.................................................................................................................................................................##...........................................................................#",
                    "#.................................................................................................................................................................##...........................................................................#",
                    "#.................................................................................................................................................................##...........................................................................#",
                    "#..............................................................................................................................................................................................................................................#",
                    "#..............................................................................................................................................................................................................................................#",
                    "#..............................................................................................................................................................................................................................................#",
                    "#..............................................................................................................................................................................................................................................#",
                    "#..............................................................................................................................................................................................................................................#",
                    "#..............................................................................======........................................==============............................................##......................................................#",
                    "#......................................................................................................................................................................................##......................................................#",
                    "#......................................................................................................................................................................................##......................................................#",
                    "#............................................................##........................................................................................................................##......................................................#",
                    "#...........................##...............................##........................................................................................................................##......................................................#",
                    "########################################....########.......#######...........#####################...................#############...############..........#################################################...........########.......##########",
                    "########################################....########.......#######...........#####################...................#############...############..........#################################################...........########.......##########",
                    "########################################....########.......#######...........#####################...................#############...############..........#################################################...........########.......##########",
                    "########################################....########.......#######...........#####################...................#############...############..........#################################################...........########.......##########",
                    "################################################################################################################################################################################################################################################",
                    "################################################################################################################################################################################################################################################"
                },
                platforms = {
                    { kind = "crumble", x = 1760, y = 518, w = 64, h = 12 },
                    { kind = "crumble", x = 2208, y = 518, w = 64, h = 12 },
                    { kind = "crumble", x = 2336, y = 518, w = 64, h = 12 },
                    { kind = "crumble", x = 3232, y = 518, w = 64, h = 12 },
                    { kind = "crumble", x = 3360, y = 486, w = 64, h = 12 },
                    { kind = "crumble", x = 3712, y = 518, w = 64, h = 12 },
                    { kind = "swing", pivotX = 3520, pivotY = 200, length = 300, maxAngle = 0.32, omega = 1.70, phase = 0.00, w = 88, h = 12, oneWay = true },
                    { kind = "crumble", x = 6624, y = 518, w = 64, h = 12 },
                    { kind = "crumble", x = 6752, y = 518, w = 64, h = 12 }
                },
                hazards = {
                    { kind = "lava", x = 1344, y = 592, w = 128, h = 96 },
                    { kind = "lava", x = 1776, y = 592, w = 224, h = 96 },
                    { kind = "lava", x = 2288, y = 592, w = 352, h = 96 },
                    { kind = "spike", x = 2672, y = 505, w = 24, h = 14, damage = 15 },
                    { kind = "lava", x = 3440, y = 592, w = 608, h = 96 },
                    { kind = "bounce", x = 3872, y = 506, w = 64, h = 12, angle = 285, strength = 770 },
                    { kind = "spike", x = 4080, y = 505, w = 24, h = 14, damage = 15 },
                    { kind = "lava", x = 4208, y = 592, w = 96, h = 96 },
                    { kind = "fireball", x = 4208, y = 576, rise = 190, flight = 1.1, period = 2.0, phase = 0.20 },
                    { kind = "lava", x = 4800, y = 592, w = 320, h = 96 },
                    { kind = "shifter", x = 4800, y = 528, w = 320, h = 32, dx = 0, dy = 64, time = 1.20, triggerX = 4544 },
                    { kind = "shifter", x = 5216, y = 320, w = 64, h = 128, dx = 0, dy = 128, time = 0.75, triggerX = 4896 },
                    { kind = "shifter", x = 5584, y = 560, w = 96, h = 96, dx = 0, dy = -64, time = 0.50, triggerX = 5280 },
                    { kind = "bounce", x = 5760, y = 506, w = 64, h = 12, angle = 285, strength = 760 },
                    { kind = "lava", x = 6704, y = 592, w = 352, h = 96 },
                    { kind = "fireball", x = 6688, y = 576, rise = 190, flight = 1.1, period = 2.0, phase = 0.40 },
                    { kind = "lava", x = 7248, y = 592, w = 224, h = 96 },
                    { kind = "shifter", x = 7248, y = 528, w = 224, h = 32, dx = 0, dy = 64, time = 1.00, triggerX = 7008 }
                },
                decor = {},
                chase = {
                    startX = -160, delay = 1.5, gap = 360, minSpeed = 185, maxSpeed = 300,
                    sections = {
                        { tx = 1, speed = 200 },
                        { tx = 46, speed = 206 },
                        { tx = 96, speed = 212 },
                        { tx = 141, speed = 220 },
                        { tx = 190, speed = 228 },
                    }
                },
                objective = {
                    enabled = true,
                    carrierIndex = 1,
                    startWithPlayer = true,
                    doghouse = { tx = 236, ty = 16 }
                }
            }
        },

        {
            id = "boss_charger",
            name = "Boss · The Charger",
            data = {
                playerSpawn = {
                    archetype = "walk_jump_ranged",
                    tx = 7,
                    ty = 17,
                    stats = { maxHp = 220, moveSpeed = 270, damage = 22, cooldown = 0.42 }
                },
                -- Arena: home | garden (round 1) | orchard (round 2) | yard + lair (round 3).
                -- Two-tile stumps stop a charge but can be hopped by both sides.
                enemySpawns = {
                    { archetype = "walk_melee", tx = 28, ty = 17, guard = true, stats = { maxHp = 900, moveSpeed = 110, damage = 30, cooldown = 0.8 },
                      boss = { id = "charger", areas = { { tx1 = 15, tx2 = 36 }, { tx1 = 39, tx2 = 64 }, { tx1 = 67, tx2 = 100 } }, lair = 97 } },
                },
                tileLayout = {
                    "#####################################################################################################",
                    "#...................................................................................................#",
                    "#...................................................................................................#",
                    "#...................................................................................................#",
                    "#...................................................................................................#",
                    "#...................................................................................................#",
                    "#...................................................................................................#",
                    "#...................................................................................................#",
                    "#...................................................................................................#",
                    "#.............................................====....====..........................................#",
                    "#...................................................................................................#",
                    "#...................................................................................................#",
                    "#.................=====.....=====.........====....====...====.........====.........====.............#",
                    "#...................................................................................................#",
                    "#...................................................................................................#",
                    "#...........##......................##..........................##..................................#",
                    "#...........##......................##..........................##.........^_~~_^...................#",
                    "#####################################################################################################"
                },
                platforms = {},
                hazards = {
                    { kind = "net", x = 3088, y = 496, w = 224, h = 96, channel = "A" },
                    { kind = "lever", x = 2850, y = 526, channel = "A", pulse = 4 },
                },
                decor = {
                    { kind = "hill", layer = "background", x = 240, y = 520, scale = 1.8, flip = false },
                    { kind = "hill", layer = "background", x = 900, y = 540, scale = 2.2, flip = false },
                    { kind = "tree", layer = "midground", x = 1500, y = 462, scale = 1.0, flip = false },
                    { kind = "tree", layer = "midground", x = 1900, y = 462, scale = 1.0, flip = false },
                },
                autoplayTimeLimit = 120,
                objective = { enabled = true, carrierIndex = 1, doghouse = { tx = 4, ty = 17 } },
                lure = { enabled = true, uses = 3, cooldown = 0.8, lifetime = 4, range = 620, noticeRadius = 620, flightSpeed = 1200 }
            }
        },
        {
            id = "boss_leaper",
            name = "Boss · The Leaper",
            data = {
                playerSpawn = {
                    archetype = "walk_jump_ranged",
                    tx = 7,
                    ty = 17,
                    stats = { maxHp = 220, moveSpeed = 270, damage = 22, cooldown = 0.42 }
                },
                -- Springs: always on in round 1, armed by the bell in round 2, always on
                -- but avoided in round 3.
                enemySpawns = {
                    { archetype = "walk_melee", tx = 28, ty = 17, guard = true, stats = { maxHp = 900, moveSpeed = 110, damage = 28, cooldown = 0.8 },
                      boss = { id = "leaper", areas = { { tx1 = 15, tx2 = 36 }, { tx1 = 39, tx2 = 64 }, { tx1 = 67, tx2 = 100 } }, lair = 97 } },
                },
                tileLayout = {
                    "#####################################################################################################",
                    "#...................................................................................................#",
                    "#...................................................................................................#",
                    "#...................................................................................................#",
                    "#...................................................................................................#",
                    "#...................................................................................................#",
                    "#...................................................................................................#",
                    "#...................................................................................................#",
                    "#...................................................................................................#",
                    "#...................................................................................................#",
                    "#...................................................................................................#",
                    "#...............====........====....................................................................#",
                    "#...................................................................................................#",
                    "#...................................................................................................#",
                    "#...................................................................................................#",
                    "#...........##......................##..........................##..................................#",
                    "#...........##......................##..........................##..................................#",
                    "#####################################################################################################"
                },
                platforms = {},
                hazards = {
                    { kind = "bounce", x = 688, y = 536, w = 96, h = 16, angle = 270, strength = 760, channel = "" },
                    { kind = "bounce", x = 912, y = 536, w = 96, h = 16, angle = 270, strength = 760, channel = "" },
                    { kind = "bounce", x = 1520, y = 536, w = 96, h = 16, angle = 270, strength = 760, channel = "A" },
                    { kind = "bounce", x = 1744, y = 536, w = 96, h = 16, angle = 270, strength = 760, channel = "A" },
                    { kind = "attack_switch", x = 1632, y = 400, channel = "A", pulse = 1.6 },
                    { kind = "bounce", x = 2400, y = 536, w = 96, h = 16, angle = 270, strength = 760, channel = "" },
                    { kind = "bounce", x = 2720, y = 536, w = 96, h = 16, angle = 270, strength = 760, channel = "" },
                    { kind = "net", x = 3088, y = 496, w = 224, h = 96, channel = "D" },
                    { kind = "attack_switch", x = 2944, y = 420, channel = "D", pulse = 4 },
                },
                decor = {
                    { kind = "hill", layer = "background", x = 240, y = 520, scale = 1.8, flip = false },
                    { kind = "hill", layer = "background", x = 900, y = 540, scale = 2.2, flip = false },
                    { kind = "tree", layer = "midground", x = 1632, y = 462, scale = 1.0, flip = false },
                },
                autoplayTimeLimit = 180,
                objective = { enabled = true, carrierIndex = 1, doghouse = { tx = 4, ty = 17 } },
                lure = { enabled = true, uses = 3, cooldown = 0.8, lifetime = 4, range = 620, noticeRadius = 620, flightSpeed = 1200 }
            }
        },
        {
            id = "boss_burrower",
            name = "Boss · The Burrower",
            data = {
                playerSpawn = {
                    archetype = "walk_jump_ranged",
                    tx = 7,
                    ty = 17,
                    stats = { maxHp = 220, moveSpeed = 270, damage = 22, cooldown = 0.42 }
                },
                -- Each hole has a lid on its channel: levers in round 1, echo bells in
                -- round 2, bells to shoot in round 3. Lids only stay shut briefly.
                enemySpawns = {
                    { archetype = "walk_melee", tx = 28, ty = 17, guard = true, stats = { maxHp = 900, moveSpeed = 110, damage = 28, cooldown = 0.8 },
                      boss = { id = "burrower", areas = { { tx1 = 15, tx2 = 36 }, { tx1 = 39, tx2 = 64 }, { tx1 = 67, tx2 = 100 } }, lair = 97, holes = {
                          { tx = 20, channel = "A" }, { tx = 32, channel = "B" },
                          { tx = 45, channel = "A" }, { tx = 58, channel = "B" },
                          { tx = 71, channel = "A" }, { tx = 79, channel = "B" }, { tx = 87, channel = "C" } } } },
                },
                tileLayout = {
                    "#####################################################################################################",
                    "#...................................................................................................#",
                    "#...................................................................................................#",
                    "#...................................................................................................#",
                    "#...................................................................................................#",
                    "#...................................................................................................#",
                    "#...................................................................................................#",
                    "#...................................................................................................#",
                    "#...................................................................................................#",
                    "#...................................................................................................#",
                    "#...................................................................................................#",
                    "#...................................................................................................#",
                    "#...................................................................................................#",
                    "#...................................................................................................#",
                    "#...................................................................................................#",
                    "#...........##......................##..........................##..................................#",
                    "#...........##......................##..........................##..................................#",
                    "#####################################################################################################"
                },
                platforms = {},
                hazards = {
                    { kind = "lever", x = 696, y = 526, channel = "A", pulse = 1.1 },
                    { kind = "lever", x = 936, y = 526, channel = "B", pulse = 1.1 },
                    { kind = "echo_sensor", x = 1424, y = 470, channel = "A", pulse = 1.1 },
                    { kind = "echo_sensor", x = 1840, y = 470, channel = "B", pulse = 1.1 },
                    { kind = "attack_switch", x = 2256, y = 360, channel = "A", pulse = 1.1 },
                    { kind = "attack_switch", x = 2512, y = 360, channel = "B", pulse = 1.1 },
                    { kind = "attack_switch", x = 2768, y = 360, channel = "C", pulse = 1.1 },
                    { kind = "net", x = 3088, y = 496, w = 224, h = 96, channel = "D" },
                    { kind = "echo_sensor", x = 2912, y = 470, channel = "D", pulse = 4 },
                },
                decor = {
                    { kind = "hill", layer = "background", x = 240, y = 520, scale = 1.8, flip = false },
                    { kind = "hill", layer = "background", x = 900, y = 540, scale = 2.2, flip = false },
                    { kind = "tree", layer = "midground", x = 1632, y = 462, scale = 1.0, flip = false },
                },
                autoplayTimeLimit = 180,
                objective = { enabled = true, carrierIndex = 1, doghouse = { tx = 4, ty = 17 } },
                lure = { enabled = true, uses = 3, cooldown = 0.8, lifetime = 4, range = 620, noticeRadius = 620, flightSpeed = 1200 }
            }
        },
        {
            id = "boss_swooper",
            name = "Boss · The Swooper",
            data = {
                playerSpawn = {
                    archetype = "walk_jump_ranged",
                    tx = 7,
                    ty = 17,
                    stats = { maxHp = 220, moveSpeed = 270, damage = 22, cooldown = 0.42 }
                },
                -- One sturdy hedgehog per area: a nuisance to you and an obstacle to it.
                -- They ignore the bone and cannot hop the stumps between areas.
                enemySpawns = {
                    { archetype = "fly_melee", tx = 28, ty = 9, guard = true, stats = { maxHp = 900, moveSpeed = 110, damage = 28, cooldown = 0.8 },
                      boss = { id = "swooper", areas = { { tx1 = 15, tx2 = 36 }, { tx1 = 39, tx2 = 64 }, { tx1 = 67, tx2 = 100 } }, lair = 97 } },
                    { archetype = "walk_melee", tx = 24, ty = 17, guard = true, ignoresBone = true, stats = { maxHp = 900, moveSpeed = 110, damage = 2, cooldown = 2.4 }, patrol = { tx1 = 16, ty1 = 17, tx2 = 35, ty2 = 17, aggro = 520, aggroCooldown = 8 } },
                    { archetype = "walk_melee", tx = 54, ty = 17, guard = true, ignoresBone = true, stats = { maxHp = 900, moveSpeed = 110, damage = 2, cooldown = 2.4 }, patrol = { tx1 = 40, ty1 = 17, tx2 = 63, ty2 = 17, aggro = 520, aggroCooldown = 8 } },
                    { archetype = "walk_melee", tx = 80, ty = 17, guard = true, ignoresBone = true, stats = { maxHp = 900, moveSpeed = 110, damage = 2, cooldown = 2.4 }, patrol = { tx1 = 68, ty1 = 17, tx2 = 88, ty2 = 17, aggro = 520, aggroCooldown = 8 } },
                },
                tileLayout = {
                    "#####################################################################################################",
                    "#...................................................................................................#",
                    "#...................................................................................................#",
                    "#...................................................................................................#",
                    "#...................................................................................................#",
                    "#...................................................................................................#",
                    "#...................................................................................................#",
                    "#...................................................................................................#",
                    "#...................................................................................................#",
                    "#...................................................................................................#",
                    "#...................................................................................................#",
                    "#...........................................====.....====...........................................#",
                    "#...................................................................................................#",
                    "#...................................................................................................#",
                    "#...................................................................................................#",
                    "#...........##......................##..........................##..................................#",
                    "#...........##......................##..........................##..................................#",
                    "#####################################################################################################"
                },
                platforms = {},
                hazards = {
                    { kind = "net", x = 3088, y = 464, w = 224, h = 160, channel = "A" },
                    { kind = "plate", x = 2880, y = 538, w = 64, h = 12, channel = "A", pulse = 3 },
                },
                decor = {
                    { kind = "hill", layer = "background", x = 240, y = 520, scale = 1.8, flip = false },
                    { kind = "hill", layer = "background", x = 900, y = 540, scale = 2.2, flip = false },
                    { kind = "tree", layer = "midground", x = 1632, y = 462, scale = 1.0, flip = false },
                },
                autoplayTimeLimit = 180,
                objective = { enabled = true, carrierIndex = 1, doghouse = { tx = 4, ty = 17 } },
                lure = { enabled = true, uses = 3, cooldown = 0.8, lifetime = 4, range = 620, noticeRadius = 620, flightSpeed = 1200 }
            }
        },

}
