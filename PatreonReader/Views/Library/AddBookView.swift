import SwiftUI
import SwiftData

struct AddBookView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @StateObject private var library = LibraryService.shared

    @State private var urlInput = ""
    @State private var isSearching = false
    @State private var errorMessage: String?
    @State private var followedCampaigns: [PatreonCampaign] = []
    @State private var isLoadingFollowed = true

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    HStack {
                        TextField("patreon.com/creatorname", text: $urlInput)
                            .keyboardType(.URL)
                            .autocorrectionDisabled()
                            .textInputAutocapitalization(.never)

                        if isSearching {
                            ProgressView()
                        } else {
                            Button("Add") { addByURL() }
                                .disabled(urlInput.isEmpty)
                        }
                    }
                } header: {
                    Text("Add by URL")
                } footer: {
                    Text("Enter a Patreon creator's page URL. You must follow or pledge to them on Patreon.")
                }

                if isLoadingFollowed {
                    Section("Followed Creators") {
                        HStack {
                            ProgressView()
                            Text("Loading followed creators…").foregroundStyle(.secondary)
                        }
                    }
                } else if !followedCampaigns.isEmpty {
                    Section("Followed Creators") {
                        ForEach(followedCampaigns, id: \.id) { campaign in
                            Button {
                                addCampaign(campaign)
                            } label: {
                                HStack {
                                    AsyncImage(url: URL(string: campaign.avatarURL ?? "")) { phase in
                                        if case .success(let img) = phase {
                                            img.resizable().scaledToFill()
                                                .frame(width: 40, height: 40)
                                                .clipShape(Circle())
                                        } else {
                                            Circle().fill(.orange.opacity(0.3))
                                                .frame(width: 40, height: 40)
                                        }
                                    }

                                    VStack(alignment: .leading) {
                                        Text(campaign.name).font(.body).foregroundStyle(.primary)
                                        Text("\(campaign.postCount) posts")
                                            .font(.caption).foregroundStyle(.secondary)
                                    }
                                    Spacer()
                                    Image(systemName: "plus.circle")
                                        .foregroundStyle(.orange)
                                }
                            }
                        }
                    }
                }
            }
            .navigationTitle("Add Book")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
            .alert("Error", isPresented: .constant(errorMessage != nil)) {
                Button("OK") { errorMessage = nil }
            } message: {
                Text(errorMessage ?? "")
            }
            .task {
                await loadFollowed()
            }
        }
    }

    private func addByURL() {
        isSearching = true
        Task {
            do {
                let book = try await library.addBook(from: urlInput, context: context)
                try await library.syncChapters(for: book, context: context)
                dismiss()
            } catch {
                errorMessage = error.localizedDescription
            }
            isSearching = false
        }
    }

    private func addCampaign(_ campaign: PatreonCampaign) {
        Task {
            do {
                let existing = try context.fetch(FetchDescriptor<Book>(
                    predicate: #Predicate { $0.campaignId == campaign.id }
                ))
                if existing.isEmpty {
                    let book = Book(
                        campaignId: campaign.id,
                        creatorName: campaign.name,
                        title: campaign.name,
                        coverImageURL: campaign.coverURL,
                        avatarImageURL: campaign.avatarURL,
                        creatorURL: campaign.creatorURL,
                        synopsis: campaign.summary,
                        postCount: campaign.postCount
                    )
                    context.insert(book)
                    try await library.syncChapters(for: book, context: context)
                }
                dismiss()
            } catch {
                errorMessage = error.localizedDescription
            }
        }
    }

    private func loadFollowed() async {
        do {
            followedCampaigns = try await PatreonAPIService.shared.fetchFollowedCampaigns()
        } catch {
            // Non-fatal — user can still add by URL
        }
        isLoadingFollowed = false
    }
}
