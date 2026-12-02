//
//  AttachmentSettings.swift
//  SMITestApp
//
//  Created by Jeremy Wright on 2026-12-01.
//

import SwiftUI
import SMIClientCore

typealias AttachmentStore = SettingsStore<AttachmentSettings.SettingsKeys>

struct AttachmentSettings: View {
    static let header = "Attachment Settings"
    static let defaultMaxFileSize: UInt = 0
    static let maxFileSizeLowerBound: UInt = 0
    static let maxFileSizeUpperBound: UInt = 25 * 1024 * 1024
    static let maxFileSizeStep: UInt = 1024 * 1024
    static let defaultMaxAttachments: UInt = 10
    static let maxAttachmentsLowerBound: UInt = 0
    static let maxAttachmentsUpperBound: UInt = 10
    static let maxAttachmentsStep: UInt = 1
    static let toastWidth: Double = 320

    enum FileTypeCategory: String, CaseIterable, Identifiable {
        case image
        case video
        case audio
        case text
        case other

        var id: String { rawValue }

        var title: String {
            switch self {
            case .image: return "Images"
            case .video: return "Videos"
            case .audio: return "Audio"
            case .text: return "Text"
            case .other: return "Other"
            }
        }

        var defaultFileExtensions: [String] {
            switch self {
            case .image: return AttachmentSettings.uniqueFileExtensions(AllowedFileTypes.defaultImage)
            case .video: return AttachmentSettings.uniqueFileExtensions(AllowedFileTypes.defaultVideo)
            case .audio: return AttachmentSettings.uniqueFileExtensions(AllowedFileTypes.defaultAudio)
            case .text: return AttachmentSettings.uniqueFileExtensions(AllowedFileTypes.defaultText)
            case .other: return AttachmentSettings.uniqueFileExtensions(AllowedFileTypes.defaultOther)
            }
        }

        var settingsKey: SettingsKeys {
            switch self {
            case .image: return .attachmentAllowedImageTypes
            case .video: return .attachmentAllowedVideoTypes
            case .audio: return .attachmentAllowedAudioTypes
            case .text: return .attachmentAllowedTextTypes
            case .other: return .attachmentAllowedOtherTypes
            }
        }

        func fileExtensions(in allowedFileTypes: any AllowedFileTypesProtocol) -> [String] {
            switch self {
            case .image: return allowedFileTypes.image
            case .video: return allowedFileTypes.video
            case .audio: return allowedFileTypes.audio
            case .text: return allowedFileTypes.text
            case .other: return allowedFileTypes.other
            }
        }
    }

    enum SettingsKeys: String, Settings {
        public var id: String { rawValue }

        var defaultValue: Any {
            switch self {
            case .attachmentMaxFileSize: return AttachmentSettings.defaultMaxFileSize
            case .attachmentMaxAttachments: return AttachmentSettings.defaultMaxAttachments
            case .attachmentAllowedImageTypes: return FileTypeCategory.image.defaultFileExtensions
            case .attachmentAllowedVideoTypes: return FileTypeCategory.video.defaultFileExtensions
            case .attachmentAllowedAudioTypes: return FileTypeCategory.audio.defaultFileExtensions
            case .attachmentAllowedTextTypes: return FileTypeCategory.text.defaultFileExtensions
            case .attachmentAllowedOtherTypes: return FileTypeCategory.other.defaultFileExtensions
            }
        }

        var resettable: Bool {
            switch self {
            case .attachmentMaxFileSize: return true
            case .attachmentMaxAttachments: return true
            case .attachmentAllowedImageTypes: return true
            case .attachmentAllowedVideoTypes: return true
            case .attachmentAllowedAudioTypes: return true
            case .attachmentAllowedTextTypes: return true
            case .attachmentAllowedOtherTypes: return true
            }
        }

        static func handleReset() {}

        case attachmentMaxFileSize
        case attachmentMaxAttachments
        case attachmentAllowedImageTypes
        case attachmentAllowedVideoTypes
        case attachmentAllowedAudioTypes
        case attachmentAllowedTextTypes
        case attachmentAllowedOtherTypes
    }

    static func normalizedFileExtension(_ fileExtension: String) -> String {
        var normalized = fileExtension.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        while normalized.hasPrefix(".") {
            normalized.removeFirst()
        }

        return normalized
    }

    static func uniqueFileExtensions(_ fileExtensions: [String]) -> [String] {
        var seenFileExtensions = Set<String>()
        return fileExtensions
            .map(normalizedFileExtension)
            .filter { !$0.isEmpty && seenFileExtensions.insert($0).inserted }
    }

    @StateObject var store: AttachmentStore = AttachmentStore()
    @Binding var toast: Toast?

    let coreConfiguration: () -> Configuration

    init(toast: Binding<Toast?>, coreConfiguration: @escaping () -> Configuration) {
        self._toast = toast
        self.coreConfiguration = coreConfiguration
    }

