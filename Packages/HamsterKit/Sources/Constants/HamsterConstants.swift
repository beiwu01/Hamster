//
//  HamsterConstants.swift
//
//
//  Created by morse on 2023/7/3.
//

import Foundation

/// Hamster 应用常量
public enum HamsterConstants {
  /// 原本写死的 AppGroup ID
  public static let defaultAppGroupName = "group.dev.fuxiao.app.Hamster"

  /// AppGroup ID
  /// 重新签名（例如全能签）后，证书给的 App Group 名字可能跟原本不同。
  /// 这里先读安装包里的 embedded.mobileprovision，用证书实际给的名字；读不到才用原本的名字。
  public static let appGroupName: String = resolveAppGroupName()

  /// 当前签名是否真的能拿到 App Group 共享目录
  public static var isAppGroupAvailable: Bool {
    FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: appGroupName) != nil
  }

  /// App Group 共享目录；拿不到时退回 App 自己的 Documents 目录，避免闪退
  public static var appGroupContainerURL: URL {
    if let url = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: appGroupName) {
      return url
    }
    let fallback = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
      .appendingPathComponent("AppGroupFallback", isDirectory: true)
    try? FileManager.default.createDirectory(at: fallback, withIntermediateDirectories: true)
    return fallback
  }

  private static func resolveAppGroupName() -> String {
    // 原本的名字能用，就直接用
    if FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: defaultAppGroupName) != nil {
      return defaultAppGroupName
    }
    // 键盘扩展的 Bundle 在 PlugIns 里面，App 本体的描述文件也试一下
    var candidates: [URL] = []
    if let url = Bundle.main.url(forResource: "embedded", withExtension: "mobileprovision") {
      candidates.append(url)
    }
    let mainAppURL = Bundle.main.bundleURL.deletingLastPathComponent().deletingLastPathComponent()
    candidates.append(mainAppURL.appendingPathComponent("embedded.mobileprovision"))

    for url in candidates {
      guard let groups = appGroups(inProvisionAt: url) else { continue }
      // 优先用能真正打开的
      if let usable = groups.first(where: {
        !$0.contains("*") && FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: $0) != nil
      }) {
        return usable
      }
    }
    return defaultAppGroupName
  }

  private static func appGroups(inProvisionAt url: URL) -> [String]? {
    guard let data = try? Data(contentsOf: url),
          let raw = String(data: data, encoding: .isoLatin1),
          let start = raw.range(of: "<?xml"),
          let end = raw.range(of: "</plist>", range: start.lowerBound ..< raw.endIndex)
    else { return nil }
    let plistString = String(raw[start.lowerBound ..< end.upperBound])
    guard let plistData = plistString.data(using: .isoLatin1),
          let plist = try? PropertyListSerialization.propertyList(from: plistData, format: nil) as? [String: Any],
          let entitlements = plist["Entitlements"] as? [String: Any],
          let groups = entitlements["com.apple.security.application-groups"] as? [String]
    else { return nil }
    return groups
  }

  /// iCloud ID
  public static let iCloudID = "iCloud.dev.fuxiao.app.hamsterapp"

  /// keyboard Bundle ID
  public static let keyboardBundleID = "dev.fuxiao.app.Hamster.HamsterKeyboard"

  /// 跳转至系统添加键盘URL
  public static let addKeyboardPath = "app-settings:root=General&path=Keyboard/KEYBOARDS"

  // MARK: RIME 数据目录常量

  /// RIME 预先构建的数据目录中
  public static let rimeSharedSupportPathName = "SharedSupport"

  /// RIME UserData目录
  public static let rimeUserPathName = "Rime"

  /// RIME 内置输入方案及配置zip包
  public static let inputSchemaZipFile = "SharedSupport.zip"

  /// 默认内置输入方案目录/包名（CC BY 4.0）
  public static let defaultRimeSchemaName = "wanxiang-mini"

  /// 默认内置输入方案 schema_id
  public static let defaultRimeSchemaId = "wanxiang"

  /// 仓内置用户方案 zip 包文件名
  public static let userDataZipFile = "\(defaultRimeSchemaName).zip"

  /// APP URL
  /// 注意: 此值需要与info.plist中的参数保持一致
  public static let appURL = "hamster://dev.fuxiao.app.hamster"
}
