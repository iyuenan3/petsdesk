# 五百向右慢走：完整 16 帧循环 v2

Create one coherent 16-pose full-body slow walking cycle for 五百 moving toward screen-right. Generate the complete cycle together as a two-row animation-production sheet. This is one continuous locomotion cycle with a fixed phase contract, not sixteen unrelated pose variants.

Read the output in fixed row-major order:

- top row, left to right: frames 0 through 7
- bottom row, left to right: frames 8 through 15
- frame 15 is the pre-contact pose that must flow directly into frame 0

Use `canonical-base.png` as the authoritative computer-pet identity and soft semi-realistic tactile illustration style. Use `wubai-real-side-markings.jpeg` and `wubai-real-walking.jpeg` as real-photo identity and proportion references. Every frame must remain recognizably the same 五百: round broad face, forward-down folded ears, pale green eyes, wide white nose bridge, small pink nose, silver-black classic swirl tabby markings, white chest, belly and limbs, stocky short-legged body, and thick ringed tail.

Use `muybridge-cat-walk-only.jpg` only as a real-feline biomechanics reference. Do not copy that cat's appearance, monochrome rendering, grid, labels, floor, border or photography.

## Mandatory four-beat phase contract

Treat the two legs visible on the viewer-facing side as the near foreleg and near hindleg. Treat the other pair as the far foreleg and far hindleg. Use a lateral-sequence cat walk with one paw swinging at a time and three paws supporting the body:

- frame 0: near hind paw has just contacted the ground; near foreleg begins swing
- frames 0 through 3: only the near foreleg swings forward; the other three paws remain in stance
- frame 4: near forepaw contacts the ground; far hindleg begins swing
- frames 4 through 7: only the far hindleg swings forward; the other three paws remain in stance
- frame 8: far hind paw contacts the ground; far foreleg begins swing
- frames 8 through 11: only the far foreleg swings forward; the other three paws remain in stance
- frame 12: far forepaw contacts the ground; near hindleg begins swing
- frames 12 through 15: only the near hindleg swings forward; the other three paws remain in stance
- frame 15: near hind paw reaches forward just above the ground, ready for the frame 0 contact

Within each four-frame swing, show the same continuous path: toe-off, folded passing pose, forward reach, pre-contact. A stance paw travels smoothly backward relative to the torso until its own toe-off. Never swap the near and far limbs. Near-side limbs cover the torso where anatomically natural; far-side limbs stay behind it.

This is a calm feline walk:

- never run, trot, pace, bound, gallop or crouch
- no airborne phase
- at least three paws support the body except for the exact instant of a paw transition
- paws in stance share one practical ground baseline
- stride is short and comfortable, matching 五百's stocky real proportions
- the hind paw aims toward the previous print of the forepaw on the same side, reflecting feline direct registration

## Stable complete body

The body must participate subtly in the walk:

- every foreleg moves from its shoulder and every hind leg moves from its hip
- shoulder blades, ribcage and pelvis show small continuous weight transfer
- torso stays mostly level with restrained vertical bob
- head remains forward and stable with a tiny natural counter-motion
- tail remains thick and ringed with restrained continuous counterbalance
- every limb remains anatomically connected, correctly sized and rendered as part of one complete body

All sixteen frames must share one locked character model and scale:

- identical head size, torso volume, shoulder height, pelvis height, leg length, paw size and tail thickness
- torso length and overall body scale may not shrink or grow between frames
- the chest, ribcage, pelvis and head stay in almost the same screen position in every slot
- only the gait motion, small weight shift and tail counterbalance change
- adjacent frames advance by an equal time interval, with no duplicate pose and no sudden phase jump

Render every pose as a fresh complete whole-body image. Do not construct the animal from detached parts and do not show seams between torso and limbs.

Use `layout-guide-2x8.png` only for the 2×8 slot structure, spacing, centering and safe padding. Do not reproduce its marks.

Output exactly sixteen complete, separated, right-facing cats, eight per row, on a perfectly flat pure cyan `#00FFFF` background. Give every pose generous clear space and keep each complete tail and paw inside its slot. No overlapping poses, empty slots, cropping, text, labels, numbers, borders, visible grids, scenery, floor, cast shadow, contact shadow, reflection, blur, speed lines, dust, motion trails, extra limbs, missing limbs, merged paws, detached paws, duplicated anatomy, transparent interior holes, or detached effects. Do not use `#00FFFF` inside 五百.

This is a PetsDesk animation-production source, not an atlas preview, GIF, contact sheet, before-and-after comparison, or static character lineup. Produce exactly one image.
