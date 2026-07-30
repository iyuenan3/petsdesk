# 五百慢走 v4：六段 2/3 中间相位

Create exactly six complete full-body in-between poses for the selected 五百 walk key-pose cycle. Use `walk-v4-keyposes-selected-source.png` as the authoritative six-pose endpoint sheet, read left to right as K0 through K5.

Output one horizontal row of six poses B0 through B5:

- B0 is exactly two-thirds of the motion from K0 toward K1
- B1 is exactly two-thirds from K1 toward K2
- B2 is exactly two-thirds from K2 toward K3
- B3 is exactly two-thirds from K3 toward K4
- B4 is exactly two-thirds from K4 toward K5
- B5 is exactly two-thirds from K5 toward K0 across the loop seam

Each Bi must be a newly rendered complete whole-body pose, not a duplicate of either endpoint. Use `walk-v4-inbetweens-one-third-source.png` as the authoritative immediate predecessor family A0 through A5. Each Bi must visibly advance the same anatomical motion from Ai toward the next key pose, without reversing, pausing or jumping. Interpolate the real anatomical action: paw trajectory, elbow and knee flexion, shoulder and hip articulation, stance weight, and restrained tail counterbalance. Keep each moving paw two-thirds along its continuous path and keep stance paws on the common ground baseline.

Preserve the selected key sheet exactly where it already passes:

- same 五百 identity, folded-ear face, black-silver classic swirl markings and soft tactile rendering
- same shoulder-to-hip distance, spine length, chest depth, belly depth, pelvis width and stocky short-legged proportions
- same head size, body scale, paw size, tail thickness, camera angle and lighting
- no torso squash, compression, stretch, twist, arch, shortening, lengthening or scale change
- near-side limbs remain in front and far-side limbs remain behind but visibly distinct

Use `canonical-base.png` for identity and `wubai-real-standing-body-lock.jpeg` for invariant torso proportions.

Use `layout-guide-1x6.png` only for six invisible equal-width slots. Keep every pose compact enough to remain safely inside its slot, with visible cyan clearance between neighbors and after B5's complete frontmost anatomy. Output exactly six complete separated right-facing cats on perfectly flat pure cyan `#00FFFF`, one pose per slot. No endpoints copied unchanged, overlap, cropping, text, labels, visible guides, scenery, floor, shadows, blur, motion trails, extra limbs, missing limbs, merged paws, detached paws, duplicated anatomy, holes or detached effects. Do not use `#00FFFF` inside 五百. Produce exactly one image.
