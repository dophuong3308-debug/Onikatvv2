import SwiftUI
import UniformTypeIdentifiers

struct LibraryView: View {
    @State private var showImporter = false
    @State private var selectedNames: [String] = []

    var body: some View {
        NavigationStack {
            VStack(spacing: 18) {
                Image(systemName: "folder.badge.plus").font(.system(size: 54)).foregroundStyle(.cyan)
                Text("Your library").font(.title2.bold())
                Text("Import documents into this app. This starter currently lists selected file names; persistent file management is still in development.")
                    .multilineTextAlignment(.center).foregroundStyle(.secondary)
                Button { showImporter = true } label: {
                    Label("Import files", systemImage: "plus").padding()
                        .frame(maxWidth: .infinity).background(Color.cyan)
                        .foregroundStyle(.black).clipShape(RoundedRectangle(cornerRadius: 14))
                }.padding(.horizontal)
                List(selectedNames, id: \.self) { name in Label(name, systemImage: "doc") }
                    .listStyle(.plain)
            }
            .padding(.top, 24)
            .navigationTitle("Library")
            .fileImporter(isPresented: $showImporter, allowedContentTypes: [.item], allowsMultipleSelection: true) { result in
                if case .success(let urls) = result {
                    selectedNames.append(contentsOf: urls.map(\.lastPathComponent))
                }
            }
        }
    }
}
