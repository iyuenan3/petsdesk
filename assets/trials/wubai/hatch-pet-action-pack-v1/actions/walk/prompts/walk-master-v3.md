# 五百向右慢走：固定躯干 16 帧循环 v3

Create one coherent 16-pose full-body slow walking cycle for 五百 moving toward screen-right. Output one 2×8 production sheet in row-major order: top row frames 0 through 7, bottom row frames 8 through 15. Frame 15 must flow directly into frame 0.

Identity and body references:

- `canonical-base.png` is the authoritative computer-pet face, markings and soft tactile semi-realistic style.
- `wubai-real-standing-body-lock.jpeg` is the authoritative body model. Preserve its stocky body, short legs, shoulder-to-hip distance, chest depth, belly depth, pelvis width and thick tail.
- `wubai-real-walking.jpeg` shows 五百's comfortable short stride and tail balance.
- `muybridge-cat-walk-only.jpg` shows real feline walking mechanics only. Do not copy its cat, photography, grid or background.

The torso is a locked invariant in all sixteen poses:

- keep exactly the same nose-to-shoulder distance, shoulder-to-hip distance and spine length
- keep exactly the same ribcage volume, chest depth, belly depth and pelvis width
- keep the spine and belly line nearly level and parallel in every frame
- keep the head, neck, chest, ribcage and pelvis at the same scale
- do not squash, compress, stretch, twist, arch, shorten or lengthen the torso
- do not rotate the chest and pelvis in opposite directions
- do not make 五百 thinner, longer, taller or smaller in any frame

Motion comes from the four complete legs articulating naturally at the shoulders and hips. The torso may have only a tiny vertical weight shift. The head stays forward and stable. The thick ringed tail uses a small smooth counterbalance without changing length or thickness.

Use a calm four-beat lateral-sequence walk with one leg swinging at a time:

- frames 0 to 3: near foreleg performs toe-off, passing, reach and pre-contact
- frames 4 to 7: far hindleg performs toe-off, passing, reach and pre-contact
- frames 8 to 11: far foreleg performs toe-off, passing, reach and pre-contact
- frames 12 to 15: near hindleg performs toe-off, passing, reach and pre-contact
- frame 15 is the near hind pre-contact pose; frame 0 is its gentle ground contact

Three paws support the body while one paw swings. There is no airborne phase. All stance paws use one stable ground baseline. Near-side legs visibly pass in front of the torso where natural; far-side legs remain behind and stay partly visible. Every leg remains fully connected at the shoulder or hip. Adjacent frames are equal time steps and no two frames repeat.

Keep the full character model identical in all frames: round broad folded-ear face, pale green eyes, wide white nose bridge, pink nose, black-silver classic swirl markings, white chest, belly and limbs, stocky short-legged proportions, and thick ringed tail. Keep identical lighting, camera angle, head size, body scale, paw size and coat markings.

Use `layout-guide-2x8.png` only for sixteen evenly spaced slots and safe padding. Output exactly sixteen complete separated right-facing cats, eight per row, on perfectly flat pure cyan `#00FFFF`. No cropping, overlap, text, labels, grids, scenery, floor, shadows, reflections, blur, speed lines, extra limbs, missing limbs, merged paws, detached paws, duplicated anatomy, transparent holes or detached effects. Do not use `#00FFFF` inside 五百. Produce exactly one image.
