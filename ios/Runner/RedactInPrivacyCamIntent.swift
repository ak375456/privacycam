import AppIntents
import Foundation
import UniformTypeIdentifiers

struct RedactInPrivacyCamIntent: AppIntent {
  static let title: LocalizedStringResource = "Redact in PrivacyCam"
  static let description = IntentDescription(
    "Open a photo, video, or PDF in PrivacyCam for on-device redaction."
  )

  @available(iOS 26.0, *)
  static let supportedModes: IntentModes = .foreground(.deferred)
  static let openAppWhenRun = true

  @Parameter(
    title: "File",
    supportedTypeIdentifiers: ["public.image", "public.movie", "com.adobe.pdf"],
    inputConnectionBehavior: .connectToPreviousIntentResult
  )
  var file: IntentFile

  static var parameterSummary: some ParameterSummary {
    Summary("Redact \(\.$file) in PrivacyCam")
  }

  func perform() async throws -> some IntentResult {
    try PrivacyCamShortcutImports.stage(file)
    await MainActor.run {
      NotificationCenter.default.post(name: PrivacyCamShortcutImports.ready, object: nil)
    }
    return .result()
  }
}

struct PrivacyCamShortcuts: AppShortcutsProvider {
  static var appShortcuts: [AppShortcut] {
    AppShortcut(
      intent: RedactInPrivacyCamIntent(),
      phrases: ["Redact in \(.applicationName)"],
      shortTitle: "Redact in PrivacyCam",
      systemImageName: "eye.slash"
    )
  }
}

enum PrivacyCamShortcutImports {
  static let directoryName = "ShortcutImports"
  static let ready = Notification.Name("PrivacyCamShortcutImportReady")

  private enum ImportError: LocalizedError {
    case unsupportedFile
    case unreadableFile
    case importUnavailable
    case videoTooLarge

    var errorDescription: String? {
      switch self {
      case .unsupportedFile: return "Choose an image, video, or PDF."
      case .unreadableFile: return "PrivacyCam couldn’t read the selected file."
      case .importUnavailable: return "PrivacyCam couldn’t prepare the file. Please try again."
      case .videoTooLarge: return "This video is larger than 600 MB. Choose a smaller video."
      }
    }
  }

  private enum MediaKind: String {
    case image, video, pdf

    init?(type: UTType) {
      if type.conforms(to: .image) { self = .image }
      else if type.conforms(to: .movie) { self = .video }
      else if type.conforms(to: .pdf) { self = .pdf }
      else { return nil }
    }

    var defaultExtension: String {
      switch self {
      case .image: return "png"
      case .video: return "mp4"
      case .pdf: return "pdf"
      }
    }
  }

  static func stage(_ file: IntentFile) throws {
    let fm = FileManager.default
    guard let group = Bundle.main.object(forInfoDictionaryKey: "AppGroupId") as? String,
          let container = fm.containerURL(forSecurityApplicationGroupIdentifier: group) else {
      throw ImportError.importUnavailable
    }
    let filename = (file.filename as NSString).lastPathComponent
    let filenameType = UTType(filenameExtension: (filename as NSString).pathExtension)
    let types = [file.type, filenameType].compactMap { $0 }
    guard let type = types.first(where: { MediaKind(type: $0) != nil }),
          let kind = MediaKind(type: type) else {
      throw ImportError.unsupportedFile
    }
    let matchingFilenameType = filenameType.flatMap { MediaKind(type: $0) == kind ? $0 : nil }
    let fileExtension = type.preferredFilenameExtension
      ?? matchingFilenameType?.preferredFilenameExtension ?? kind.defaultExtension
    let stem = (filename as NSString).deletingPathExtension
    let safeStem = stem.isEmpty || stem.hasPrefix(".") ? "Shared file" : String(stem.prefix(55))

    let inbox = container.appendingPathComponent(directoryName, isDirectory: true)
    let timestamp = Int(Date().timeIntervalSince1970 * 1000)
    let identifier = "\(timestamp)-\(kind.rawValue)-\(UUID().uuidString)"
    let staging = inbox.appendingPathComponent(".\(identifier)", isDirectory: true)
    let destination = staging.appendingPathComponent(safeStem).appendingPathExtension(fileExtension)
    try fm.createDirectory(at: staging, withIntermediateDirectories: true)
    defer { try? fm.removeItem(at: staging) }

    let maximumVideoSize = 600 * 1024 * 1024
    if let source = file.fileURL {
      let scoped = source.startAccessingSecurityScopedResource()
      defer { if scoped { source.stopAccessingSecurityScopedResource() } }
      let values = try source.resourceValues(forKeys: [.fileSizeKey, .isRegularFileKey])
      guard values.isRegularFile == true, let size = values.fileSize, size > 0 else {
        throw ImportError.unreadableFile
      }
      if kind == .video && size > maximumVideoSize { throw ImportError.videoTooLarge }
      try fm.copyItem(at: source, to: destination)
    } else {
      let data = file.data
      guard !data.isEmpty else { throw ImportError.unreadableFile }
      if kind == .video && data.count > maximumVideoSize { throw ImportError.videoTooLarge }
      try data.write(to: destination, options: .atomic)
    }
    try fm.moveItem(at: staging, to: inbox.appendingPathComponent(identifier, isDirectory: true))
  }
}
