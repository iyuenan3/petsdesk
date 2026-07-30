# 五百向右慢走：完整 16 帧循环

Create one coherent 16-pose full-body slow walking cycle for 五百 moving toward screen-right. Generate the complete cycle together as a two-row animation-production sheet. This is one continuous locomotion cycle, not sixteen unrelated pose variants.

Read the output in fixed row-major order:

- top row, left to right: frames 0 through 7
- bottom row, left to right: frames 8 through 15
- frame 15 must flow directly and naturally into frame 0

Use `canonical-base.png` as the authoritative computer-pet identity and soft semi-realistic tactile illustration style. Use `wubai-real-side-markings.jpeg` and `wubai-real-walking.jpeg` as real-photo identity and proportion references. Every frame must remain recognizably the same 五百: round broad face, forward-down folded ears, pale green eyes, wide white nose bridge, small pink nose, silver-black classic swirl tabby markings, white chest, belly and limbs, stocky short-legged body, and thick ringed tail.

Use `muybridge-cat-walk-only.jpg` only as the biomechanics reference for a real feline walk. Do not copy that cat's appearance, monochrome rendering, grid, labels, floor, border, or photography. Build sixteen evenly spaced temporal phases from the walking mechanics:

- this is a calm four-beat walk, never a run, trot, bound, gallop or crouching stalk
- every paw completes a continuous contact, stance, push-off, swing and reach path once per cycle
- adjacent frames advance by a similar amount in time, with no repeated pose and no sudden jump
- the front and rear limbs alternate naturally, and the visible limbs clearly pass one another during the cycle
- there is no airborne phase; at least two paws support the body in every frame
- feet in stance remain on one practical baseline, while the swinging paw clears that baseline naturally
- stride length is short and comfortable, matching 五百's stocky real proportions

The body must participate in the walk:

- each foreleg moves from the shoulder and each hind leg moves from the hip
- shoulder blades, ribcage and pelvis show subtle continuous weight transfer
- torso stays mostly level, with restrained vertical bob and no artificial stretching
- head remains forward and stable, with a small natural counter-motion
- tail remains thick and ringed, carried with restrained continuous counterbalance
- near-side limbs cover the torso where natural; far-side limbs remain behind it
- the visible near-side foreleg and hind leg pass across the body silhouette naturally
- every limb remains anatomically connected, correctly sized and rendered as part of one complete body

The sixteen frames must share one stable character model: consistent head size, torso volume, leg length, paw size, tail thickness, coat markings, lighting, camera angle and rendering. Render every pose as a fresh complete whole-body image. Do not construct the animal from detached parts or show seams between torso and limbs.

Use `layout-guide-2x8.png` only for the 2×8 slot structure, spacing, centering and safe padding. Do not reproduce its marks.

Output exactly sixteen complete, separated, right-facing cats, eight per row, on a perfectly flat pure cyan `#00FFFF` background. Give every pose generous clear space and keep each complete tail and paw inside its slot. No overlapping poses, empty slots, cropping, text, labels, numbers, borders, visible grids, scenery, floor, cast shadow, contact shadow, reflection, blur, speed lines, dust, motion trails, extra limbs, missing limbs, merged paws, detached paws, duplicated anatomy, transparent interior holes, or detached effects. Do not use `#00FFFF` inside 五百.

This is a PetsDesk animation-production source, not an atlas preview, GIF, contact sheet, before-and-after comparison, or static character lineup.
