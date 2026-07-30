# 五百向右奔跑：完整16帧循环

Create one coherent 16-pose full-body running cycle for 五百 moving toward screen-right. Generate the complete cycle together as a two-row sprite-production sheet, not as unrelated pose variants and not as in-betweens for the previous Codex row.

Read the output in fixed row-major order:

- top row, left to right: frames 0 through 7
- bottom row, left to right: frames 8 through 15
- frame 15 must flow directly and naturally back into frame 0

Use `muybridge-16-phase-guide.jpg` only as the authoritative biomechanics and phase-order reference. Its first eight photographs correspond to output frames 0–7 and its second eight photographs correspond to output frames 8–15. Preserve the progressive feline gallop mechanics shown there: grounded compression, weight transfer, hind-leg propulsion, launch, compact suspension, extended suspension, foreleg reach, front contact, hind-leg recovery, gathered landing, and return to compression. Do not copy the source cat’s appearance, monochrome rendering, grid, numbers, borders, floor, or photography.

Use `canonical-base.png` as the authoritative computer-pet identity and soft semi-realistic tactile illustration style. Use `wubai-real-face-body.jpeg` and `wubai-real-side-markings.jpeg` as real-photo identity references. Every frame must remain recognizably the same 五百: round broad face, forward-down folded ears, pale green eyes, wide white nose bridge, pink nose, silver-black classic swirl tabby markings, white chest/belly/limbs, stocky short-legged body, and thick ringed tail.

The complete 16-frame sequence must share one stable character model:

- consistent head size, torso volume, leg length, tail thickness, coat markings, lighting, and rendering
- shoulders, spine, ribcage, pelvis, and tail follow one continuous motion path
- all four legs alternate in the phase order shown by the biomechanics reference
- forelegs and hind legs visibly gather, pass, extend, contact, bear weight, and push
- every limb connects naturally at its shoulder or hip
- near-side limbs use correct depth and cover the torso where natural; far-side limbs stay behind
- body length changes only through plausible feline spine flexion and extension
- head stays forward with a restrained natural vertical bob
- intentional airborne phases may rise above the contact baseline, while grounded paws return to one practical baseline

Use `layout-guide-2x8.png` only for the 2×8 slot structure, spacing, centering, and safe padding. Do not reproduce its guide marks.

Output exactly sixteen complete, separated, right-facing cats, eight per row, on a perfectly flat pure cyan `#00FFFF` background. No overlapping poses, empty slots, cropping, text, labels, numbers, borders, visible grids, scenery, floor, cast shadow, contact shadow, reflection, blur, speed lines, dust, motion trails, extra limbs, missing limbs, merged paws, detached paws, duplicated anatomy, transparent interior holes, or detached effects. Do not use `#00FFFF` inside 五百.

This is a PetsDesk animation-production source. Do not output an atlas, GIF, contact sheet, before/after comparison, or any pose from the previous Codex running row.
