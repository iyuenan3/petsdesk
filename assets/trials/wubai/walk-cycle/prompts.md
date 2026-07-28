# 五百 C1 走路关键帧提示词

## 经过姿势 01

状态：等待 Maxwell 验收。

生成方式：内置 imagegen，单张生成。

引用顺序：

1. `shortlist/c1-tactile-primary.png`：编辑目标与唯一 C1 画风母版
2. `02570d4eeo41e428758536fec69c25b2.jpeg`：真实行走、脸和短步幅
3. `IMG_2278.jpeg`：真实侧身体型、经典纹和粗尾巴
4. `IMG_1783.mov` 约 18 秒的去元数据裁剪：慢速探索重心，只作姿势参考
5. `IMG_2327.mov` 约 1.75 秒的去元数据裁剪：低重心换重与尾巴平衡，只作姿势参考

完整提示词：

```text
Use case: identity-preserve
Asset type: exactly one full-body key pose for a 2D macOS desktop-pet walk cycle, not an animation strip and not multiple variants.

Input images:
Image 1 is the edit target and sole authoritative C1 style master. Preserve its exact cat identity, rendering finish, camera angle, scale, proportions, soft tactile fur density, gentle contrast, color balance, face design, folded ears, pale green eyes, wide white facial blaze, classic black-silver flank swirl, white chest and limbs, thick ringed tail, and overall silhouette language.
Image 2 is a real walking photo of 五百. Use it for his naturally short, careful stride, folded-ear face, sturdy short legs, and forward attention.
Image 3 is a real near-side full-body photo. Use it to lock his stocky body, large classic flank pattern, white limbs, and thick tail.
Image 4 is a metadata-stripped crop from a real slow exploration video. Use it only for compact walking weight distribution, short stride, and the relationship between shoulder, hips, and paws. Do not copy its overhead camera angle, cropped head, outdoor background, or carrier.
Image 5 is a metadata-stripped crop from a real short chase video. Use it only as secondary evidence for low stable body carriage, quick weight transfer, and tail balance. Do not copy its overhead perspective, blur, floor, toy, shadow, or running intensity.

Primary request: Change only the leg positions, tiny body weight shift, and slight tail lag of the exact C1 cat in Image 1. Re-pose him into one biomechanically plausible WALK PASSING POSITION that can alternate with Image 1 in a slow walk cycle. He still faces left in the same near-side three-quarter view. Keep the head at nearly the same height and orientation as C1. Keep the torso almost level and the same length and volume. Put the near front leg approximately beneath the shoulder as the weight-bearing leg; let the opposite front paw lift only slightly as it passes backward. Bring one hind paw forward beneath the belly while the opposite hind leg supports the body. At least two paws visibly support him. Use a short careful stride, not an athletic stride. The pose must read as the middle of a calm walk, clearly different from the extended-front-paw C1 contact pose.

Health constraint: 五百 has cartilage disease. Do not exaggerate rear-leg flexion, twist, extension, impact, crouching, or jumping. His weight shift should look careful and comfortable.

Animation continuity constraints: same canvas orientation, same apparent cat scale, same viewing angle, same head size, same torso length, same belly height, same fur detail level, and nearly the same tail arc as Image 1. All four legs must be anatomically readable at approximately 120 points tall. No duplicated, fused, missing, floating, or extra paws. No motion blur. No ground plane or cast shadow.

Style constraints: This is a strict C1 character re-pose, not a redesign, not a realism upgrade, and not a generic American shorthair. Do not sharpen, densify, gloss, darken, or photorealistically enhance the fur. Do not enlarge the eyes or head. Do not change the folded ears, face markings, body swirl, white blaze, leg colors, or tail rings.

Composition: entire cat visible with generous padding, horizontally centered, no cropping, no props, no collar, no text, no extra animals.

Backdrop: perfectly flat uniform pure #ff00ff magenta chroma-key background touching every exterior pixel. No texture, gradient, vignette, floor, contact shadow, glow, reflection, or lighting variation. Do not use magenta anywhere on the cat.
```

背景处理：

