# 五百慢走 v4：三个 2/3 相位定点修正

Create exactly three complete full-body correction poses for 五百's selected slow-walk cycle. Use `walk-v4-keyposes-selected-source.png` as K0 through K5 and `walk-v4-inbetweens-one-third-source.png` as A0 through A5, both read left to right.

Output one horizontal row of exactly three poses C0, C1 and C2:

- C0 replaces B0. It is exactly two-thirds of the anatomical motion from K0 toward K1. It must be unmistakably later than A0 and still leave one equally sized visible step into K1.
- C1 replaces B1. It is exactly two-thirds of the anatomical motion from K1 toward K2. It must be unmistakably later than A1 and still leave one equally sized visible step into K2.
- C2 replaces B3. It is exactly two-thirds of the anatomical motion from K3 toward K4. It must be unmistakably later than A3 and still leave one equally sized visible step into K4.

Each correction must be a newly rendered complete whole-body pose. Advance paw trajectories, elbow and knee flexion, shoulder and hip articulation, weight transfer and restrained tail counterbalance by the same temporal amount used between the surrounding poses. Do not pause near A, jump to K, reverse a paw, or copy a reference pose. Keep stance paws on the common ground baseline.

Preserve the approved identity and body lock:

- same 五百 identity, folded-ear face, black-silver classic swirl markings and soft tactile rendering
- same shoulder-to-hip distance, spine length, chest depth, belly depth, pelvis width and stocky short-legged proportions
- same low horizontal walking posture, head size, body scale, paw size, tail thickness, camera angle and lighting
- no taller standing posture, torso squash, compression, stretch, twist, arch, shortening, lengthening or scale change
- near-side limbs remain in front and far-side limbs remain behind but visibly distinct

Use `canonical-base.png` for identity and `wubai-real-standing-body-lock.jpeg` for invariant torso proportions.

Use `layout-guide-1x3.png` only for three invisible equal-width slots. Keep every pose safely inside its own slot with clear cyan padding on all sides. Output exactly three complete separated right-facing cats on perfectly flat pure cyan `#00FFFF`, one pose per slot.

No overlap, cropping, text, labels, visible guides, scenery, floor, shadows, blur, motion trails, extra limbs, missing limbs, merged paws, detached paws, duplicated anatomy, holes or detached effects. Do not use `#00FFFF` inside 五百. Produce exactly one image.
