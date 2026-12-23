import SwiftUI
import UniformTypeIdentifiers
import Photos
import UIKit

struct LibraryView: View {
    @State private var showImporter = false
    @State private var files: [URL] = []
    @State private var message: String?
    @State private var isWorking = false

    private var libraryFolder: URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("NovaLibrary", isDirectory: true)
    }

    var body: some View {
        NavigationStack {
            Group {
                if files.isEmpty {
                    VStack(spacing: 12) {
                        Image(systemName: "folder.badge.plus")
                            .font(.system(size: 48)).foregroundStyle(.secondary)
                        Text("Thư viện đang trống").font(.headline)
                        Text("Nhập ảnh, video hoặc tài liệu để lưu trong ứng dụng.")
                            .font(.subheadline).foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                    }.padding()
                } else {
                    List {
                        ForEach(files, id: \.lastPathComponent) { url in
                            VStack(alignment: .leading, spacing: 8) {
                                Label(url.lastPathComponent, systemImage: iconName(for: url))
                                    .lineLimit(2)
                                HStack {
                                    ShareLink(item: url) {
                                        Label("Chia sẻ", systemImage: "square.and.arrow.up")
                                    }
                                    if isPhotoOrVideo(url) {
                                        Button {
                                            saveToPhotos(url)
                                        } label: {
                                            Label("Lưu vào Ảnh", systemImage: "photo.badge.arrow.down")
                                        }.disabled(isWorking)
                                    }
                                    Spacer()
                                    Button(role: .destructive) {
                                        delete(url)
                                    } label: {
                                        Image(systemName: "trash")
                                    }
                                }.font(.caption)
                            }.padding(.vertical, 5)
                        }
                    }
                }
            }
            .navigationTitle("Thư viện")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: { showImporter = true }) {
                        Label("Thêm", systemImage: "plus")
                    }
                }
            }
            .fileImporter(
                isPresented: $showImporter,
                allowedContentTypes: [.image, .movie, .audio, .pdf, .text, .data],
                allowsMultipleSelection: true,
                onCompletion: importFiles
            )
            .onAppear(perform: refresh)
            .alert("Nova AI", isPresented: Binding(
                get: { message != nil },
                set: { if !$0 { message = nil } }
            )) {
                Button("OK") { message = nil }
            } message: {
                Text(message ?? "")
            }
        }
    }

    private func refresh() {
        do {
            try FileManager.default.createDirectory(at: libraryFolder, withIntermediateDirectories: true)
            files = try FileManager.default.contentsOfDirectory(
                at: libraryFolder, includingPropertiesForKeys: [.isRegularFileKey],
                options: [.skipsHiddenFiles]
            ).sorted { $0.lastPathComponent.localizedCaseInsensitiveCompare($1.lastPathComponent) == .orderedAscending }
        } catch {
            message = "Không thể mở thư viện: \(error.localizedDescription)"
        }
    }

    private func importFiles(_ result: Result<[URL], Error>) {
        do {
            let urls = try result.get()
            try FileManager.default.createDirectory(at: libraryFolder, withIntermediateDirectories: true)
            for source in urls {
                let access = source.startAccessingSecurityScopedResource()
                defer { if access { source.stopAccessingSecurityScopedResource() } }
                try FileManager.default.copyItem(at: source, to: uniqueDestination(for: source.lastPathComponent))
            }
            refresh()
        } catch {
            message = "Nhập tệp thất bại: \(error.localizedDescription)"
        }
    }

    private func uniqueDestination(for name: String) -> URL {
        let base = (name as NSString).deletingPathExtension
        let ext = (name as NSString).pathExtension
        var candidate = libraryFolder.appendingPathComponent(name)
        var index = 1
        while FileManager.default.fileExists(atPath: candidate.path) {
            let newName = ext.isEmpty ? "\(base)-\(index)" : "\(base)-\(index).\(ext)"
            candidate = libraryFolder.appendingPathComponent(newName)
            index += 1
        }
        return candidate
    }

    private func delete(_ url: URL) {
        do {
            try FileManager.default.removeItem(at: url)
            refresh()
        } catch {
            message = "Không thể xóa tệp: \(error.localizedDescription)"
        }
    }

    private func isPhotoOrVideo(_ url: URL) -> Bool {
        let type = UTType(filenameExtension: url.pathExtension)
        return type?.conforms(to: .image) == true || type?.conforms(to: .movie) == true
    }

    private func iconName(for url: URL) -> String {
        let type = UTType(filenameExtension: url.pathExtension)
        if type?.conforms(to: .image) == true { return "photo" }
        if type?.conforms(to: .movie) == true { return "video" }
        if type?.conforms(to: .audio) == true { return "music.note" }
        return "doc"
    }

    private func saveToPhotos(_ url: URL) {
        isWorking = true
        PHPhotoLibrary.requestAuthorization(for: .addOnly) { status in
            guard status == .authorized || status == .limited else {
                DispatchQueue.main.async {
                    isWorking = false
                    message = "Bạn chưa cấp quyền thêm nội dung vào Ảnh."
                }
                return
            }
            PHPhotoLibrary.shared().performChanges({
                let type = UTType(filenameExtension: url.pathExtension)
                if type?.conforms(to: .movie) == true {
                    PHAssetChangeRequest.creationRequestForAssetFromVideo(atFileURL: url)
                } else if let image = UIImage(contentsOfFile: url.path) {
                    PHAssetChangeRequest.creationRequestForAsset(from: image)
                }
            }) { success, error in
                DispatchQueue.main.async {
                    isWorking = false
                    message = success ? "Đã lưu vào ứng dụng Ảnh." : (error?.localizedDescription ?? "Không thể lưu nội dung.")
                }
            }
        }
    }
}
