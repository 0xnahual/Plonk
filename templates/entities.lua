return {
    player = {
        w = 32, h = 48,
        components = {
            sprite = { image = "assets/sprites/player.png" },
            health = { current = 100, max = 100 },
            physics = { gravity = true, speed = 200, jump = -400 },
            tags = { "player" },
        }
    },
    slime = {
        w = 24, h = 24,
        components = {
            sprite = { image = "assets/sprites/slime.png" },
            health = { current = 30, max = 30 },
            ai = { behavior = "patrol", patrol_range = 100 },
            tags = { "enemy" },
        }
    },
    bat = {
        w = 20, h = 20,
        components = {
            sprite = { image = "assets/sprites/bat.png" },
            health = { current = 20, max = 20 },
            ai = { behavior = "fly", patrol_range = 150 },
            tags = { "enemy", "flying" },
        }
    },
    coin = {
        w = 16, h = 16,
        components = {
            sprite = { image = "assets/sprites/coin.png" },
            pickup = { value = 10, type = "coin" },
            tags = { "collectible" },
        }
    },
    chest = {
        w = 32, h = 28,
        components = {
            sprite = { image = "assets/sprites/chest.png" },
            loot = { contents = "random", opened = false },
            tags = { "interactable" },
        }
    },
    platform = {
        w = 96, h = 16,
        components = {
            sprite = { image = "assets/sprites/platform.png" },
            solid = { one_way = false },
            tags = { "solid" },
        }
    },
    spike = {
        w = 32, h = 16,
        components = {
            sprite = { image = "assets/sprites/spike.png" },
            damage = { amount = 50, type = "instant" },
            tags = { "hazard" },
        }
    },
}