    private var maxFileSizeBinding: Binding<Double> {
        Binding(get: { Double(store.attachmentMaxFileSize) },
                set: { newValue in store.attachmentMaxFileSize = UInt(max(newValue, 0).rounded()) })
    }

    private var maxAttachmentsBinding: Binding<Double> {
        Binding(get: { Double(store.attachmentMaxAttachments) },
                set: { newValue in store.attachmentMaxAttachments = UInt(max(newValue, 0).rounded()) })
    }

    var body: some View {
        SettingsSection(Self.header, developerOnly: true) {
            SettingsSlider("Max File Size",
                           developerOnly: true,
                           value: maxFileSizeBinding,
                           lowerBound: Double(Self.maxFileSizeLowerBound),
                           upperBound: Double(Self.maxFileSizeUpperBound),
                           step: Double(Self.maxFileSizeStep))

            SettingsSlider("Max Number of Attachments",
                           developerOnly: true,
                           value: maxAttachmentsBinding,
                           lowerBound: Double(Self.maxAttachmentsLowerBound),
                           upperBound: Double(Self.maxAttachmentsUpperBound),
                           step: Double(Self.maxAttachmentsStep))

            SettingsNavigationLink("Manage Allowed File Types", developerOnly: true) {
                AllowedFileTypesList(store: store, toast: $toast, coreConfiguration: coreConfiguration)
            }
            .accessibilityLabel("Manage Allowed File Types")
            .accessibilityHint("Opens the allowed file types for each attachment category")
            .accessibilityIdentifier("AttachmentSettings.manageAllowedFileTypes.link")
        }
    }
}

struct AllowedFileTypesList: View {
    @ObservedObject var store: AttachmentStore
    @Binding var toast: Toast?
    @State private var isSyncing: Bool = false

    let coreConfiguration: () -> Configuration

    var body: some View {
        Form {
            ForEach(AttachmentSettings.FileTypeCategory.allCases) { category in
                SettingsNavigationLink("\(category.title) (\(store.allowedFileExtensions(for: category).count))", developerOnly: true) {
                    AllowedFileTypesEditor(category: category, store: store)
                }
                .accessibilityLabel("\(category.title) file types, \(store.allowedFileExtensions(for: category).count) allowed")
                .accessibilityHint("Opens the list of allowed \(category.title.lowercased()) file extensions")
                .accessibilityIdentifier("AttachmentSettings.\(category.rawValue).link")
            }

            SettingsButton(developerOnly: true, action: syncWithRemoteConfiguration) {
                HStack {
                    Text("Sync with Remote Config")
                    if isSyncing {
                        Spacer()
                        ProgressView()
                    }
                }
            }
            .disabled(isSyncing)
            .accessibilityLabel("Sync with Remote Config")
            .accessibilityHint("Replaces the allowed file types with the ones from the current remote configuration")
            .accessibilityIdentifier("AttachmentSettings.syncRemoteConfig")

            SettingsButton(developerOnly: true, action: store.resetAllowedFileTypes) {
                Text("Reset File Types to Defaults")
            }
            .accessibilityLabel("Reset File Types to Defaults")
            .accessibilityHint("Restores the SDK default allowed file types for every category")
            .accessibilityIdentifier("AttachmentSettings.resetFileTypes")
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Allowed File Types")
        .accessibilityHint("Lists the attachment categories and how many file types each allows")
        .accessibilityIdentifier("AllowedFileTypesList")
        .navigationTitle("Allowed File Types")
        .toastView(toast: $toast)
    }

    private func syncWithRemoteConfiguration() {
        self.isSyncing = true

        let coreClient = CoreFactory.create(withConfig: self.coreConfiguration())
        coreClient.retrieveRemoteConfiguration { remoteConfiguration, error in
            DispatchQueue.main.async {
                self.isSyncing = false

                guard let remoteConfiguration else {
                    let message = error?.localizedDescription ?? "No remote configuration received"
                    self.toast = Toast(style: .error, message: message, width: AttachmentSettings.toastWidth)
                    return
                }

                guard let allowedFileTypes = remoteConfiguration.attachmentConfiguration?.allowedFileTypes else {
                    self.toast = Toast(style: .warning,
                                       message: "Remote configuration has no allowed file types",
                                       width: AttachmentSettings.toastWidth)
                    return
                }

                self.store.updateAllowedFileTypes(with: allowedFileTypes)
                self.toast = Toast(style: .success, message: "Allowed file types synced from remote config", width: AttachmentSettings.toastWidth)
            }
        }
    }
}

struct AllowedFileTypesEditor: View {
    let category: AttachmentSettings.FileTypeCategory

    @ObservedObject var store: AttachmentStore
    @State private var newFileExtension: String = ""

    private var fileExtensions: [String] {
        store.allowedFileExtensions(for: category)
    }

    private var normalizedNewFileExtension: String {
        AttachmentSettings.normalizedFileExtension(newFileExtension)
    }

