import Foundation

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
        let referenceIDs = package.manifest.pets.map(\.id)
        let loadedIDs = package.pets.map(\.manifest.id)

        for duplicate in duplicates(in: loadedIDs) {
            issues.append(
                ValidationIssue(
                    severity: .error,
                    code: "duplicate-loaded-pet",
                    message: "多个宠物使用同一 pet-id：\(duplicate)"
                )
            )
        }

        for (index, pet) in package.pets.enumerated() {
            let expectedID = referenceIDs[index]
            let path = "pets/\(expectedID)"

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
        if pet.manifest.art.canvas.count != 2
            || pet.manifest.art.canvas.contains(where: { $0 <= 0 })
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

        if pet.manifest.art.feetAnchor.count != 2 {
            issues.append(
                ValidationIssue(
                    severity: .error,
                    code: "invalid-feet-anchor",
                    message: "feetAnchor 必须包含两个坐标",
                    path: "\(path)/pet.json"
                )
            )
        }

        if pet.manifest.art.baseHeight <= 0 {
            issues.append(
                ValidationIssue(
                    severity: .error,
                    code: "invalid-base-height",
                    message: "baseHeight 必须大于 0",
                    path: "\(path)/pet.json"
                )
            )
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
        where pet.manifest.animations[name] == nil
        {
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
            if !value.isFinite || !(0 ... 1).contains(value) {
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
        where !weight.isFinite || !(0 ... 1).contains(weight)
        {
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
        where !weight.isFinite || weight < 0
        {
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
        requireFile(
            pet.directoryURL.appendingPathComponent("portrait.png"),
            displayPath: "\(path)/portrait.png",
            issues: &issues
        )

        for (animationName, animation) in pet.manifest.animations {
            for frame in animation.frames {
                let fileName = frame.hasSuffix(".png") ? frame : "\(frame).png"
                requireFile(
                    pet.directoryURL
                        .appendingPathComponent("frames")
                        .appendingPathComponent(fileName),
                    displayPath: "\(path)/frames/\(fileName)",
                    issueCode: "missing-animation-frame",
                    message: "动画 \(animationName) 引用的帧不存在",
                    issues: &issues
                )
            }
        }
    }

    private func requireFile(
        _ url: URL,
        displayPath: String,
        issueCode: String = "missing-file",
        message: String = "缺少必备文件",
        issues: inout [ValidationIssue]
    ) {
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
    }

    private func validateRelations(
        _ package: LoadedHouseholdPackage,
        issues: inout [ValidationIssue]
    ) {
        let petIDs = Set(package.pets.map(\.manifest.id))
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
                || !(0 ... 1).contains(relation.strength)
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
        let valid = value.range(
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
