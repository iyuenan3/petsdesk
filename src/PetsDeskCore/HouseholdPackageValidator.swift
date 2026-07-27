import Foundation
import ImageIO

public enum ValidationSeverity: String, Codable, Sendable {
  case error
  case warning
}

public struct ValidationIssue: Equatable, Sendable {
  public var severity: ValidationSeverity
  public var code: String
  public var message: String
  public var path: String?

  public init(
    severity: ValidationSeverity,
    code: String,
    message: String,
    path: String? = nil
  ) {
    self.severity = severity
    self.code = code
    self.message = message
    self.path = path
  }
}

public struct ValidationReport: Equatable, Sendable {
  public var issues: [ValidationIssue]

  public init(issues: [ValidationIssue]) {
    self.issues = issues
  }

  public var errors: [ValidationIssue] {
    issues.filter { $0.severity == .error }
  }

  public var warnings: [ValidationIssue] {
    issues.filter { $0.severity == .warning }
  }

  public var isValid: Bool {
    errors.isEmpty
  }
}

public struct HouseholdPackageValidator: Sendable {
  private static let mandatoryCapabilities: Set<PetCapability> = [
    .walk,
    .sleep,
    .held,
    .fall,
    .land,
    .edgePeek,
    .pettingResponse,
  ]

  public init() {}

  public func validate(_ package: LoadedHouseholdPackage) -> ValidationReport {
    var issues: [ValidationIssue] = []

    validateSchemas(package, issues: &issues)
    validateHousehold(package, issues: &issues)
    validatePets(package, issues: &issues)
    validateRelations(package, issues: &issues)

    return ValidationReport(issues: issues)
  }

  private func validateSchemas(
    _ package: LoadedHouseholdPackage,
    issues: inout [ValidationIssue]
  ) {
    checkSchema(
      package.manifest.schema,
      expected: PetsDeskCore.supportedHouseholdSchema,
      path: "household.json",
      issues: &issues
    )
    checkSchema(
      package.relations.schema,
      expected: PetsDeskCore.supportedRelationsSchema,
      path: "relations.json",
      issues: &issues
    )

    for pet in package.pets {
      checkSchema(
        pet.manifest.schema,
        expected: PetsDeskCore.supportedPetSchema,
        path: "\(pet.manifest.id)/pet.json",
        issues: &issues
      )
      checkSchema(
        pet.behavior.schema,
        expected: PetsDeskCore.supportedBehaviorSchema,
        path: "\(pet.manifest.id)/behavior.json",
        issues: &issues
      )
    }
  }

  private func checkSchema(
    _ actual: Int,
    expected: Int,
    path: String,
    issues: inout [ValidationIssue]
  ) {
    guard actual == expected else {
      issues.append(
        ValidationIssue(
          severity: .error,
          code: "unsupported-schema",
          message: "schema \(actual) 不受支持，当前只支持 \(expected)",
          path: path
        )
      )
      return
    }
  }

  private func validateHousehold(
    _ package: LoadedHouseholdPackage,
    issues: inout [ValidationIssue]
  ) {
    validateSlug(
      package.manifest.id,
      label: "household-id",
      path: "household.json",
      issues: &issues
    )

    if package.manifest.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
      issues.append(
        ValidationIssue(
          severity: .error,
          code: "empty-household-name",
          message: "家庭名称不能为空",
          path: "household.json"
        )
      )
    }

    if package.manifest.pets.isEmpty {
      issues.append(
        ValidationIssue(
          severity: .error,
          code: "empty-household",
          message: "家庭包至少需要一只宠物",
          path: "household.json"
        )
      )
    }

    let referenceIDs = package.manifest.pets.map(\.id)
    for duplicate in duplicates(in: referenceIDs) {
      issues.append(
        ValidationIssue(
          severity: .error,
          code: "duplicate-pet-reference",
          message: "家庭清单重复引用 pet-id：\(duplicate)",
          path: "household.json"
        )
      )
    }

