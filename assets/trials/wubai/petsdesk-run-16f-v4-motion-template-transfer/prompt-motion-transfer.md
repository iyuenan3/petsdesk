# 五百连续运动模板身份转换

Use case: precise-object-edit
Asset type: PetsDesk 16-frame running animation source sheet

## Input roles

- `motion-edit-target.jpg` is the edit target and the authoritative motion source.
- `canonical-base.png` is Wubai's approved rendered identity reference.
- `wubai-real-face-body.jpeg` is Wubai's real face, body and folded-ear reference.
- `wubai-real-side-markings.jpeg` is Wubai's real side coat-pattern reference.

## Primary edit

Edit the motion target rather than generating a new sequence.

Replace only the appearance of the black cat in all 16 cells with the same realistic
Wubai: silver classic-tabby coat, large dark side swirls, folded ears, green eyes,
white muzzle/chest/underside/paws, Wubai's head and body proportions.

Replace the photographic grid, numbers, floor and black dividers with one perfectly
flat solid `#00FFFF` chroma-key background.

## Motion invariants — must remain unchanged

- Preserve all 16 original cat silhouettes and anatomical poses one-to-one.
- Preserve every frame's exact limb positions, spine curve, shoulder/pelvis rotation,
  body compression, center-of-mass height and tail angle.
- Preserve the original left-to-right order and temporal spacing.
- Preserve the exact 2×8 grouping: top row frames 00–07, bottom row frames 08–15.
- Do not invent, reinterpret, beautify, replace, reorder or omit any pose.
- Do not make adjacent poses more similar or more different.
- Frame 15→00 must remain the original source cycle transition.

## Rendering invariants

- The same Wubai identity, head size, torso volume, fur treatment and markings in every
  frame.
- Right-facing side view in every frame.
- Complete separated subjects with generous empty space; no pose overlap or clipping.
- No pasted parts, detached paws, duplicated/missing legs, melted joints or scale drift.
- No grid, labels, numbers, dividers, text, floor, shadows, reflections, scenery,
  motion lines, blur, dust, afterimages, icons or detached effects.
- Do not use `#00FFFF` in Wubai.

This is a motion-template identity transfer. A visually attractive output that changes
the source poses or their time progression is a failure.
