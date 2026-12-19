# Credits

## How the images are made

All images in the game are generated with Asset House using Nano Banana 3 (Google AI Studio API). Claude Code drives Asset House through its `asset-house.cmd` command line: it queues the generations, picks the model and exports the files. Each section below records the date, prompts and style for one batch.

## Illustrated art (`assets/images/`)

Generated on 2026-12-13 with Nano Banana 3 (Google AI Studio API), driven through Asset House. Prompts are original and written for Tile Toy; no third-party artwork was used as input. The star icon served as a style reference for the other icons.

| File | Subject |
|---|---|
| `home_scene.webp` | Desk scene for Home, made again on 2026-12-18 (see the next section) |
| `icon_home.png`, `icon_journey.png`, `icon_daily.png`, `icon_photos.png`, `icon_toybox.png`, `icon_shop.png` | Tab bar and Home icons |
| `icon_star.png`, `icon_hint.png`, `icon_undo.png`, `icon_streak.png`, `icon_streak_freeze.png`, `icon_lock.png` | Reward and action icons |
| `logo_tile_toy.png` | Tile Toy logo, 1024x1024 PNG with a transparent background, for the share image |

The hand pointer of the First Game (`icon_hand.png`) was generated on 2026-12-16 (Nano Banana 3 with transparency on, 1:1, 1K), with the star icon as the style reference. The first batch showed the palm; the second batch asked for the back of the hand, and the picked candidate is the one without a wrist cuff. It is 64 px at 1x, with 2x and 3x variants. Prompt: "A single cute 3D-style hand pointer icon for a mobile puzzle game UI, seen from the back of the hand: the back of the hand and the knuckles face the viewer, the palm is hidden, the thumb is tucked at the side. A chunky rounded cartoon hand with the index finger pointing straight up and the other fingers curled down into a soft fist, soft puffy volume, honey yellow (#F6C445) body with a darker golden-amber (#D99E1B) underside edge, soft light from the top-left, gentle highlight on the upper left. Warm cozy casual style, soft material like plastic toy. Same art style, lighting and level of detail as the reference image. No outline stroke, no text, no shadow on the ground, centered, fully transparent background."

The logo was generated on 2026-12-15 (Nano Banana 3 with transparency on, 1:1, 1K), picked from 3 candidates (the one in a square brown frame). It has no 2x or 3x variants. The app icons (`android/app/src/main/res/mipmap-*/ic_launcher.png`, `ios/Runner/Assets.xcassets/AppIcon.appiconset/`) are this logo on the cream page color, resized. Prompt: "Tile Toy game logo, the wordmark 'Tile Toy' in chunky rounded soft 3D clay toy letters, warm honey yellow (#F6C445) letters with a darker honey (#D99E1B) edge and cocoa brown (#4A3626) accents, sitting on a small cluster of sliding puzzle tiles with one tile missing. Centered, flat front view, clean isolated logo on a fully transparent background, no shadow on the ground, no extra text, no characters from existing media."

Variants: 1x in `assets/images/`, 2x in `2.0x/`, 3x in `3.0x/`, resized from the 1024 px originals. The desk scene has no variants (next section).

