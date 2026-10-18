"""The cozy palette. Every sprite uses only these colours (plus automatic outlines).
Warm, slightly desaturated: paddy greens, river blues, earth, thatch gold, saffron."""
from pixel import hexc

P = {
    # outline / ink
    "ink": hexc("3d2b2e"), "shadow": hexc("2a1d20", 70),
    # people
    "skin": hexc("d9a57a"), "skin_sh": hexc("b98060"), "blush": hexc("e8866f"),
    "eye": hexc("33242a"), "hair": hexc("2f2328"), "hair_hl": hexc("554450"),
    "grey": hexc("cfc8c4"), "grey_hl": hexc("ece6e1"),
    "krama": hexc("c4534a"), "krama_lt": hexc("f3e3cf"),
    # Village krama are mostly blue-and-white checks (natural indigo); red-and-white
    # gingham is avoided for villagers because of its Khmer Rouge-era association.
    "krama_blue": hexc("4f6fa0"), "krama_brown": hexc("9b5a3c"),
    "tile_orange": hexc("d9773f"), "tile_orange_dk": hexc("b35e2e"), "tile_green": hexc("5f9a6a"),
    "tile_green_dk": hexc("4a7d55"), "plaster": hexc("f1e6cf"), "plaster_dk": hexc("d6c6a6"),
    "sandstone": hexc("c9b99c"), "sandstone_dk": hexc("a3937a"), "sandstone_lt": hexc("e0d3b8"),
    "sandstone_xd": hexc("7e705c"),
    "gold": hexc("e3b04b"), "gold_dk": hexc("b5842f"), "gold_lt": hexc("f6d98a"),
    "lacquer": hexc("3b2420"), "lacquer_dk": hexc("2a1816"), "lacquer_lt": hexc("553530"),
    # grass & plants
    "g1": hexc("8cbf63"), "g2": hexc("74a855"), "g3": hexc("a9d47a"), "g4": hexc("5e8f49"),
    "j1": hexc("5f9a50"), "j2": hexc("4e8545"), "j3": hexc("78b262"), "j4": hexc("3e6e3c"),
    "leaf": hexc("5f9a4e"), "leaf_dk": hexc("44773f"), "leaf_lt": hexc("8dc06a"), "leaf_xl": hexc("b5dc8a"),
    "canopy": hexc("4a8448"), "canopy_dk": hexc("356438"), "canopy_lt": hexc("6aa45a"),
    # earth
    "path": hexc("dcbc8c"), "path_dk": hexc("c6a273"), "path_lt": hexc("ebd3a8"),
    "sand": hexc("ead5a6"), "sand_dk": hexc("d6bb88"), "sand_lt": hexc("f5e6c4"),
    "soil": hexc("a8794e"), "soil_dk": hexc("8a603d"), "soil_lt": hexc("c0925f"),
    "wet": hexc("74503a"), "wet_dk": hexc("5c3e2e"), "wet_lt": hexc("8d654a"),
    "bund": hexc("b9946a"),
    # water
    "w1": hexc("6cb2d4"), "w2": hexc("5a9fc4"), "w3": hexc("a7dcef"), "w4": hexc("4a88b0"),
    "paddy": hexc("8cc2a6"), "paddy_dk": hexc("76ad92"), "paddy_lt": hexc("b4dfc7"),
    # wood, thatch, stone
    "wood": hexc("a8714a"), "wood_dk": hexc("845537"), "wood_lt": hexc("c48d5e"), "wood_xd": hexc("5f3d2b"),
    "thatch": hexc("e6bd6a"), "thatch_dk": hexc("c99a4b"), "thatch_xd": hexc("a67a38"), "thatch_lt": hexc("f5d993"),
    "palmleaf": hexc("cdb27a"), "palmleaf_dk": hexc("b0955e"),
    "stone": hexc("b3aea4"), "stone_dk": hexc("928c84"), "stone_lt": hexc("d3cfc6"),
    "laterite": hexc("c2805c"), "laterite_dk": hexc("9e6447"), "moss": hexc("7aa45a"),
    "bamboo": hexc("a9c55e"), "bamboo_dk": hexc("82a046"), "bamboo_lt": hexc("cfe28a"),
    "trunk": hexc("8f6a50"), "trunk_dk": hexc("6f5040"),
    "bark": hexc("b7a58c"), "bark_dk": hexc("8f7f6a"), "bark_lt": hexc("d2c4ab"),   # pale dipterocarp bark
    "litter": hexc("b98a4e"), "litter_dk": hexc("8e6740"),                          # fallen leaves
    # accents
    "pink": hexc("ee9ab0"), "yellow": hexc("f4d265"), "white": hexc("f7f1e3"), "purple": hexc("b08ad1"),
    "orange": hexc("ee9a52"), "red": hexc("d0584f"), "fire": hexc("f7a943"), "fire_lt": hexc("ffe28a"),
    "lotus": hexc("f2a7bd"), "saffron": hexc("e9a13b"), "clay": hexc("b8643f"), "clay_dk": hexc("944d31"),
    "cream": hexc("f4e8cc"), "black_pig": hexc("5a4136"), "pig_dk": hexc("44302a"), "pig_lt": hexc("75574a"),
    "dog": hexc("d1a066"), "dog_dk": hexc("ad7f4c"), "feather": hexc("6f5646"), "feather_dk": hexc("54402f"),
    "beak": hexc("eeb04a"), "comb": hexc("d9534f"), "hen": hexc("f1e7d2"), "hen_dk": hexc("d9ccb1"),
    "rooster": hexc("c7743b"), "rooster_dk": hexc("a35b2a"),
    "buffalo": hexc("5d5a63"), "buffalo_dk": hexc("46434b"), "buffalo_lt": hexc("7a7781"), "horn": hexc("d9cdb4"),
    "elephant": hexc("8e8a90"), "elephant_dk": hexc("6f6b72"), "elephant_lt": hexc("aaa6ab"),
    "fish": hexc("9fb4bf"), "fish_dk": hexc("7a909c"), "fish_lt": hexc("d7e4ea"),
    "rice_gold": hexc("ecc865"), "rice_gold_dk": hexc("cfa847"), "corn": hexc("f2cf54"), "corn_dk": hexc("d6a93a"),
}

