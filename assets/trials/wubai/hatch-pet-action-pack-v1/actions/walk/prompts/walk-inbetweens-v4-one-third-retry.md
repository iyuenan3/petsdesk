# 五百慢走 v4：六段 1/3 中间相位重做

Create exactly six complete full-body in-between poses for the selected 五百 walk key-pose cycle. Use `walk-v4-keyposes-selected-source.png` as the authoritative six-pose endpoint sheet, read left to right as K0 through K5.

Output one horizontal row of six poses A0 through A5:

- A0 is exactly one-third of the motion from K0 toward K1
- A1 is exactly one-third from K1 toward K2
- A2 is exactly one-third from K2 toward K3
- A3 is exactly one-third from K3 toward K4
- A4 is exactly one-third from K4 toward K5
- A5 is exactly one-third from K5 toward K0 across the loop seam

Each Ai must be a newly rendered complete whole-body pose, not a duplicate of either endpoint. Interpolate the real anatomical action: paw trajectory, elbow and knee flexion, shoulder and hip articulation, stance weight, and restrained tail counterbalance. Keep each moving paw one-third along its continuous path and keep stance paws on the common ground baseline.

Preserve the selected key sheet exactly where it already passes:

- same 五百 identity, folded-ear face, black-silver classic swirl markings and soft tactile rendering
- same shoulder-to-hip distance, spine length, chest depth, belly depth, pelvis width and stocky short-legged proportions
- same head size, body scale, paw size, tail thickness, camera angle and lighting
- no torso squash, compression, stretch, twist, arch, shortening, lengthening or scale change
- near-side limbs remain in front and far-side limbs remain behind but visibly distinct

Use `canonical-base.png` for identity, `wubai-real-standing-body-lock.jpeg` for invariant torso proportions, and `wubai-real-walking.jpeg` for a comfortable short stride.

Use `layout-guide-1x6.png` only for six invisible equal-width slots. Render every cat approximately 15 percent smaller than the previous attempt so all anatomy stays safely inside its slot. Keep at least 10 percent of the full canvas width as empty pure cyan padding at both the far left and far right. Leave visible cyan clearance between each neighboring pose. A5 is the critical geometry check: its entire extended front leg and paw must be visible, followed by unmistakable empty cyan space before the right canvas edge.

Output exactly six complete separated right-facing cats on perfectly flat pure cyan `#00FFFF`, one pose per slot. No endpoints copied unchanged, overlap, cropping, text, labels, visible guides, scenery, floor, shadows, blur, motion trails, extra limbs, missing limbs, merged paws, detached paws, duplicated anatomy, holes or detached effects. Do not use `#00FFFF` inside 五百. Produce exactly one image.
