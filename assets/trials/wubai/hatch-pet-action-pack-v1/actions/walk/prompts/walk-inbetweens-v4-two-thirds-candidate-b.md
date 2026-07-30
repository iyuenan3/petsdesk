# 五百慢走 v4：六段 2/3 中间相位候选 B

Create exactly six complete full-body two-thirds in-between poses B0 through B5 for the selected 五百 walk key-pose cycle. Use `walk-v4-keyposes-selected-source.png` as K0 through K5 and `walk-v4-inbetweens-one-third-source.png` as A0 through A5, both read left to right.

The final animation order will be:

`K0, A0, B0, K1, A1, B1, K2, A2, B2, K3, A3, B3, K4, A4, B4, K5, A5, B5`

Every three adjacent steps in each interval must cover visibly equal amounts of time and anatomical motion. Each Bi must continue forward from Ai toward the next key pose. Do not pause near Ai, jump directly to the next key pose, reverse a paw trajectory or duplicate any reference pose.

Correct these three known timing risks especially carefully:

- B0 must be unmistakably later than A0 and still unmistakably earlier than K1
- B1 must be unmistakably later than A1 and still leave a visible final step into K2
- B3 must be unmistakably later than A3 and still leave a visible final step into K4

B2, B4 and B5 must follow the same evenly spaced rule. Across every interval, divide the paw trajectory, elbow and knee flexion, shoulder and hip articulation, weight transfer and restrained tail counterbalance into three visually equal temporal steps. Keep stance paws on the common ground baseline.

Preserve the approved identity and body lock:

- same 五百 identity, folded-ear face, black-silver classic swirl markings and soft tactile rendering
- same shoulder-to-hip distance, spine length, chest depth, belly depth, pelvis width and stocky short-legged proportions
- same head size, body scale, paw size, tail thickness, camera angle and lighting
- no torso squash, compression, stretch, twist, arch, shortening, lengthening or scale change
- near-side limbs remain in front and far-side limbs remain behind but visibly distinct

Use `canonical-base.png` for identity and `wubai-real-standing-body-lock.jpeg` for invariant torso proportions.

Use `layout-guide-1x6.png` only for six invisible equal-width slots. Keep every pose compact enough to remain safely inside its slot, with visible cyan clearance between neighbors and after B5's complete frontmost anatomy. Output exactly six complete separated right-facing cats on perfectly flat pure cyan `#00FFFF`, one pose per slot.

No overlap, cropping, text, labels, visible guides, scenery, floor, shadows, blur, motion trails, extra limbs, missing limbs, merged paws, detached paws, duplicated anatomy, holes or detached effects. Do not use `#00FFFF` inside 五百. Produce exactly one image.
