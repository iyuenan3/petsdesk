# 五百向右奔跑：16个等时间相位

Use case: stylized-concept
Asset type: PetsDesk transparent desktop-pet animation source sheet

Generate one completely new, coherent 16-pose right-facing running cycle for Wubai.
This is a full-row replacement, not a repair of individual cells and not interpolation
between the previous generated poses.

## Input roles

- `wubai-real-face-body.jpeg`: primary real identity reference.
- `wubai-real-side-markings.jpeg`: real coat-pattern and side-proportion reference.
- `canonical-base.png`: approved rendered identity, head, face and fur treatment.
- `muybridge-16-phase-guide.jpg`: biomechanics and exact temporal-order reference only.
  Map its 16 successive gait phases one-to-one to the output cells. Never copy its cat
  identity, monochrome appearance, grid, numbers or floor.
- `layout-guide-2x8.png`: invisible layout-only guide.

## Temporal contract — highest priority

- One complete cyclic stride is divided into exactly 16 equal time intervals.
- Every neighboring pair advances exactly one sixteenth of the gait cycle.
- Top row is frames 00–07; bottom row is frames 08–15; read left to right.
- Frame 15 advances to frame 00 by the same amount as every other neighboring pair.
- Frame 15 and frame 00 must be visibly distinct adjacent phases, never duplicates or
  near-duplicates.
- No neighboring pair may pause, repeat a pose, or jump across two phases.
- Shoulder rotation, pelvis rotation, spine compression/extension, center-of-mass arc,
  paw trajectories and tail follow-through must all advance smoothly and uniformly.
- Keep both gait halves. Near-side and far-side legs alternate naturally, with correct
  occlusion; do not repeat one bound twice.

## Identity and anatomy

- Wubai is the same realistic silver classic-tabby folded-ear cat in all 16 cells.
- Lock head size, muzzle, folded ears, green eyes, torso volume, leg length, tail
  thickness and the large dark side swirls.
- Continuous shoulders, spine, pelvis and limbs; no pasted parts, detached paws,
  duplicated legs, melted joints or changing body scale.
- Every pose faces and travels screen-right.

## Sheet construction

- Exactly 16 complete, separated cats in a clean 2×8 arrangement.
- Generous empty space between poses; no overlap and no outer-canvas clipping.
- Perfectly flat solid `#00FFFF` chroma-key background.
- No gradient, texture, floor, cast/contact shadow, reflection or scenery.
- No text, labels, numbers, borders, grids, guide marks, motion lines, blur, dust,
  afterimages, icons or detached effects.
- Do not use `#00FFFF` in Wubai.

The output is accepted only if the ordered sheet reads as one uniformly sampled cyclic
motion, not a collection of attractive but unevenly timed cat poses.
