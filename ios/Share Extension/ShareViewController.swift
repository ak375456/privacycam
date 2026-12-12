import UIKit
import UniformTypeIdentifiers

final class ShareViewController: UIViewController {
  private enum ImportError: Error {
    case unavailable
    case unsupported
    case videoTooLarge
  }

  private let titleLabel = UILabel()
  private let messageLabel = UILabel()
  private let progressView = UIActivityIndicatorView(style: .medium)
  private let doneButton = UIButton(type: .system)

  override func viewDidLoad() {
    super.viewDidLoad()
    setUpView()
    Task { await importAttachments() }
  }

  private func setUpView() {
    view.backgroundColor = .systemBackground
    titleLabel.font = .preferredFont(forTextStyle: .title2)
    titleLabel.text = "Importing into PrivacyCam"
    titleLabel.accessibilityTraits = .header
    messageLabel.font = .preferredFont(forTextStyle: .body)
    messageLabel.textColor = .secondaryLabel
    for label in [titleLabel, messageLabel] {
      label.numberOfLines = 0
      label.textAlignment = .center
      label.adjustsFontForContentSizeCategory = true
    }
    progressView.startAnimating()

    var configuration = UIButton.Configuration.filled()
    configuration.title = "Done"
    configuration.baseBackgroundColor = UIColor(red: 0.08, green: 0.42, blue: 0.33, alpha: 1)
    configuration.cornerStyle = .medium
    doneButton.configuration = configuration
    doneButton.isHidden = true
    doneButton.addAction(UIAction { [weak self] _ in
      self?.extensionContext?.completeRequest(returningItems: nil)
    }, for: .touchUpInside)

    let stack = UIStackView(arrangedSubviews: [titleLabel, messageLabel, progressView, doneButton])
    stack.axis = .vertical
    stack.spacing = 16
    stack.translatesAutoresizingMaskIntoConstraints = false
    let scrollView = UIScrollView()
    scrollView.translatesAutoresizingMaskIntoConstraints = false
    view.addSubview(scrollView)
    scrollView.addSubview(stack)
    let safe = view.safeAreaLayoutGuide
    let content = scrollView.contentLayoutGuide
    NSLayoutConstraint.activate([
      scrollView.topAnchor.constraint(equalTo: safe.topAnchor),
      scrollView.bottomAnchor.constraint(equalTo: safe.bottomAnchor),
      scrollView.leadingAnchor.constraint(equalTo: safe.leadingAnchor),
      scrollView.trailingAnchor.constraint(equalTo: safe.trailingAnchor),
      stack.topAnchor.constraint(equalTo: content.topAnchor, constant: 32),
      stack.bottomAnchor.constraint(equalTo: content.bottomAnchor, constant: -32),
      stack.leadingAnchor.constraint(equalTo: content.leadingAnchor, constant: 24),
      stack.trailingAnchor.constraint(equalTo: content.trailingAnchor, constant: -24),
      stack.widthAnchor.constraint(equalTo: scrollView.frameLayoutGuide.widthAnchor, constant: -48),
      doneButton.heightAnchor.constraint(greaterThanOrEqualToConstant: 48),
    ])
  }

  private func importAttachments() async {
    let providers = (extensionContext?.inputItems as? [NSExtensionItem] ?? [])
      .flatMap { $0.attachments ?? [] }
    do {
      guard (1...10).contains(providers.count) else { throw ImportError.unsupported }
      try await stage(providers)
      titleLabel.text = "Ready in PrivacyCam"
      messageLabel.text = providers.count == 1
        ? "Open PrivacyCam to review and redact the shared file."
        : "Open PrivacyCam to review and redact the shared photos."
    } catch ImportError.videoTooLarge {
      titleLabel.text = "Video is too large"
      messageLabel.text = "Choose a video smaller than 600 MB."
    } catch {
      titleLabel.text = "Couldn’t import"
      messageLabel.text = "Share one video, one PDF, or up to 10 photos."
    }
    progressView.stopAnimating()
    doneButton.isHidden = false
    UIAccessibility.post(notification: .screenChanged, argument: titleLabel)
  }