License: commercial use is allowed. The Google AI Studio terms (https://aistudio.google.com/docs/terms, checked 2026-12-15) state that AI Studio and the Gemini API are meant for developers building with Google AI models for professional or business purposes, not for consumer use. Asset House only calls this API with our own key.

## Room backgrounds and the desk scene (`assets/images/backgrounds/`, `assets/images/home_scene.webp`)

Generated on 2026-12-18 with Nano Banana 3 (Google AI Studio API), driven through Asset House. Prompts are original and written for Tile Toy; no third-party artwork was used as input. License: see above. The layout rules and the reasons behind them are in [design/backgrounds.md](design/backgrounds.md).

Desk scene: 21:9 at 2K (3059x1311), saved as WebP (quality 88) at that size, with no 2x or 3x variants. Round 1 used the earlier Home scene as the reference image and gave the right style with the props too far out; round 2 used the best round 1 picture as the style reference and a flat layout guide (plain wood with a cup shape and a plant shape where the props belong) as a second reference. The second of four round 2 candidates was picked. Round 2 prompt: "A wide view of the top of a light honey wooden study desk, seen from the front and slightly above, soft daylight from the top-left, fine wood grain running from left to right. Only two small props: a small terracotta pencil cup with three colored pencils and a small cream pot with a round green leafy plant. Place them exactly where the shapes are in the second reference image, at exactly that size and no bigger; use that image only for the layout, not for its flat style. The center of the desk is empty and softly lit, and everything apart from the two props is plain wood that continues to all four edges. Soft 3D clay toy illustration, rounded chunky shapes, smooth matte clay texture, warm honey and cream palette, gentle soft lighting. Same art style, wood, materials and lighting as the first reference image. No text, no writing, no logos, no people, no hands, no characters from existing media."

Room backgrounds: 3:4 at 1K (864x1152), two or three candidates each. `background_03` has the desk scene as its reference image; the other six have `background_03`. Each prompt is `<room>. <moment>. <style> <reference sentence>`:

- Room: "The inside of a cozy study room seen from just behind a wooden desk, looking toward a large window with sheer white curtains tied back at both sides and a cushioned window seat, in the middle of the far wall, a pale wooden bookshelf with books and small plants on the left wall, a hanging plant and a round paper lamp near the window, a soft armchair with a knitted blanket on the right, a light rug on the floor"
- Style: "Soft 3D clay toy illustration, rounded chunky shapes, smooth matte clay texture, warm honey and cream palette with soft pastel accents, gentle soft lighting. Bright, airy, high-key image: light cream walls, pale honey wood, a light floor, no dark areas, no deep shadows, no black. Full-frame interior with no people and no animals. No text, no writing, no logos, no characters from existing media."
- Reference sentence for `background_03`: "Same art style, wood, materials and palette as the reference image, which shows the top of the desk this room is seen from."
- Reference sentence for the other six: "Same room, same camera angle, same furniture and same layout as the reference image; only the light, the weather and the view outside the window change."

| File | Moment | Tint |
|---|---|---|
| `background_01.webp` | Early morning: soft pale mist outside the window, cool cream and pale blue light | `#C4D3E6` |
| `background_02.webp` | Morning: bright sun streaming through the window and the sheer curtains, warm stripes of light on the floor and the armchair | `#FFE2A0` |
| `background_03.webp` | Noon: a clear blue sky with white puffy clouds and green treetops outside, bright even daylight | `#BFE0F5` |
| `background_04.webp` | Rainy afternoon: light rain drops on the window glass, soft grey-blue overcast light, the room still bright and cozy | `#AEBBCB` |
| `background_05.webp` | Just after the rain: a soft rainbow in the sky outside, wet green leaves sparkling, fresh bright light | `#C2E8CF` |
| `background_06.webp` | Late afternoon: golden sunlight falling across the bookshelf, long soft warm light | `#F8C27A` |
| `background_07.webp` | Sunset: a peach and pink sky outside the window, a warm glow in the room, the round paper lamp switched on | `#F6ACA6` |

Export: kept at 864 px wide, Gaussian blur of radius 2 px, blended 35% toward the tint of its moment, saved as WebP (quality 90). The sharp originals stay in Asset House.

## Quick play picture (`assets/images/quick/quick_play.webp`)

Generated on 2026-12-19 with Nano Banana 3 (Google AI Studio API), driven through Asset House, 1:1 at 1K (1024x1024), then saved as WebP (quality 88). The prompt is original and written for Tile Toy; `journey_01.webp` served as the style reference. It is the picture of Quick play and the First Game. License: see above. The picture is a patchwork of differently colored fields seen from above, with no plain sky, so that the tiles of a 5x5 board tell apart. The first of 4 candidates (canvas `quick_play` in the project `tile_toy_journey`) was picked.

Prompt: "A cute red and yellow hot air balloon floating above a patchwork countryside seen from high above, the whole frame filled edge to edge with large clearly different color areas: green meadows, golden wheat fields, pink flower fields, purple lavender rows, a winding blue river across the diagonal, a turquoise lake, orange rooftops of a small village, a red barn, round trees. Few small objects, no plain empty sky anywhere, every part of the picture has its own color. Soft 3D clay toy illustration, rounded chunky shapes, smooth matte clay texture, warm honey and cream palette with colorful accents, gentle soft lighting, shallow depth of field. Same art style, lighting and level of detail as the reference image. No text, no logos, no characters from existing media."

## Journey images (`assets/images/journey/`)

Generated on 2026-12-15 with Nano Banana 3 (Google AI Studio API), driven through Asset House, 1:1 at 1K (1024x1024), then saved as WebP (quality 88). Prompts are original and written for Tile Toy; no third-party artwork was used as input. Within an album, the first image is the style reference for the others. License: see above.

Every prompt is `<subject>, <style>`, with the style text below.

Style, album Animals: "soft 3D clay toy illustration, rounded chunky shapes, smooth matte clay texture, warm honey and cream palette with colorful accents, gentle soft lighting, shallow depth of field. Same art style, lighting and level of detail as the reference image. Full-frame scene with distinct details in every part of the image. No text, no logos, no characters from existing media." `journey_01` has no reference image and uses its own prompt, which ends with the same constraints.

### Animals (`journey_01` to `journey_08`)

| File | Subject prompt |
|---|---|
| `journey_01.webp` | A cute red fox sitting in an autumn forest clearing, with fallen leaves, mushrooms, tree trunks, bushes and a small stream |
| `journey_02.webp` | A cute giant panda sitting in a bamboo grove, with bamboo stalks, ferns, stones and a small pond |
| `journey_03.webp` | A cute owl perched on a mossy branch at dusk, with a crescent moon, fireflies, leaves and distant tree silhouettes |
| `journey_04.webp` | A cute penguin waddling on an icy shore, with snow drifts, ice blocks, a frozen pond, small fish and a pale pink sky |
| `journey_05.webp` | A cute elephant standing on the savanna at golden hour, with an acacia tree, tall grass, rocks, a watering hole and birds |
| `journey_06.webp` | A cute colorful parrot on a jungle branch, with large tropical leaves, orchids, vines, fruit and a waterfall behind |
| `journey_07.webp` | A cute white rabbit sitting in a flower meadow, with wildflowers, butterflies, a wooden fence, a windmill far away and clouds |
| `journey_08.webp` | A cute sea turtle swimming over a shallow coral reef, with corals, seaweed, small fish, shells, starfish and sun rays through the water |

### Food (`journey_09` to `journey_16`)

Style: "soft 3D clay toy illustration, rounded chunky shapes, smooth matte clay texture, warm honey and cream palette with colorful accents, gentle soft lighting, shallow depth of field. Same art style, lighting and level of detail as the reference image. Full-frame scene with distinct details in every part of the image, props and food filling the whole frame with no large empty areas. No text, no logos, no characters from existing media." `journey_09` has no reference image and uses its own prompt, which has the same style text without the sentence about the reference image and without the "props and food filling" clause. Each of `journey_10` to `journey_16` is `<subject>. <style>`.

| File | Subject prompt |
|---|---|
| `journey_09.webp` | A cozy wooden table seen from above at a slight angle, set with a platter of sushi rolls and nigiri, chopsticks, a small bowl of soy sauce, pickled ginger, wasabi, a cup of green tea and a folded cloth napkin |
| `journey_10.webp` | A rustic pizza with melted cheese, tomato slices and basil leaves on a wooden board, on a red and white checkered tablecloth, with a bowl of olives, a cheese wedge, cherry tomatoes, a small herb pot and a glass of lemonade |
| `journey_11.webp` | A big bowl of Vietnamese pho with rice noodles, sliced beef, green onions and herbs, on a table with a plate of fresh basil and bean sprouts, lime wedges, red chilies, a bowl of dipping sauce and chopsticks and a spoon |
| `journey_12.webp` | A tall stack of fluffy pancakes with butter, maple syrup and fresh berries, beside a cup of coffee, a jug of syrup, a bowl of strawberries and blueberries, a sliced banana, a jar of honey and a linen napkin |
| `journey_13.webp` | A colorful fruit market stall with woven baskets of apples, oranges, strawberries, grapes, pears, watermelon slices and bananas, under a striped awning, with a wooden crate and a hanging scale |
| `journey_14.webp` | A dessert table with pastel cupcakes, colorful macarons, a slice of layered cake with cream and cherry, a tiered stand, donuts with sprinkles and a teapot with cups |
| `journey_15.webp` | A picnic scene with a wicker basket, crusty bread, cheese, bunches of grapes, a jar of jam, a thermos, apples and a checkered blanket on green grass with a few flowers |
| `journey_16.webp` | A cozy bakery shelf with golden croissants, baguettes, round bread loaves, cinnamon rolls, a pie with lattice crust, wheat stalks in a vase and a small chalk-free wooden shelf background |

### Landscapes (`journey_17` to `journey_24`)

Style: "soft 3D clay toy illustration, rounded chunky shapes, smooth matte clay texture, warm honey and cream palette with colorful accents, gentle soft lighting, shallow depth of field. Same art style, lighting and level of detail as the reference image. Full-frame scene with distinct details in every part of the image, with no large empty areas. No text, no logos, no characters from existing media." `journey_17` has no reference image and uses its own prompt, which has the same style text without the sentence about the reference image and without the "with no large empty areas" clause. Each of `journey_18` to `journey_24` is `<subject>. <style>`, with `journey_17` as the reference image. The first `journey_24` (a camping scene) was dropped because its layout was too close to `journey_23`.

| File | Subject prompt |
|---|---|
| `journey_17.webp` | A snowy mountain village landscape with small wooden cabins with glowing windows, pine trees covered in snow, a frozen lake with skaters footprints, a winding path, a stone bridge and snow-capped peaks under a soft pink and golden dawn sky |
| `journey_18.webp` | A tropical beach landscape with palm trees, turquoise water, wooden boats, rocks, tide pools, shells, a small beach hut with a hammock and a sunny sky with puffy clouds |
| `journey_19.webp` | A desert canyon landscape at sunset with red rock mesas and arches, tall cacti, a winding dry riverbed, desert flowers, scattered boulders and an orange and purple sky |
| `journey_20.webp` | A Japanese garden landscape in spring with blooming cherry blossom trees, a red pagoda, a pond with koi fish and lily pads, a stone arched bridge, lanterns and falling petals |
| `journey_21.webp` | Terraced rice fields on green hills with morning mist, small stilt houses with thatched roofs, a river, bamboo groves, rows of young rice plants and distant layered mountains |
| `journey_22.webp` | A lavender field countryside with rolling purple hills, a stone farmhouse, a row of tall cypress trees, a winding dirt road, sunflowers, hay bales and a bright blue sky |
| `journey_23.webp` | An alpine lake valley in summer with a wooden dock, a rowboat, pine forests, wildflower meadows, a waterfall and tall green mountains with snowy tops reflected in the lake |
| `journey_24.webp` | A night seascape with a striped lighthouse on a rocky cliff beaming light across the water, a small seaside village with glowing windows, a sailboat on rolling waves, sea rocks with foam, a starry sky with a crescent moon and soft aurora ribbons, glowing jellyfish-like lanterns floating on the water |

### Festivals (`journey_25` to `journey_32`)

Style: "soft 3D clay toy illustration, rounded chunky shapes, smooth matte clay texture, warm honey and cream palette with colorful accents, gentle soft lighting, shallow depth of field. Same art style, lighting and level of detail as the reference image. Full-frame scene with distinct details in every part of the image, with no large empty areas. No text, no writing, no logos, no characters from existing media." `journey_25` has no reference image and uses its own prompt, which has the same style text without the sentence about the reference image, and with "No text, no logos" instead of "No text, no writing, no logos". Each of `journey_26` to `journey_32` is `<subject>. <style>`, with `journey_25` as the reference image. The first `journey_26` (a Mid-Autumn street) was dropped because its layout was too close to `journey_31`.

| File | Subject prompt |
|---|---|
| `journey_25.webp` | A Vietnamese Lunar New Year (Tet) scene in a cozy home courtyard and living room entrance: blooming yellow apricot blossom branches in a large vase, pink peach blossom branches, a kumquat tree with orange fruits, a tray with banh chung square rice cakes, candied fruits and red envelopes, red paper lanterns, plain red decorations with no writing, a low wooden table with tea, and warm golden sunlight |
| `journey_26.webp` | A Mid-Autumn Festival picnic on a grassy hilltop at night under a huge glowing full moon, with a woven mat holding a tray of round and square mooncakes, a teapot with cups, pomelos and persimmons, a big star-shaped paper lantern, rabbit-shaped and fish-shaped lanterns, children sitting and holding lanterns, a lion dance head resting on the grass, fireflies, a banyan tree with hanging lanterns and a distant village with warm lights in the valley |
| `journey_27.webp` | A cozy Christmas living room with a tall decorated fir tree with warm lights and ornaments, wrapped gifts, a stone fireplace with stockings, a plate of gingerbread cookies, a window showing falling snow, a knitted rug and garlands on the walls |
| `journey_28.webp` | A Halloween neighborhood at dusk with a crooked cute haunted house, carved glowing jack-o-lanterns, a witch hat, candy buckets, friendly cartoon ghosts, bats in a purple and orange sky, spider webs, a graveyard fence and autumn leaves |
| `journey_29.webp` | A Diwali festival evening with rows of glowing clay oil lamps on steps and windowsills, a colorful rangoli pattern on the ground, marigold flower garlands, plates of Indian sweets, hanging star lanterns and fireworks in a twilight sky over a decorated house |
| `journey_30.webp` | A Japanese summer festival at night with food stalls selling takoyaki, candy apples and goldfish scooping, rows of red and white paper lanterns, a wooden shrine gate, a taiko drum, children in colorful summer kimono and fireworks blooming in the sky |
| `journey_31.webp` | A river lantern festival at night in an old riverside town, with floating colorful silk lanterns on the water, small boats with lanterns, old yellow houses with hanging lanterns along the bank, a wooden bridge and a starry sky |
| `journey_32.webp` | A fairground carnival in the evening with a Ferris wheel, a colorful carousel, striped tents, balloons, cotton candy and popcorn stands, a bumper car area, string lights and confetti under a pink and purple sky |

### Cities (`journey_33` to `journey_40`)

Style: "soft 3D clay toy illustration, rounded chunky shapes, smooth matte clay texture, warm honey and cream palette with colorful accents, gentle soft lighting, shallow depth of field. Same art style, lighting and level of detail as the reference image. Full-frame scene with distinct details in every part of the image, with no large empty areas. No text, no writing, no logos, no characters from existing media." `journey_33` has no reference image and uses its own prompt, which has the same style text without the sentence about the reference image. Each of `journey_34`, `journey_36`, `journey_37`, `journey_38` and `journey_40` is `<subject>. <style>`, with `journey_33` as the reference image. `journey_35` and `journey_39` were generated without any reference image, because the reference made their layout too close to `journey_33`; their style text is the same minus the sentence about the reference image. The first versions of `journey_35` and `journey_39` were dropped for that reason. The two final images look less like clay than the rest of the album.

| File | Subject prompt |
|---|---|
| `journey_33.webp` | An old European town square seen from slightly above on a sunny morning, with tall narrow colorful townhouses with shutters and flower boxes, a cobblestone square with a fountain, cafe tables with umbrellas, a clock tower, a stone bridge over a small canal, bicycles, flower stalls, pigeons and market stalls with fruit |
| `journey_34.webp` | A modern city skyline at golden hour seen from across a wide river, with glass skyscrapers of different shapes, a suspension bridge, ferries and sailboats on the water, a riverside park with trees and joggers, rooftop gardens, a train crossing a viaduct and a few puffy clouds |
| `journey_35.webp` | A low-angle view straight down a long canal in a Venice-style city at sunset, with tall ochre, terracotta and rust-red buildings with arched windows and wooden balconies on both sides, gondolas with gondoliers in the foreground, one big stone arched bridge crossing the canal in the middle distance, striped mooring poles, hanging laundry, potted geraniums, a domed church far away at the end of the canal and a glowing orange sky reflected in the water |
| `journey_36.webp` | A busy Hanoi-style old quarter street in the morning, narrow tall tube houses with balconies and tangled overhead wires, street vendors with fruit baskets and shoulder poles, motorbikes and bicycles, plastic stools with a tea stall, trees with green leaves, a cyclo and shop awnings |
| `journey_37.webp` | A white and blue Mediterranean hillside town above the sea, with stacked whitewashed cube houses, blue domes, stone steps, bougainvillea flowers, narrow alleys, a windmill, small boats in the bay and a bright blue sky |
| `journey_38.webp` | An isometric bird's-eye view of a city district with city blocks, a central park with a pond, a tram line, bridges, a stadium, a train station, apartment towers, small shops, crossing roads with tiny cars and people and a river at the edge |
| `journey_39.webp` | A long rainy evening avenue in a big city seen from street level, with tall red brick apartment buildings with fire escapes and lit windows, a yellow tram on tracks, steam rising from a manhole, people with colorful umbrellas, a corner flower stand, a lit diner window, a newsstand without text, wet pavement with warm reflections, puddles and a dark teal and amber twilight sky |
| `journey_40.webp` | A Moroccan-style medina market with sand-colored buildings, arched doorways, domes, a lively souk with spices in cone piles, colorful rugs and lamps, tiled fountain courtyard, palm trees, rooftops with terraces and a warm sunset sky |

## Daily images (`assets/images/daily/`)

Generated on 2026-12-15 with Nano Banana 3 (Google AI Studio API), driven through Asset House, 1:1 at 1K (1024x1024), then saved as WebP (quality 88). Prompts are original and written for Tile Toy; no third-party artwork was used as input. The 30 images are the Daily Puzzle pool. License: see above.

Style: "soft 3D clay toy illustration, rounded chunky shapes, smooth matte clay texture, warm honey and cream palette with colorful accents, gentle soft lighting, shallow depth of field. Same art style, lighting and level of detail as the reference image, but a completely different scene and layout. Full-frame scene with distinct details in every part of the image, with no large empty areas. No text, no writing, no logos, no characters from existing media."

- `daily_01` has no reference image. Its prompt is `<subject>, <style>` with the same style text minus the sentence about the reference image.
- `daily_03`, `daily_05`, `daily_09` and `daily_11` to `daily_30` are `<subject>. <style>`, with `daily_01` as the reference image.
- `daily_02`, `daily_04`, `daily_06`, `daily_07`, `daily_08` and `daily_10` were generated a second time, because the first versions looked too much like `daily_01` (a brown wood room with shelves). They use `daily_17` as the reference image and this style text: "soft 3D clay toy illustration, rounded chunky shapes, smooth matte clay texture, gentle soft lighting, shallow depth of field. Same art style, lighting and level of detail as the reference image, but a completely different scene, layout and color palette. Full-frame scene with distinct details in every part of the image, with no large empty areas. No cats or other animals, no text, no writing, no logos, no characters from existing media." The subject of these six includes its own color palette. These six look a little less like clay than the rest.

| File | Subject prompt |
|---|---|
| `daily_01.webp` | A cozy library reading nook seen from the front, with tall wooden bookshelves full of colorful books, a rolling ladder, an armchair with a knitted blanket, a reading lamp, a stack of books, a small round table with tea, a rug and a round window with evening light |
| `daily_02.webp` | A charming flower shop seen from the street, with a pastel pink painted facade, a striped pink and white awning, a big display window full of bouquets, buckets of roses, tulips and peonies on the sidewalk, hanging flower baskets, a bicycle with a flower basket, a small bench, a lamp post and a cobblestone pavement. Rose pink, blush and soft green color palette |
| `daily_03.webp` | A tropical greenhouse seen from a low angle, with a glass dome roof, giant monstera and banana leaves, hanging orchids, ferns, a winding brick path, a small pond with lily pads, potted cacti and a watering can |
| `daily_04.webp` | A top-down flat view of a toy maker's workbench covered with colorful wooden toys, painted blocks, a toy train on rails, spinning tops, wooden cars, puzzle pieces, paint pots, brushes, sandpaper and small tools, on a bright sky-blue table. Blue, yellow and red color palette, seen from directly above |
| `daily_05.webp` | A candy shop interior seen straight on, with floor-to-ceiling shelves of glass jars filled with colorful candies, lollipops in a stand, a candy cane pillar, chocolate bars, cotton candy, a striped counter with scales and a checkered floor |
| `daily_06.webp` | A pottery studio courtyard in a sunny garden, with a wooden pergola with vines, a potter's wheel with a vase, a mud-brick kiln, shelves outdoors with glazed pots and bowls in teal, green and white, rows of drying clay figures, big clay jars, plants and a stone path. Sage green, teal and terracotta color palette, seen from a wide angle |
| `daily_07.webp` | A clockmaker's shop seen straight on from the front like a theater stage, with deep violet walls covered from floor to ceiling with clocks of all shapes, a tall grandfather clock, cuckoo clocks, pocket watches on hooks, gear sculptures, a glowing lamp, a workbench with tiny tools and brass pendulums at night. Deep purple, gold and brass color palette |
| `daily_08.webp` | The open garage of an inventor's house at dusk, seen from outside across the driveway, with the garage door raised to show glowing gadgets inside, a homemade rocket on the driveway, a tinkering robot arm, a steam-powered bicycle, blueprints without writing pinned to the wall, gears, antennas, a mailbox and a tree. Teal, mustard yellow and orange color palette |
| `daily_09.webp` | A music room seen from a corner, with a grand piano, a violin and cello, a drum kit, a guitar on a stand, a harp, music stands, a bookshelf of records, a rug and warm sunlight through tall windows |
| `daily_10.webp` | An artist's studio seen from above at a steep angle, with a floor covered in large canvases, paint cans spilled in rainbow colors, a giant palette, brushes in jars, a ladder, a stool, an easel with a colorful abstract painting, rolls of paper, string lights and tall windows. Coral, turquoise, lemon yellow and violet color palette |
| `daily_11.webp` | A treehouse village high in giant trees, seen from below at an angle, with wooden houses with round windows, rope bridges, ladders, hanging lanterns, a rope swing, a pulley basket, green leaves and a bright sky |
| `daily_12.webp` | A tiny planet with a rocket launch pad seen from space, with a colorful rocket on a gantry, a moon base with domes, ringed planets, stars, small asteroids, a satellite dish, a lunar rover and a glowing nebula in the background |
| `daily_13.webp` | A sunken pirate ship on the seabed seen from the side, with a broken mast and torn sails, a treasure chest with gold coins, schools of colorful fish, coral, seaweed, anemones, an anchor, starfish and light rays from above |
| `daily_14.webp` | A dinosaur valley with a smoking volcano, friendly long-necked dinosaurs eating treetops, a small triceratops, a pterodactyl in the sky, giant ferns, a river, eggs in a nest and prehistoric flowers |
| `daily_15.webp` | A fairy-tale castle on a hill with tall towers and colorful flags, a winding road, a village at its foot, a friendly dragon curled on a tower, a drawbridge over a moat with swans, a rainbow and puffy clouds |
| `daily_16.webp` | A pirate cove island seen from above at an angle, with a sailing ship anchored in a turquoise bay, a sandy beach with a buried treasure chest and a map without writing, palm trees, a rope bridge, rocks and a lookout hut |
| `daily_17.webp` | A farmyard on a sunny day, seen from a high angle, with a red barn, a silo, a tractor, hay bales, a vegetable garden with rows of carrots and pumpkins, a chicken coop, a windmill pump, a pond and a wooden fence |
| `daily_18.webp` | A miniature toy railway landscape with a steam train, a small station, tunnels, bridges, tiny houses, trees, a signal tower, a level crossing and a model village on a green board, seen from above at an angle |
| `daily_19.webp` | Hot air balloons of many colors floating over a patchwork of fields in golden light, seen from slightly above the fields, with farm houses, winding roads, hedge rows, a river, rolling hills and morning mist |
| `daily_20.webp` | A lakeside campsite at sunrise, with colorful tents, a campfire with a kettle, canoes and kayaks at a small wooden dock, a hammock between pines, folding chairs, lanterns, a misty lake and mountains in the distance |
| `daily_21.webp` | A cozy cafe interior seen from the side, with a counter with a large espresso machine, shelves of cups and jars, a glass case of pastries and cakes, small round tables, hanging plants, pendant lamps, a chalkboard-free wall and a big window |
| `daily_22.webp` | A sewing room seen from above, with a sewing machine, spools of colorful thread, rolls of patterned fabric, a mannequin with a dress, buttons in jars, pin cushions, scissors, measuring tape and a basket of yarn |
| `daily_23.webp` | A hill covered with colorful kites of many shapes flying in a bright blue sky, with picnic blankets, a windy grassy slope, long kite tails, a few trees, a small farm below and fluffy clouds |
| `daily_24.webp` | An aquarium room with big glass tanks of colorful tropical fish, jellyfish, seahorses and sea turtles, coral decorations, a long viewing corridor, blue light, a shell-shaped bench and a tunnel of water above |
| `daily_25.webp` | A butterfly garden seen from a low angle, with huge colorful butterflies, giant flowers, a stone path, a small fountain, a trellis with climbing roses, a wooden bench, bees and dewdrops on leaves |
| `daily_26.webp` | A fantasy mushroom village in a forest, with houses made from giant red and orange mushrooms with round doors and windows, tiny paths, lanterns, ferns, glowing spores, a small stream with a leaf boat and tree roots |
| `daily_27.webp` | A playground in a park seen from above at an angle, with swings, a slide, a seesaw, a sandbox with toys, a climbing frame, a merry-go-round, benches, a fountain, trees and colorful flower beds |
| `daily_28.webp` | A robot workshop seen from the front, with friendly small robots of different shapes, a charging station, shelves of spare parts, a conveyor belt, gears, wires, a robot being painted, a tool wall and blinking lights |
| `daily_29.webp` | A school classroom with wooden desks, a blackboard with no writing and colorful chalk drawings, a globe, shelves of books, art on the walls, a teacher's desk with an apple, a window with a tree and backpacks |
| `daily_30.webp` | A fishing harbor at dawn with colorful fishing boats, nets, stacked crates, a small fish market, a lighthouse, wooden docks, seagulls, rope coils, barrels and a pink and orange sky over calm water |

## Store image props (`docs/store/graphics/props/`)

Generated on 2026-12-19 with Nano Banana 3 (Google AI Studio API) with transparency on, 1:1 at 1K, driven through Asset House, with the star icon as the style reference. 3 candidates each; the picked one is named below. Prompts are original and written for Tile Toy; no third-party artwork was used as input. License: see "Illustrated art". Trimmed and resized to 640 px. They only appear in the store images, not in the app.

Every prompt is "A single cute 3D-style decorative prop for a mobile puzzle game's store images." + the subject + "Warm cozy casual style, soft material like plastic toy, honey yellow (#F6C445) with darker golden-amber (#D99E1B) edges, cream (#FFF6E0) and cocoa brown (#4A3626) accents, soft light from the top-left, gentle highlight on the upper left. Same art style, lighting and level of detail as the reference image. No outline stroke, no shadow on the ground, centered, fully transparent background."

| File | Picked | Subject |
|---|---|---|
| `tiles.png` | 1st | Three loose chunky square sliding-puzzle tiles tumbling in the air at different angles, each a thick rounded cream plastic tile with a honey yellow rim and a big embossed cocoa numeral (1, 2 and 3), soft puffy volume. No other text or letters. |
| `map.png` | 3rd | A small folded treasure map in soft 3D, cream paper with a dotted cocoa path winding between tiny green hills, ending at a little honey yellow flag pin stuck in the map. No text or letters on the map. |
| `photo.png` | 3rd | An empty instant photo print in soft 3D, a thick rounded cream frame with a wider bottom border, the picture area a simple sunny scene of a green hill and a honey yellow sun, slightly tilted. No text or letters. |
| `scissors.png` | 1st | A pair of chunky rounded toy scissors in soft 3D, honey yellow round finger loops with a darker amber edge and short rounded silver blades, slightly open, tilted. No text or letters. |
| `trophy.png` | 1st | A small chunky trophy cup in soft 3D, honey yellow and golden-amber body with two round handles on a short cocoa brown base, a tiny star embossed on the cup. No text or letters. |

The other props are the 1024 px originals of icons from the 2026-12-13 batch, resized the same way: `star`, `daily`, `streak`, `photos`, `hint`, `road` (the Journey icon) and `chest` (a candidate for the Toy Box icon that was not picked).

## Size of the pictures

The 70 Journey and Daily images stay at their 1024x1024 size, with no 2x or 3x variants: a 5x5 board shows each tile from about 205 px of source, enough for a tablet. They add 14.7 MB (14.0 MiB) to the app: 8.2 MB for the 40 Journey images and 6.5 MB for the 30 Daily images.

## Sounds (`assets/sounds/`)

Sourced from Freesound on 2026-12-15. Every source sound is CC0 1.0 (public domain dedication, https://creativecommons.org/publicdomain/zero/1.0/): the license shown on each sound's page was checked on that date. CC0 needs no credit, but the sources are recorded here.

The files come from the 128 kbps MP3 previews that Freesound serves without sign-in, not from the original uploads. Each was converted to mono 44.1 kHz 16-bit WAV, trimmed of leading and trailing silence, peak-normalized to -1 dBFS and given a short fade-out. `click_5.wav` is also cut to its first 0.25 s. `click_1.wav` and `click_4.wav` are so short and sharp, with almost no energy below 2 kHz, that they were inaudible on a phone speaker. A short damped sine (900 Hz and 1300 Hz, about 10 ms decay, synthesized for Tile Toy) is mixed under each click as a body, then the result goes through a tanh soft clip and is normalized again.

| File | Source sound | Author | Page |
|---|---|---|---|
| `click_1.wav` | click1.wav | florian_reinke | https://freesound.org/people/florian_reinke/sounds/63531/ |
| `click_2.wav` | click2.wav | florian_reinke | https://freesound.org/people/florian_reinke/sounds/63532/ |
| `click_3.wav` | PlasticMouseClick | NoisyRedFox | https://freesound.org/people/NoisyRedFox/sounds/734219/ |
| `click_4.wav` | Lego Click (short) | ImmergoMedia | https://freesound.org/people/ImmergoMedia/sounds/670000/ |
| `click_5.wav` | plasticslide1.wav | Mihacappy | https://freesound.org/people/Mihacappy/sounds/826147/ |
| `clack.wav` | Switch.ogg | egomassive | https://freesound.org/people/egomassive/sounds/536802/ |
| `stuck.wav` | Plastic Hit | G.M_Isaac | https://freesound.org/people/G.M_Isaac/sounds/866030/ |
| `snap.wav` | Snapping-Closed an Airpods Case | redpanda69 | https://freesound.org/people/redpanda69/sounds/520954/ |

## Fonts

Baloo 2, SIL Open Font License 1.1: see `assets/fonts/OFL.txt`.