    private var canAddFileExtension: Bool {
        !normalizedNewFileExtension.isEmpty && !fileExtensions.contains(normalizedNewFileExtension)
    }

    var body: some View {
        Form {
            Section("Add \(category.title) Type") {
                HStack {
                    TextField("Extension", text: $newFileExtension)
                        .textFieldStyle(RoundedBorderTextFieldStyle())
                        .autocorrectionDisabled()
                        .textInputAutocapitalization(.never)
                        .onSubmit(addFileExtension)
                        .accessibilityLabel("New \(category.title.lowercased()) file extension")
                        .accessibilityIdentifier("AllowedFileTypesEditor.\(category.rawValue).input")

                    Button("Add", action: addFileExtension)
                        .disabled(!canAddFileExtension)
                        .accessibilityLabel("Add \(category.title.lowercased()) file extension")
                        .accessibilityHint("Adds the entered extension to the allowed \(category.title.lowercased()) file types")
                        .accessibilityIdentifier("AllowedFileTypesEditor.\(category.rawValue).add")
                }
            }

            Section {
                if fileExtensions.isEmpty {
                    Text("No \(category.title.lowercased()) file types are allowed")
                        .foregroundColor(.secondary)
                }

                ForEach(fileExtensions, id: \.self) { fileExtension in
                    Text(fileExtension)
                        .font(.system(.body, design: .monospaced))
                        .accessibilityLabel(fileExtension)
                        .accessibilityIdentifier("AllowedFileTypesEditor.\(category.rawValue).\(fileExtension)")
                }
                .onDelete(perform: removeFileExtensions)
            } header: {
                Text("Allowed \(category.title) (\(fileExtensions.count))")
            }

            Section {
                Button("Reset to Defaults", role: .destructive) {
                    self.store.setAllowedFileExtensions(self.category.defaultFileExtensions, for: self.category)
                }
                .accessibilityLabel("Reset \(category.title.lowercased()) file types to defaults")
                .accessibilityIdentifier("AllowedFileTypesEditor.\(category.rawValue).reset")
            }
        }
        .navigationTitle(category.title)
    }

    private func addFileExtension() {
        guard canAddFileExtension else { return }

        store.setAllowedFileExtensions(fileExtensions + [normalizedNewFileExtension], for: category)
        newFileExtension = ""
    }

    private func removeFileExtensions(at offsets: IndexSet) {
        var remainingFileExtensions = fileExtensions
        remainingFileExtensions.remove(atOffsets: offsets)
        store.setAllowedFileExtensions(remainingFileExtensions, for: category)
    }
}

// MARK: - UserDefault Wrappers
extension AttachmentStore {
    var attachmentMaxFileSize: UInt {
        get {
            guard let storedValue = userDefaults.object(forKey: Keys.attachmentMaxFileSize.rawValue) as? NSNumber else {
                return AttachmentSettings.defaultMaxFileSize
            }

            return storedValue.uintValue
        }
        set { userDefaults.set(newValue, forKey: Keys.attachmentMaxFileSize.rawValue) }
    }

    var attachmentMaxAttachments: UInt {
        get {
            guard let storedValue = userDefaults.object(forKey: Keys.attachmentMaxAttachments.rawValue) as? NSNumber else {
                return AttachmentSettings.defaultMaxAttachments
            }

            return storedValue.uintValue
        }
        set { userDefaults.set(newValue, forKey: Keys.attachmentMaxAttachments.rawValue) }
    }

    func allowedFileExtensions(for category: AttachmentSettings.FileTypeCategory) -> [String] {
        userDefaults.stringArray(forKey: category.settingsKey.rawValue) ?? []
    }

    func setAllowedFileExtensions(_ fileExtensions: [String], for category: AttachmentSettings.FileTypeCategory) {
        userDefaults.set(AttachmentSettings.uniqueFileExtensions(fileExtensions), forKey: category.settingsKey.rawValue)
    }
}

// MARK: - Allowed File Types
extension AttachmentStore {
    var allowedFileTypes: AllowedFileTypes {
        AllowedFileTypes(image: allowedFileExtensions(for: .image),
                         video: allowedFileExtensions(for: .video),
                         audio: allowedFileExtensions(for: .audio),
                         text: allowedFileExtensions(for: .text),
                         other: allowedFileExtensions(for: .other))
    }

    func updateAllowedFileTypes(with allowedFileTypes: any AllowedFileTypesProtocol) {
        AttachmentSettings.FileTypeCategory.allCases.forEach { category in
            setAllowedFileExtensions(category.fileExtensions(in: allowedFileTypes), for: category)
        }
    }

    func resetAllowedFileTypes() {
        AttachmentSettings.FileTypeCategory.allCases.forEach { category in
            setAllowedFileExtensions(category.defaultFileExtensions, for: category)
        }
    }
}

#Preview {
    Form {
        AttachmentSettings(toast: .constant(nil)) {
            Configuration(serviceAPI: URL(fileURLWithPath: "/"), organizationId: "", developerName: "")
        }
    }
}