  private func stage(_ providers: [NSItemProvider]) async throws {
    let fm = FileManager.default
    guard let group = Bundle.main.object(forInfoDictionaryKey: "AppGroupId") as? String,
          let container = fm.containerURL(forSecurityApplicationGroupIdentifier: group) else {
      throw ImportError.unavailable
    }
    let inbox = container.appendingPathComponent("IncomingShares", isDirectory: true)
    let id = "\(Int(Date().timeIntervalSince1970 * 1000))-\(UUID().uuidString)"
    let staging = inbox.appendingPathComponent(".\(id)", isDirectory: true)
    try fm.createDirectory(at: staging, withIntermediateDirectories: true)
    defer { try? fm.removeItem(at: staging) }
    for (index, provider) in providers.enumerated() {
      let destination = staging.appendingPathComponent(String(format: "%02d", index))
      let file = try await copy(provider, to: destination)
      if providers.count > 1 &&
          UTType(filenameExtension: file.pathExtension)?.conforms(to: .image) != true {
        throw ImportError.unsupported
      }
    }
    try fm.moveItem(at: staging, to: inbox.appendingPathComponent(id, isDirectory: true))
  }

  private func copy(_ provider: NSItemProvider, to destination: URL) async throws -> URL {
    let types = provider.registeredTypeIdentifiers.compactMap { UTType($0) }
    let supported = types.filter(Self.isSupported)
    for type in supported {
      do {
        return try await copyRepresentation(provider, type: type, to: destination)
      } catch ImportError.videoTooLarge {
        throw ImportError.videoTooLarge
      } catch {
        // Try the other file representations the source app offers.
      }
    }
    if provider.hasItemConformingToTypeIdentifier(UTType.fileURL.identifier) {
      do {
        return try await copyItem(provider, type: .fileURL, to: destination)
      } catch ImportError.videoTooLarge {
        throw ImportError.videoTooLarge
      } catch {
        // Screenshots and other images may only be available as data.
      }
    }
    if let type = supported.first(where: { !$0.conforms(to: .movie) }) {
      return try await copyItem(provider, type: type, to: destination)
    }
    throw ImportError.unsupported
  }

  private func copyRepresentation(
    _ provider: NSItemProvider, type: UTType, to destination: URL
  ) async throws -> URL {
    try await withCheckedThrowingContinuation { continuation in
      provider.loadFileRepresentation(forTypeIdentifier: type.identifier) { url, error in
        continuation.resume(with: Result {
          guard let url else { throw error ?? ImportError.unavailable }
          return try Self.copyFile(url, type: type, to: destination)
        })
      }
    }
  }

  private func copyItem(
    _ provider: NSItemProvider, type: UTType, to destination: URL
  ) async throws -> URL {
    try await withCheckedThrowingContinuation { continuation in
      provider.loadItem(forTypeIdentifier: type.identifier, options: nil) { item, error in
        continuation.resume(with: Result {
          if let url = item as? URL, url.isFileURL {
            return try Self.copyFile(url, type: type, to: destination)
          }
          if let data = item as? Data, type != .fileURL {
            let file = destination.appendingPathExtension(
              type.preferredFilenameExtension ?? "png"
            )
            try data.write(to: file, options: .atomic)
            return file
          }
          if let image = item as? UIImage, let data = image.pngData() {
            let file = destination.appendingPathExtension("png")
            try data.write(to: file, options: .atomic)
            return file
          }
          throw error ?? ImportError.unsupported
        })
      }
    }
  }

  nonisolated private static func copyFile(_ source: URL, type: UTType, to destination: URL) throws -> URL {
    let sourceType = UTType(filenameExtension: source.pathExtension)
    let fileType = sourceType.flatMap { isSupported($0) ? $0 : nil } ?? type
    guard isSupported(fileType) else {
      throw ImportError.unsupported
    }
    let isMovie = fileType.conforms(to: .movie)
    let file = destination.appendingPathExtension(
      fileType.preferredFilenameExtension ?? (isMovie ? "mov" : "png")
    )
    let scoped = source.startAccessingSecurityScopedResource()
    defer { if scoped { source.stopAccessingSecurityScopedResource() } }
    if isMovie,
       let size = try source.resourceValues(forKeys: [.fileSizeKey]).fileSize,
       size > 600 * 1024 * 1024 {
      throw ImportError.videoTooLarge
    }
    try FileManager.default.copyItem(at: source, to: file)
    return file
  }

  nonisolated private static func isSupported(_ type: UTType) -> Bool {
    type.conforms(to: .image) || type.conforms(to: .pdf) || type.conforms(to: .movie)
  }
}