    if let delay = package.manifest.defaults?.userInactiveDelaySeconds,
      delay < 0
    {
      issues.append(
        ValidationIssue(
          severity: .error,
          code: "invalid-inactive-delay",
          message: "userInactiveDelaySeconds 不能小于 0",
          path: "household.json"
        )
      )
    }
  }

  private func validatePets(
    _ package: LoadedHouseholdPackage,
    issues: inout [ValidationIssue]
  ) {
    let loadedIDs = package.pets.map(\.manifest.id)

    if package.pets.isEmpty {
      issues.append(
        ValidationIssue(
          severity: .error,
          code: "no-loadable-pets",
          message: "家庭包中没有可加载的宠物"
        )
      )
    }

    for duplicate in duplicates(in: loadedIDs) {
      issues.append(
        ValidationIssue(
          severity: .error,
          code: "duplicate-loaded-pet",
          message: "多个宠物使用同一 pet-id：\(duplicate)"
        )
      )
    }

    for pet in package.pets {
      let expectedID = pet.reference?.id ?? pet.manifest.id
      let path = pet.reference?.path ?? "pets/\(expectedID)"

      validateSlug(
        expectedID,
        label: "pet-id",
        path: "household.json",
        issues: &issues
      )
      validateSlug(
        pet.manifest.id,
        label: "pet-id",
        path: "\(path)/pet.json",
        issues: &issues
      )

      if expectedID != pet.manifest.id {
        issues.append(
          ValidationIssue(
            severity: .error,
            code: "pet-id-mismatch",
            message: "家庭清单 id \(expectedID) 与 pet.json id \(pet.manifest.id) 不一致",
            path: "\(path)/pet.json"
          )
        )
      }

      if pet.behavior.petId != pet.manifest.id {
        issues.append(
          ValidationIssue(
            severity: .error,
            code: "behavior-pet-id-mismatch",
            message: "behavior.json 的 petId 必须与 pet.json 一致",
            path: "\(path)/behavior.json"
          )
        )
      }

      validateArt(pet, path: path, issues: &issues)
      validateCapabilities(pet, path: path, issues: &issues)
      validateAnimations(pet, path: path, issues: &issues)
      validateBehavior(pet, path: path, issues: &issues)
      validateFiles(pet, path: path, issues: &issues)
    }
  }

  private func validateArt(
    _ pet: LoadedPet,
    path: String,
    issues: inout [ValidationIssue]
  ) {
    if pet.manifest.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
      issues.append(
        ValidationIssue(
          severity: .error,
          code: "empty-pet-name",
          message: "宠物名称不能为空",
          path: "\(path)/pet.json"
        )
      )
    }

    if pet.manifest.art.style
      .trimmingCharacters(in: .whitespacesAndNewlines)
      .isEmpty
    {
      issues.append(
        ValidationIssue(
          severity: .error,
          code: "empty-art-style",
          message: "art.style 不能为空",
          path: "\(path)/pet.json"
        )
      )
    }

    if pet.manifest.art.canvas.count != 2
      || pet.manifest.art.canvas.contains(where: { !$0.isFinite || $0 <= 0 })
    {
      issues.append(
        ValidationIssue(
          severity: .error,
          code: "invalid-canvas",
          message: "canvas 必须包含两个大于 0 的数值",
          path: "\(path)/pet.json"
        )
      )
    }

    if pet.manifest.art.feetAnchor.count != 2
      || pet.manifest.art.feetAnchor.contains(where: { !$0.isFinite })
    {
      issues.append(
        ValidationIssue(
          severity: .error,
          code: "invalid-feet-anchor",
          message: "feetAnchor 必须包含两个坐标",
          path: "\(path)/pet.json"
        )
      )
    }

    if !pet.manifest.art.baseHeight.isFinite
      || pet.manifest.art.baseHeight <= 0
    {
      issues.append(
        ValidationIssue(
          severity: .error,
          code: "invalid-base-height",
          message: "baseHeight 必须大于 0",
          path: "\(path)/pet.json"
        )
      )
    }

    if pet.manifest.art.canvas.count == 2,
      pet.manifest.art.feetAnchor.count == 2
    {
      let canvas = pet.manifest.art.canvas
      let anchor = pet.manifest.art.feetAnchor
      if !(0...canvas[0]).contains(anchor[0])
        || !(0...canvas[1]).contains(anchor[1])
      {
        issues.append(
          ValidationIssue(
            severity: .error,
            code: "feet-anchor-outside-canvas",
            message: "feetAnchor 必须位于 canvas 范围内",
            path: "\(path)/pet.json"
          )
        )
      }
    }
  }

  private func validateCapabilities(
    _ pet: LoadedPet,
    path: String,
    issues: inout [ValidationIssue]
  ) {
    let capabilities = Set(pet.manifest.capabilities)
    let missing = Self.mandatoryCapabilities.subtracting(capabilities)

    for capability in missing.sorted(by: { $0.rawValue < $1.rawValue }) {
      issues.append(
        ValidationIssue(
          severity: .error,
          code: "missing-capability",
          message: "缺少 MVP 必备能力：\(capability.rawValue)",
          path: "\(path)/pet.json"
        )
      )
    }
  }

  private func validateAnimations(
    _ pet: LoadedPet,
    path: String,
    issues: inout [ValidationIssue]
  ) {
    let requiredAnimations = Set(
      ["idle"] + pet.manifest.capabilities.map(\.rawValue)
    )

    for name in requiredAnimations.sorted()
    where pet.manifest.animations[name] == nil {
      issues.append(
        ValidationIssue(
          severity: .error,
          code: "missing-animation",
          message: "能力 \(name) 没有对应动画",
          path: "\(path)/pet.json"
        )
      )
    }

    for (name, animation) in pet.manifest.animations {
      if animation.frames.isEmpty {
        issues.append(
          ValidationIssue(
            severity: .error,
            code: "empty-animation",
            message: "动画 \(name) 没有帧",
            path: "\(path)/pet.json"
          )
        )
      }

      if let fps = animation.fps, fps <= 0 {
        issues.append(
          ValidationIssue(
            severity: .error,
            code: "invalid-animation-fps",
            message: "动画 \(name) 的 fps 必须大于 0",
            path: "\(path)/pet.json"
          )
        )
      }

      if let speed = animation.speed, speed < 0 {
        issues.append(
          ValidationIssue(
            severity: .error,
            code: "invalid-animation-speed",
            message: "动画 \(name) 的 speed 不能小于 0",
            path: "\(path)/pet.json"
          )
        )
      }
    }
  }

  private func validateBehavior(
    _ pet: LoadedPet,
    path: String,
    issues: inout [ValidationIssue]
  ) {
    for (name, value) in pet.behavior.personality.namedValues {
      guard let value else {
        continue
      }
      if !value.isFinite || !(0...1).contains(value) {
        issues.append(
          ValidationIssue(
            severity: .error,
            code: "invalid-personality-value",
            message: "\(name) 必须在 0...1 之间",
            path: "\(path)/behavior.json"
          )
        )
      }
    }

    for (toy, weight) in pet.behavior.preferences.toys
    where !weight.isFinite || !(0...1).contains(weight) {
      issues.append(
        ValidationIssue(
          severity: .error,
          code: "invalid-toy-weight",
          message: "道具偏好 \(toy) 必须在 0...1 之间",
          path: "\(path)/behavior.json"
        )
      )
    }

    for (action, weight) in pet.behavior.preferences.actions
    where !weight.isFinite || weight < 0 {
      issues.append(
        ValidationIssue(
          severity: .error,
          code: "invalid-action-weight",
          message: "动作权重 \(action) 必须是有限的非负数",
          path: "\(path)/behavior.json"
        )
      )
    }
  }

  private func validateFiles(
    _ pet: LoadedPet,
    path: String,
    issues: inout [ValidationIssue]
  ) {
    validatePNG(
      relativePath: "portrait.png",
      inside: pet.directoryURL,
      displayPath: "\(path)/portrait.png",
      expectedCanvas: nil,
      issues: &issues
    )

    for (animationName, animation) in pet.manifest.animations {
      for frame in animation.frames {
        if frame.contains("/") || frame.contains("\\") || frame == "." || frame == ".." {
          issues.append(
            ValidationIssue(
              severity: .error,
              code: "unsafe-animation-frame-path",
              message: "动画帧必须是 frames 目录内的文件名",
              path: "\(path)/pet.json"
            )
          )
          continue
        }
        let fileName = frame.hasSuffix(".png") ? frame : "\(frame).png"
        validatePNG(
          relativePath: "frames/\(fileName)",
          inside: pet.directoryURL,
          displayPath: "\(path)/frames/\(fileName)",
          issueCode: "missing-animation-frame",
          message: "动画 \(animationName) 引用的帧不存在",
          expectedCanvas: pet.manifest.art.canvas,
          issues: &issues
        )
      }
    }

    for (layerName, layer) in pet.manifest.layers ?? [:] {
      let sources = [
        ("src", layer.src),
        ("open", layer.open),
        ("closed", layer.closed),
      ]
      for (field, source) in sources {
        guard let source else {
          continue
        }
        validatePNG(
          relativePath: source,
          inside: pet.directoryURL,
          displayPath: "\(path)/\(source)",
          issueCode: "missing-layer-image",
          message: "图层 \(layerName).\(field) 引用的图像不存在",
          expectedCanvas: nil,
          issues: &issues
        )
      }
    }
  }

  private func validatePNG(
    relativePath: String,
    inside root: URL,
    displayPath: String,
    issueCode: String = "missing-file",
    message: String = "缺少必备文件",
    expectedCanvas: [Double]?,
    issues: inout [ValidationIssue]
  ) {
    guard let url = safeURL(forRelativePath: relativePath, inside: root) else {
      issues.append(
        ValidationIssue(
          severity: .error,
          code: "unsafe-asset-path",
          message: "素材路径越过宠物目录",
          path: displayPath
        )
      )
      return
    }

    guard FileManager.default.fileExists(atPath: url.path) else {
      issues.append(
        ValidationIssue(
          severity: .error,
          code: issueCode,
          message: message,
          path: displayPath
        )
      )
      return
    }

    guard let source = CGImageSourceCreateWithURL(url as CFURL, nil),
      let properties = CGImageSourceCopyPropertiesAtIndex(
        source,
        0,
        nil
      ) as? [CFString: Any],
      let width = properties[kCGImagePropertyPixelWidth] as? NSNumber,
      let height = properties[kCGImagePropertyPixelHeight] as? NSNumber
    else {
      issues.append(
        ValidationIssue(
          severity: .error,
          code: "invalid-png",
          message: "PNG 无法解码",
          path: displayPath
        )
      )
      return
    }

    let hasAlpha =
      (properties[kCGImagePropertyHasAlpha] as? NSNumber)?
      .boolValue ?? false
    if !hasAlpha {
      issues.append(
        ValidationIssue(
          severity: .error,
          code: "missing-alpha-channel",
          message: "运行时 PNG 必须包含真实 alpha 通道",
          path: displayPath
        )
      )
    }

    if let expectedCanvas, expectedCanvas.count == 2 {
      let expectedWidth = Int(expectedCanvas[0].rounded())
      let expectedHeight = Int(expectedCanvas[1].rounded())
      if width.intValue != expectedWidth || height.intValue != expectedHeight {
        issues.append(
          ValidationIssue(
            severity: .error,
            code: "frame-size-mismatch",
            message:
              "动画帧尺寸必须与 canvas 一致，期望 \(expectedWidth)×\(expectedHeight)，实际 \(width)×\(height)",
            path: displayPath
          )
        )
      }
    }
  }

  private func safeURL(
    forRelativePath relativePath: String,
    inside root: URL
  ) -> URL? {
    guard !relativePath.isEmpty,
      !relativePath.hasPrefix("/")
    else {
      return nil
    }
    let standardizedRoot = root
      .standardizedFileURL
      .resolvingSymlinksInPath()
    let candidate = URL(
      fileURLWithPath: relativePath,
      relativeTo: standardizedRoot
    )
    .standardizedFileURL
    .resolvingSymlinksInPath()
    let rootPath =
      standardizedRoot.path.hasSuffix("/")
      ? standardizedRoot.path
      : standardizedRoot.path + "/"
    guard candidate.path.hasPrefix(rootPath) else {
      return nil
    }
    return candidate
  }

  private func validateRelations(
    _ package: LoadedHouseholdPackage,
    issues: inout [ValidationIssue]
  ) {
    let petIDs = Set(package.manifest.pets.map(\.id))
    var seen: Set<String> = []

    for relation in package.relations.relations {
      let key = "\(relation.from)\u{0}\(relation.to)"

      if !petIDs.contains(relation.from) {
        issues.append(
          ValidationIssue(
            severity: .error,
            code: "unknown-relation-source",
            message: "关系来源宠物不存在：\(relation.from)",
            path: "relations.json"
          )
        )
      }

      if !petIDs.contains(relation.to) {
        issues.append(
          ValidationIssue(
            severity: .error,
            code: "unknown-relation-target",
            message: "关系目标宠物不存在：\(relation.to)",
            path: "relations.json"
          )
        )
      }

      if relation.from == relation.to {
        issues.append(
          ValidationIssue(
            severity: .error,
            code: "self-relation",
            message: "宠物不能与自己建立关系：\(relation.from)",
            path: "relations.json"
          )
        )
      }

      if !seen.insert(key).inserted {
        issues.append(
          ValidationIssue(
            severity: .error,
            code: "duplicate-relation",
            message: "同一方向只能有一条当前关系：\(relation.from) → \(relation.to)",
            path: "relations.json"
          )
        )
      }

      if !relation.strength.isFinite
        || !(0...1).contains(relation.strength)
      {
        issues.append(
          ValidationIssue(
            severity: .error,
            code: "invalid-relation-strength",
            message: "关系强度必须在 0...1 之间",
            path: "relations.json"
          )
        )
      }
    }
  }

  private func validateSlug(
    _ value: String,
    label: String,
    path: String,
    issues: inout [ValidationIssue]
  ) {
    let range = NSRange(value.startIndex..<value.endIndex, in: value)
    let pattern = #"^[a-z0-9]+(?:-[a-z0-9]+)*$"#
    let valid =
      value.range(
        of: pattern,
        options: .regularExpression
      ).map { NSRange($0, in: value) == range } ?? false

    guard valid else {
      issues.append(
        ValidationIssue(
          severity: .error,
          code: "invalid-slug",
          message: "\(label) 必须是小写英文数字 slug：\(value)",
          path: path
        )
      )
      return
    }
  }

  private func duplicates(in values: [String]) -> [String] {
    var seen: Set<String> = []
    var duplicates: Set<String> = []
    for value in values where !seen.insert(value).inserted {
      duplicates.insert(value)
    }
    return duplicates.sorted()
  }
}
