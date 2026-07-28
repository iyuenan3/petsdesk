# 五百 C1 一致性提示词记录

## 坐姿纠偏 01

状态：Maxwell 于 2026-07-28 确认通过。

输出：

- `c1-sit-correction-01-source.png`
- `c1-sit-correction-01.png`
- `c1-sit-correction-01-review.png`

引用顺序：

1. `shortlist/c1-tactile-primary.png`：唯一画风母版
2. `IMG_0317.jpeg`：正面完整坐姿
3. `IMG_0392.jpeg`：坐姿上半身与正脸
4. `IMG_2024.jpeg`：脸部识别点
5. `IMG_0302.jpeg`：背部花纹与粗环尾

提示词：

```text
This is a strict character re-pose, not a redesign and not a realism upgrade. Edit the exact desktop-pet cat in reference 1 into one calm front-facing seated pose. Reference 1 is the sole authoritative style master: preserve its exact degree of stylization, soft tactile rendering, fur-detail density, gentle contrast, slightly rounded volume, color balance, face design, eye size, folded-ear shape, proportions, and overall visual finish. Do not make the fur sharper, denser, glossier, more photographic, or more detailed than reference 1. Do not turn it into a generic show-cat illustration.

References 2 and 3 are real photos of 五百 in the target sitting posture. Match their actual upright but stocky posture: broad chest, compact torso, short sturdy front legs, front paws set naturally apart, hindquarters low, tail resting behind or beside the body, calm slightly serious expression. References 3 and 4 lock 五百’s real face: broad round folded-ear head, pale green eyes that are not oversized, wide white facial blaze, small pink nose, rounded muzzle and cheek markings. Reference 5 locks his real silver-black classic tabby back pattern, large flank swirl, thick ringed tail, and body proportions. Preserve the C1 master’s warm-soft tactile character while using the photos to prevent identity drift.

Entire cat visible, centered with generous margin, clean desktop-readable silhouette, no cropping. No floor plane, no cast shadow, no props, no collar, no text, no extra animals. Uniform perfectly flat pure #ff00ff magenta background touching every exterior pixel, no texture, gradient, vignette, glow, or background shadow.
```

背景处理：

- 内置生图工具输出纯色键源图。
- 本地 `remove_chroma_key.py` 使用 border 自动取色、soft matte 与 despill 生成评审 PNG。
- 该 alpha 足够用于试片评审，不自动等同于正式运行时量产 alpha。
