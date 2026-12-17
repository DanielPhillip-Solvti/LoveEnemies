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
                    { archetype = "walk_jump_melee", tx = 49, ty = 19, stats = { maxHp = 80, moveSpeed = 195, damage = 17, cooldown = 0.68 } },
                    { archetype = "jump_melee", tx = 14, ty = 19, stats = { maxHp = 70, moveSpeed = 190, damage = 17, cooldown = 0.68 } },
                    { archetype = "jump_ranged", tx = 16, ty = 12, stats = { maxHp = 62, moveSpeed = 190, damage = 10, cooldown = 0.95 } },
                    { archetype = "walk_jump_ranged", tx = 41, ty = 10, stats = { maxHp = 65, moveSpeed = 195, damage = 10, cooldown = 0.95 } },
                    { archetype = "walk_melee", tx = 36, ty = 19, stats = { maxHp = 85, moveSpeed = 165, damage = 17, cooldown = 0.68 } },
                    { archetype = "fly_melee", tx = 23, ty = 5, stats = { maxHp = 60, moveSpeed = 180, damage = 16, cooldown = 0.7 } },
                    { archetype = "fly_ranged", tx = 47, ty = 6, stats = { maxHp = 55, moveSpeed = 180, damage = 9, cooldown = 0.98 } }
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

}
