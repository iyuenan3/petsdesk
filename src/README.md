# Swift 源码

- `PetsDeskCore/`：家庭包、行为、关系、专注会话与模拟世界。
- `PetsDeskApp/`：AppKit 菜单栏应用和每显示器舞台。
- `PetsDeskValidate/`：家庭包命令行校验器。

根目录使用 Swift Package Manager。开发时执行：

```bash
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer swift build
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer swift test
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer swift run petsdesk
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer swift run petsdesk-validate <家庭包目录>
```

运行时可以通过 `PETSDESK_HOUSEHOLD` 指向家庭包，通过
`PETSDESK_OVERRIDES` 指向本地行为覆盖文件。未提供家庭包时显示九只矢量占位宠物。
