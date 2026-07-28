# 五百 v0 试片提示词

执行路径：Codex 内置 imagegen

参考图：5 张已归一化 PNG

输出底色：纯色 `#ff00ff`，随后本地色键去背景
固定姿势：朝左、接近侧面的三分之四站立走姿、头稍向观察者、前爪迈半步、尾巴上举

## 共用身份锁

Use the input photos only as identity references for the same real cat, Wubai. Create one full-body desktop-pet style trial, not a collage and not a character sheet.

Wubai faces left in a calm standing walk pose, body shown in a near-side three-quarter view, head turned slightly toward the viewer so both pale green eyes remain readable. The nearer front paw is naturally half a step forward, the other three paws are stable on an implied baseline. His thick tail rises naturally behind him with a gentle curve. Quiet, gentle expression. Entire cat and tail fully inside frame with generous padding.

Identity must stay faithful: stocky medium body with relatively short legs; very round broad face; small folded ears lying forward and down; large pale green eyes with dark eye-liner markings; pink nose; a broad white blaze running from forehead down the nose and widening into the white muzzle; white chest, belly, legs and paws; high-contrast black-silver classic tabby bullseye swirls on the back and flanks, not thin mackerel stripes and not spots; thick gray-black ringed tail with a dark tip. No collar, harness, bell, clothing, props, or name label.

Scene/backdrop: perfectly flat solid `#ff00ff` chroma-key background for later local removal. Background must be one uniform color with no shadows, gradients, floor plane, reflections, texture, or lighting variation. No cast shadow under the cat.

Constraints: exactly one cat; no text; no watermark; no border; no accessories; no extra limbs; no standing ears; no brown fur; do not simplify the flank pattern into generic stripes.

## A  粗描边插画

Style: polished bold-outline flat chibi illustration made for a macOS desktop pet. Clean confident dark-gray outer contour, simple readable color blocks, restrained soft cel shading, compact but not babyish proportions, crisp silhouette, face and coat pattern still recognizable when reduced to about 120 points tall. Avoid realistic individual fur strands and avoid excessive head enlargement.

## B  像素画

Style: handcrafted true pixel art for a premium retro macOS desktop pet. Design as if authored on a 96-pixel-tall sprite canvas, then enlarged with nearest-neighbor scaling so every pixel block is crisp. Limited but nuanced palette, intentional pixel clusters, no smooth vector curves, no anti-aliased brush edges, no photographic texture. Keep the silhouette and face readable at approximately 120 points tall. Do not make the head excessively large. Preserve the folded ears, green eyes, wide white facial blaze, classic flank swirl, white limbs, and ringed tail as deliberate pixel clusters.

## C  柔和半拟真

Style: soft semi-realistic plush illustration for a premium macOS desktop pet, combining faithful anatomy with a warm hand-painted animation-film finish. Clearly readable silhouette, rounded soft volumes, gently simplified fur masses, subtle short-fur texture only where it helps identity, luminous but natural pale-green eyes, warm and touchable without becoming a photograph. Preserve high-contrast facial and flank markings as clean shapes so they survive reduction to approximately 120 points tall. Avoid hyper-real individual hairs, noisy fur, photographic depth of field, painterly background, and excessive baby proportions.

## v1 修正锁

A 增加：

- unmistakably flat 2D chibi animation art
- bold smooth charcoal outer contour of consistent thickness
- at most 8 main colors and one simple cel-shadow tone
- no painted fur strands, pencil hatching, watercolor, or textured brushwork

C 增加：

- match the references' cool neutral silver gray
- absolutely no brown, tan, beige, golden, cream, or warm sepia cast
- distinctly round, broad, slightly jowly face and relatively short legs

B 没有重新生图。对初稿执行本地像素清理：120px 设计网格、32 色、无抖动、二值 alpha、2x 最近邻输出。
