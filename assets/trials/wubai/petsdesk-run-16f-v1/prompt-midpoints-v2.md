# 五百向右跑动 16 帧试验：配对式中间姿势修复

Create one coherent horizontal sprite strip containing exactly 8 new full-body in-between poses for 五百 running toward screen-right.

`running-right-pair-guide.png` is the authoritative motion-pair reference. It contains eight vertical columns:

- the top cat in each column is that transition’s start pose
- the bottom cat in the same column is that transition’s end pose
- output slot 0 corresponds to guide column 0, slot 1 to column 1, continuing through slot 7

For every output slot, draw the one anatomically plausible pose exactly halfway between the top and bottom cats in the matching guide column. Do not copy the top or bottom pose. Do not invent a different phase order. In particular, slot 6 must visibly bridge its low extended start and more upright end instead of remaining close to the start.

Use `canonical-base.png` as the authoritative computer-pet identity and soft semi-realistic tactile illustration style. Use `wubai-real-face-body.jpeg` and `wubai-real-side-markings.jpeg` as real-photo identity references for 五百’s folded ears, round broad face, pale green eyes, wide white nose bridge, stocky short-legged body, silver-black classic swirl markings, white chest/belly/limbs, and thick ringed tail. Use `layout-guide-8.png` only for eight separated output slots; do not reproduce the guide.

Interpolate the whole animal in each pose, including shoulder and pelvic weight transfer, spine compression or extension, head height, tail follow-through, and all four legs. Preserve realistic quadruped running mechanics. Forelegs and hind legs must naturally gather, pass, extend, contact, and push. Near-side limbs use correct depth and may naturally cover the torso; far-side limbs remain visible only where anatomy permits. Every limb connects naturally at the shoulder or hip.

Keep 五百’s identity, coat pattern, facial proportions, body volume, leg length, tail thickness, lighting, and soft semi-realistic tactile finish consistent. Keep apparent body scale and the practical ground/contact baseline stable. The action is energetic and healthy but not cartoon-stretched.

Output exactly eight complete, centered, separated cats in one left-to-right row on a perfectly flat pure cyan `#00FFFF` background. No overlap, clipping, empty slot, text, labels, borders, visible grid, scenery, floor, shadows, reflections, blur, speed lines, dust, motion trails, extra limbs, merged paws, duplicated anatomy, transparent holes, or detached effects. Do not use `#00FFFF` inside the cat.

This is a PetsDesk animation-production row, not an atlas, contact sheet, GIF, comparison image, or copy of the pair guide.
