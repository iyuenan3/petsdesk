# petsdesk 目标机诊断工具

这些工具只用于开发和验收，不进入正式 app。

## Desktop interaction probe

`PetsDeskInteractionProbe.swift` 提供一个受控的底层窗口，显示：

- 按钮实际收到的点击次数
- 文本框是否仍持有输入焦点
- 探针 app 是否仍是 active app 与 key window

编译并启动：

```bash
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer \
  xcrun swiftc \
  -parse-as-library \
  -framework AppKit \
  tools/PetsDeskInteractionProbe.swift \
  -o /private/tmp/petsdesk-interaction-probe

/private/tmp/petsdesk-interaction-probe
```

另开终端，以固定世界和输入日志启动 petsdesk：

```bash
PETSDESK_TEST_FREEZE_WORLD=1 \
PETSDESK_DEBUG_INPUT=1 \
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer \
  swift run petsdesk
```

真实鼠标验收顺序：

1. 点击未被宠物覆盖的按钮，计数增加。
2. 把一只宠物拖到按钮上，确认它随指针移动。
3. 点击宠物覆盖处，宠物出现轻回应，底层按钮计数不增加。
4. 把宠物拖走，再点击原位置，按钮计数增加。
5. 聚焦文本框，输入 `A`，点击宠物后输入 `B`，文本框应得到 `AB`，探针不应收到 `resigned-active`。
6. 按住宠物身体小范围左右往返，宠物连续出现抚摸反馈，但位置不随指针移动。
7. 拖宠物到左侧、右侧和 Dock 两侧，确认半个头可见且能重新拎出。
8. 分别执行“隐藏全部”和“全部放出”，确认逐只跑动且完整窗口没有视觉重叠。

## Event driver

`PetsDeskEventDriver.swift` 用于查看 petsdesk 窗口边界，并在系统允许发送合成事件时执行点击、拖拽和往返抚摸。运行 `petsdesk-event-driver` 不带参数可查看完整用法。

连续检查实际宠物小窗口是否相交：

```bash
/private/tmp/petsdesk-event-driver overlap-check petsdesk 15
```

输出中的 `min-windows` 和 `max-windows` 都应为 9，`overlap` 应为 `false`。全屏被动舞台会被尺寸过滤，不参与重叠判断。

2026-07-28 目标机验收结果：

- Computer Use 直接点击探针底层按钮，计数从 13 增加到 14。
- Maxwell 完成上述 1 至 6 步并确认通过。
- 进程内真实窗口事件自检记录到 1 次单击回应、一次按住往返的 5 次连续反馈，以及完整拖拽链。
- `overlap-check petsdesk 15` 解锁后复验采样 582 次，`min-windows=9`、`max-windows=9`、`overlap=false`。