- 使用 `remove_chroma_key.py` 的 border 自动取色、soft matte 与 despill。
- 当前 alpha 用于走路关键帧评审，不自动等同于正式量产 alpha。

## 经过姿势 01，近端关节纠偏 01

状态：等待 Maxwell 复验。

失败原因：初稿只有腕部和脚掌改变，肩部、肘部、髋部、大腿和躯干重心基本保持站立状态。

生成方式：内置 imagegen，针对失败候选做一次单点编辑。

引用顺序：

1. `c1-walk-pass-01-source.png`：编辑目标，动作错误但身份与画风可保留
2. `shortlist/c1-tactile-primary.png`：唯一 C1 身份与画风母版
3. `02570d4eeo41e428758536fec69c25b2.jpeg`：真实行走时从肩部发起的前腿动作
4. `IMG_1783.mov` 约 18 秒的去元数据裁剪：真实慢走换重与短步幅

完整提示词：

```text
Use case: identity-preserve
Asset type: one corrected key pose for a 2D desktop-pet walk cycle, not a strip and not multiple variants.

Input images:
Image 1 is the edit target. Its identity and overall rendering are good, but its walking anatomy is WRONG: only the wrist and paw changed while the upper legs, shoulder, hip, and torso stayed in a standing pose.
Image 2 is the sole authoritative C1 identity and style master. Preserve the same face, folded ears, proportions, fur finish, black-silver classic swirl, white areas, thick ringed tail, camera angle, scale, and gentle tactile rendering.
Image 3 is a real photo of 五百 walking. Use it to understand that a step begins at the shoulder and upper foreleg, not at the paw alone.
Image 4 is a metadata-stripped real slow-walk video crop. Use it for whole-body weight transfer and compact stride only. Do not copy its overhead viewpoint, crop, background, or carrier.

Primary correction: Change only the limb pose and the small whole-body weight transfer in Image 1. Rebuild the walking pose from the proximal joints outward. The entire clearly visible near foreleg must swing backward from the shoulder/armpit, with the upper foreleg angled rearward and the elbow visibly flexed. Move the elbow, wrist, and paw together as one articulated limb. The lifted paw must sit clearly behind the vertical line of the shoulder, with open negative space showing that the whole limb has left its previous standing position. Do not leave a straight stationary upper leg and merely curl the paw.

At the same time, move the clearly visible near hind leg forward from the hip and thigh, bringing the hock and paw beneath the middle of the belly. The upper hind leg and thigh silhouette must visibly shift forward from the pelvis. Do not leave the thigh fixed and move only the hind paw. The opposite diagonal front and hind legs remain planted and visibly support the body.

Weight transfer: shift the ribcage and pelvis very slightly over the planted diagonal pair. Allow a subtle 2 to 3 percent shoulder dip and a small pelvis shift so the pose reads as an actual mid-stride passing position. Keep the back nearly level, head stable, stride short, and movement careful. At approximately 120 points tall, a viewer must clearly see that one whole foreleg is swinging backward and one whole hind leg is advancing from the hip.

Explicit failure to avoid: no paw-only movement, no wrist-only curl, no four upper legs frozen in the standing silhouette, no dangling paw attached to an unchanged vertical limb, no fused legs, no duplicated legs, no missing legs, no floating paws.

Health constraint: 五百 has cartilage disease. This is a slow comfortable walk. No running, jumping, pouncing, deep crouch, extreme rear-leg flexion, twisting, overextension, or impact pose.

Preserve everything else from Images 1 and 2: exact cat identity, face, eyes, folded ears, head size, torso length and volume, markings, color, fur detail level, tail rings and general tail arc. This is a strict limb-and-weight correction, not a redesign or realism upgrade. No sharpening, denser fur, gloss, motion blur, props, collar, text, extra animals, floor, or cast shadow.

Composition: entire cat visible, same near-side three-quarter view facing left, same apparent scale and generous padding, no cropping.

Backdrop: perfectly flat uniform pure #ff00ff magenta chroma-key background touching every exterior pixel. No texture, gradient, vignette, floor plane, shadow, glow, reflection, or lighting variation. Do not use magenta anywhere on the cat.
```
