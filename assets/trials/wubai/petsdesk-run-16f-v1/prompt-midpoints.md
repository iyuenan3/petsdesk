# 五百向右跑动 16 帧试验：8 张中间姿势

Create one coherent horizontal sprite strip containing exactly 8 new full-body in-between poses for 五百 running toward screen-right.

Input roles:

- `running-right-keyframes.png` is the authoritative 8-pose loop. Read its poses left to right as K0 through K7.
- `canonical-base.png` is the authoritative computer-pet identity and soft semi-realistic tactile illustration style.
- `wubai-real-face-body.jpeg` and `wubai-real-side-markings.jpeg` are real-photo identity references for 五百’s folded ears, round broad face, pale green eyes, wide white nose bridge, stocky short-legged body, silver-black classic swirl markings, white chest/belly/limbs, and thick ringed tail.
- `layout-guide-8.png` is layout-only guidance for eight separated slots. Do not reproduce any guide marks.

Output exactly eight midpoint poses in this fixed order:

1. M0, anatomically halfway from K0 to K1
2. M1, anatomically halfway from K1 to K2
3. M2, anatomically halfway from K2 to K3
4. M3, anatomically halfway from K3 to K4
5. M4, anatomically halfway from K4 to K5
6. M5, anatomically halfway from K5 to K6
7. M6, anatomically halfway from K6 to K7
8. M7, anatomically halfway from K7 back to K0

Draw all eight together as one coherent animation family. Each midpoint must genuinely bridge the adjacent key poses. Interpolate the whole animal, including shoulder and pelvic weight transfer, spine compression and extension, head height, tail follow-through, and all four legs. Preserve realistic quadruped running mechanics. Forelegs and hind legs must alternately gather, pass, extend, contact, and push instead of merely changing paw position. Near-side limbs must use correct depth and may naturally cover the torso; far-side limbs remain visible only where anatomy permits. Every limb must connect naturally at the shoulder or hip.

Keep 五百’s identity, coat pattern, facial proportions, body volume, leg length, tail thickness, lighting, and soft semi-realistic tactile finish consistent with the authoritative inputs. Keep apparent body scale and the practical ground/contact baseline stable. The action is energetic and healthy but not exaggerated or cartoon-stretched.

Use one complete, centered, separated pose per invisible slot on a perfectly flat pure cyan `#00FFFF` background. No overlap between poses. No cropped ears, paws, tail, or whiskers. No text, labels, borders, visible grid, scenery, floor, shadows, reflections, blur, speed lines, dust, motion trails, extra limbs, merged paws, duplicated anatomy, transparent holes, or detached effects. Do not use `#00FFFF` inside the cat.

This strip is a PetsDesk animation-production source. Do not output an atlas, contact sheet, GIF, before/after comparison, or the original K frames.
