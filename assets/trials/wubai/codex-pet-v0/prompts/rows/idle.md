Create one horizontal animation strip for Codex pet `wubai-v0`, state `idle`.

Use the attached canonical base for identity. Use the attached layout guide only for slot count, spacing, centering, and padding; do not draw the guide.

Output exactly 6 full-body frames in one left-to-right row on flat pure cyan #00FFFF. Treat the row as 6 invisible equal-width slots: one centered complete pose per slot, evenly spaced, with no overlap, clipping, empty slots, labels, or borders.

Identity: same pet in every frame: 五百在电脑中是一只完全健康、灵活、精力充足的小猫。保留C1柔和半拟真触感、圆宽脸、向前下折耳、浅绿色大眼睛、宽白鼻梁、粉鼻、银黑经典漩涡虎斑、白胸腹和四肢、敦实体型、短腿与粗环纹尾。C1是唯一形象与触感母版；坐姿图是已批准的正面姿势锚点；A2仅作为192x208小尺寸轮廓和花纹可读性参考，不把它的粗描边画风混入C1。不要引用bone-walk-v1至v27、cycle-v2或RIFE产物。动作可以健康、轻快、自然，包括完整的小跑、挥爪和弹跳；不表现疼痛、虚弱、残疾或医疗问题。. Preserve silhouette, face, proportions, markings, palette, material, style, and props.
Style: Pet-safe sprite: compact full-body mascot, readable in a 192x208 cell, clear silhouette, simple face, stable palette/materials, and crisp edges for chroma-key extraction. Style `auto`: Infer the most appropriate pet-safe style from the user request and reference images, then keep that exact style consistent across every row. User style notes: 柔和半拟真触感插画，接近C1，不增加写实锐毛、强光泽、粗描边或卡通夸张；在192x208单元格和约120pt显示高度仍能读出折耳、圆脸、白鼻梁和经典漩涡纹。.
Animation continuity: keep apparent pet scale and baseline stable within the row unless the state itself intentionally changes vertical position, such as `jumping`. Move the pose within the slot instead of redrawing the pet larger or smaller frame to frame.

State action: Calm low-distraction resting loop: subtle breathing, tiny blink, slight head/body bob, and only quiet persona-preserving motion.

State requirements:
- CRITICAL: idle is the low-distraction baseline state and the first frame is also used as the reduced-motion static pet.
- Use only subtle idle motion: gentle breathing, a tiny blink, a slight head or body bob, a very small material sway, or another quiet motion that fits the pet persona.
- Keep the pet essentially in the same pose, facing direction, silhouette, markings, palette, and prop state across all 6 frames.
- Idle variation must stay calm but still read as animation; do not repeat effectively identical copies across the loop.
- Do not show waving, walking, running, jumping, talking, working, reviewing, emotional reactions, large gestures, item interactions, or new props.
- Feet, base, body, or object anchor should remain planted or nearly planted.
- The first and last frames should be very close visually so the loop feels calm and does not pop.

Clean extraction: crisp opaque edges, safe padding, no scenery, text, guide marks, checkerboard, shadows, glows, motion blur, speed lines, dust, detached effects, stray pixels, or chroma-key colors inside the pet.
