import Foundation

public enum HouseholdPackageLoadError: Error, Equatable, LocalizedError {
  case missingFile(String)
  case unsafePath(String)
  case unreadableFile(String)
  case decodingFailure(path: String, reason: String)
  case petLoadFailure(petID: String, reason: String)

  public var errorDescription: String? {
    switch self {
    case .missingFile(let path):
      "缺少文件：\(path)"
    case .unsafePath(let path):
      "包内路径越过家庭包根目录：\(path)"
    case .unreadableFile(let path):
      "无法读取文件：\(path)"
    case .decodingFailure(let path, let reason):
      "无法解析 \(path)：\(reason)"
    case .petLoadFailure(let petID, let reason):
      "无法加载宠物 \(petID)：\(reason)"
    }
  }
}

public struct HouseholdPackageLoader: Sendable {
  public init() {}

  public func load(from packageRoot: URL) throws -> LoadedHouseholdPackage {
    let result = try loadRecovering(from: packageRoot)
    if let rejected = result.rejectedPets.first {
      throw HouseholdPackageLoadError.petLoadFailure(
        petID: rejected.reference.id,
        reason: rejected.reason
      )
    }
    return result.package
  }

  public func loadRecovering(
    from packageRoot: URL
  ) throws -> HouseholdPackageImportResult {
    let root = packageRoot
      .standardizedFileURL
      .resolvingSymlinksInPath()

    let householdURL = root.appendingPathComponent("household.json")
    let relationsURL = root.appendingPathComponent("relations.json")

    let manifest: HouseholdManifest = try decode(
      HouseholdManifest.self,
      from: householdURL,
      relativeTo: root
    )
    let relations: RelationsDocument = try decode(
      RelationsDocument.self,
      from: relationsURL,
      relativeTo: root
    )

    var pets: [LoadedPet] = []
    var rejectedPets: [RejectedPet] = []
    for reference in manifest.pets {
      do {
        let petDirectory = try safeURL(
          forRelativePath: reference.path,
          inside: root
        )
        let petManifest: PetManifest = try decode(
          PetManifest.self,
          from: petDirectory.appendingPathComponent("pet.json"),
          relativeTo: root
        )
        let behavior: BehaviorProfile = try decode(
          BehaviorProfile.self,
          from: petDirectory.appendingPathComponent("behavior.json"),
          relativeTo: root
        )

        pets.append(
          LoadedPet(
            directoryURL: petDirectory,
            reference: reference,
            manifest: petManifest,
            behavior: behavior
          )
        )
      } catch let error as HouseholdPackageLoadError {
        if case .unsafePath = error {
          throw error
        }
        rejectedPets.append(
          RejectedPet(
            reference: reference,
            reason: error.localizedDescription
          )
        )
      } catch {
        rejectedPets.append(
          RejectedPet(
            reference: reference,
            reason: error.localizedDescription
          )
        )
      }
    }

    return HouseholdPackageImportResult(
      package: LoadedHouseholdPackage(
        rootURL: root,
        manifest: manifest,
        pets: pets,
        relations: relations
      ),
      rejectedPets: rejectedPets
    )
  }

  private func decode<T: Decodable>(
    _ type: T.Type,
    from fileURL: URL,
    relativeTo root: URL
  ) throws -> T {
    guard isContained(fileURL, in: root) else {
      throw HouseholdPackageLoadError.unsafePath(
        fileURL.path
      )
    }

    guard FileManager.default.fileExists(atPath: fileURL.path) else {
      throw HouseholdPackageLoadError.missingFile(
        relativePath(of: fileURL, from: root)
      )
    }

    let data: Data
    do {
      data = try Data(contentsOf: fileURL)
    } catch {
      throw HouseholdPackageLoadError.unreadableFile(
        relativePath(of: fileURL, from: root)
      )
    }

    do {
      return try JSONDecoder().decode(type, from: data)
    } catch {
      throw HouseholdPackageLoadError.decodingFailure(
        path: relativePath(of: fileURL, from: root),
        reason: String(describing: error)
      )
    }
  }

  private func safeURL(
    forRelativePath relativePath: String,
    inside root: URL
  ) throws -> URL {
    guard !relativePath.isEmpty else {
      throw HouseholdPackageLoadError.unsafePath(relativePath)
    }

    let candidate = URL(
      fileURLWithPath: relativePath,
      relativeTo: root
    )
    .standardizedFileURL
    .resolvingSymlinksInPath()

    guard isContained(candidate, in: root) else {
      throw HouseholdPackageLoadError.unsafePath(relativePath)
    }

    return candidate
  }

  private func isContained(_ candidate: URL, in root: URL) -> Bool {
    let rootPath = root.path.hasSuffix("/") ? root.path : root.path + "/"
    return candidate.path == root.path || candidate.path.hasPrefix(rootPath)
  }

  private func relativePath(of fileURL: URL, from root: URL) -> String {
    let rootPath = root.path.hasSuffix("/") ? root.path : root.path + "/"
    guard fileURL.path.hasPrefix(rootPath) else {
      return fileURL.path
    }
    return String(fileURL.path.dropFirst(rootPath.count))
  }
}
