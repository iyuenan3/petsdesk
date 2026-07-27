import Darwin
import Foundation
import PetsDeskCore

@main
enum PetsDeskValidateCommand {
  static func main() {
    let arguments = Array(CommandLine.arguments.dropFirst())
    guard arguments.count == 1 else {
      FileHandle.standardError.write(
        Data("用法：petsdesk-validate <家庭包目录>\n".utf8)
      )
      exit(64)
    }

    let packageURL = URL(
      fileURLWithPath: arguments[0],
      isDirectory: true
    )
    do {
      let package = try HouseholdPackageLoader().load(from: packageURL)
      let report = HouseholdPackageValidator().validate(package)
      for issue in report.issues {
        let location = issue.path.map { " [\($0)]" } ?? ""
        print("\(issue.severity.rawValue.uppercased()) \(issue.code)\(location)：\(issue.message)")
      }

      if report.isValid {
        print(
          "校验通过：\(package.manifest.name)，共 \(package.pets.count) 只宠物"
        )
        exit(0)
      } else {
        FileHandle.standardError.write(
          Data("校验失败：发现 \(report.errors.count) 个错误\n".utf8)
        )
        exit(1)
      }
    } catch {
      FileHandle.standardError.write(
        Data("无法加载家庭包：\(error.localizedDescription)\n".utf8)
      )
      exit(1)
    }
  }
}
