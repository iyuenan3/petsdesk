# 示例

- `overrides.example.json`：不修改家庭包素材的本地性格、偏好、生命阶段与定向关系覆盖。

复制示例后，把占位 `pet-id` 改成家庭包中真实存在的 ID。开发时可以这样加载：

```bash
PETSDESK_HOUSEHOLD=/path/to/example.petsdesk-family \
PETSDESK_OVERRIDES=/path/to/overrides.json \
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer \
swift run petsdesk
```

这些值只演示格式，不代表 Maxwell 家任何真实宠物。