# Clothes per villager: (shirt, shirt shade, lower, lower shade)
CLOTHES = {
    "dara": ("efe0bd", "d3bf96", "4a5e7a", "3b4c63"),
    "grandma": ("f4efe4", "d9d0c0", "5a3f5e", "47314b"),
    "mother": ("6f9ccc", "5880ad", "9a4f62", "7e3e50"),
    "father": ("d8c49a", "bba57a", "4d4538", "3c362c"),
    "trader": ("e8954f", "c97a3a", "4f8a5c", "3f7049"),
    "mekhum": ("f5f2ea", "d8d3c7", "35406b", "2a3356"),
    "vannak": ("7aa6c9", "5f8aae", "8a6a45", "6f5436"),
    "ta_mao": ("8a6f52", "6f5940", "3a3328", "2c271f"),
    "chanthy": ("e07a8a", "c46374", "c9a03c", "a8832c"),
    "kid_boy": ("f0c25c", "d4a744", "3f5f8a", "334d73"),
    "kid_girl": ("9ccf8a", "80b36f", "b05a6a", "8f4655"),
    # village families
    "phalla": ("c9b38a", "ad976f", "6b4f8a", "57406f"),     # weaver
    "sok": ("8f6b4a", "735539", "3a3a48", "2d2d39"),        # farmer
    "sreymom": ("f0d9a8", "d4bd8a", "3f7a6a", "336356"),    # at the well
    "pich": ("f2a9b8", "d68d9c", "8a5a8a", "704870"),       # village girl
    "bora": ("9fc4e0", "83a8c4", "6b5236", "57432c"),       # village boy
    "monk": ("e9a13b", "c98226", "e9a13b", "c98226"),       # saffron robe
    # the southern hamlet and the lake village
    "chea": ("d9cfb8", "bdb39b", "4a4038", "3a322b"),       # old rice farmer
    "nary": ("e3b95a", "c79e44", "7a4a3a", "623b2e"),       # young farmer's wife
    "rith": ("5f8f9f", "4b7584", "3b4a5a", "2f3b48"),       # fisherman
    "mealea": ("d97a5a", "bb6246", "3f6a5a", "33574a"),     # fish seller at the lake market
    "samnang": ("e8d06a", "ccb452", "5a6f8a", "485a72"),    # fisherman's boy
    # Battambang
    "kosal": ("b5c98f", "99ad74", "4a4a5a", "3a3a48"),      # west-bank neighbour
    "sophea": ("8fb8d9", "749cbd", "8a4a5a", "703b48"),     # market woman
    "lim": ("f2efe6", "d6d2c6", "2f3a4a", "252e3b"),        # rice merchant at the mill
    # travellers
    "heng": ("6f8fb0", "57748f", "3d3a4a", "302d3a"),       # the peddler who comes every seventh day
}

# Which villagers are children (shorter sprite sheets)
CHILDREN = {"kid_boy", "kid_girl", "pich", "bora", "samnang"}
