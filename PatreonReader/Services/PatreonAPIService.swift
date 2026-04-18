import Foundation

/// Wraps Patreon's internal (undocumented) web API.
/// All requests use the session cookies synced by PatreonAuthService.
final class PatreonAPIService {
    static let shared = PatreonAPIService()
    private init() {}

    private let session = URLSession.shared
    private let baseURL = "https://www.patreon.com/api"

    // MARK: - Following / Library

    /// Returns campaigns the logged-in user follows or pledges to.
    func fetchFollowedCampaigns() async throws -> [PatreonCampaign] {
        // Patreon's internal endpoint for a user's followed creators
        let fields = "name,avatar_photo_url,cover_photo_url,url,patron_count,creation_count,published_at,is_nsfw,summary"
        let urlString = "\(baseURL)/current_user/following?include=campaign.creator&fields[campaign]=\(fields)&page[count]=50&json-api-version=1.0"
        let data = try await get(urlString)
        return try parseCampaigns(from: data)
    }

    /// Returns campaigns from the user's active pledges (paid memberships).
    func fetchPledgedCampaigns() async throws -> [PatreonCampaign] {
        let fields = "name,avatar_photo_url,cover_photo_url,url,patron_count,creation_count,summary"
        let urlString = "\(baseURL)/current_user?include=pledges.creator.campaign&fields[campaign]=\(fields)&json-api-version=1.0"
        let data = try await get(urlString)
        return try parsePledgedCampaigns(from: data)
    }

    // MARK: - Posts / Chapters

    /// Fetches posts for a campaign, sorted oldest-first for book-style reading.
    /// Paginates automatically until all posts are retrieved.
    func fetchAllPosts(campaignId: String) async throws -> [PatreonPost] {
        var allPosts: [PatreonPost] = []
        var nextCursor: String? = nil

        repeat {
            let (posts, cursor) = try await fetchPostsPage(campaignId: campaignId, cursor: nextCursor)
            allPosts.append(contentsOf: posts)
            nextCursor = cursor
        } while nextCursor != nil

        // Sort ascending by date so chapter 1 = earliest post
        return allPosts.sorted { $0.publishedAt < $1.publishedAt }
    }

    private func fetchPostsPage(campaignId: String, cursor: String?) async throws -> ([PatreonPost], String?) {
        let postFields = "title,content,published_at,url,post_type,teaser_text,current_user_can_view,word_count"
        var urlString = "\(baseURL)/posts?filter[campaign_id]=\(campaignId)&filter[is_draft]=false&include=campaign,access_rules&fields[post]=\(postFields)&sort=-published_at&page[count]=50&json-api-version=1.0"

        if let cursor = cursor {
            urlString += "&page[cursor]=\(cursor)"
        }

        let data = try await get(urlString)
        return try parsePosts(from: data)
    }

    /// Fetches full content for a single post (needed when content wasn't included in list).
    func fetchPost(postId: String) async throws -> PatreonPost {
        let postFields = "title,content,published_at,url,post_type,teaser_text,current_user_can_view,word_count"
        let urlString = "\(baseURL)/posts/\(postId)?include=campaign,access_rules&fields[post]=\(postFields)&json-api-version=1.0"
        let data = try await get(urlString)
        return try parseSinglePost(from: data)
    }

    // MARK: - HTTP

    private func get(_ urlString: String) async throws -> Data {
        guard let url = URL(string: urlString) else { throw PatreonError.parseError }
        var request = URLRequest(url: url)
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.setValue("https://www.patreon.com", forHTTPHeaderField: "Referer")
        request.setValue("Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.0 Mobile/15E148 Safari/604.1", forHTTPHeaderField: "User-Agent")

        let (data, response) = try await session.data(for: request)
        guard let http = response as? HTTPURLResponse else { throw PatreonError.networkError(URLError(.badServerResponse)) }

        if http.statusCode == 401 || http.statusCode == 403 {
            throw PatreonError.authFailed
        }
        guard http.statusCode == 200 else {
            throw PatreonError.networkError(URLError(.badServerResponse))
        }
        return data
    }

    // MARK: - Parsing

    private func parseCampaigns(from data: Data) throws -> [PatreonCampaign] {
        guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
              let included = json["included"] as? [[String: Any]] else {
            return []
        }

        return included.compactMap { item -> PatreonCampaign? in
            guard (item["type"] as? String) == "campaign",
                  let id = item["id"] as? String,
                  let attrs = item["attributes"] as? [String: Any],
                  let name = attrs["name"] as? String else { return nil }

            return PatreonCampaign(
                id: id,
                name: name,
                avatarURL: attrs["avatar_photo_url"] as? String,
                coverURL: attrs["cover_photo_url"] as? String,
                creatorURL: attrs["url"] as? String ?? "",
                summary: attrs["summary"] as? String,
                postCount: attrs["creation_count"] as? Int ?? 0
            )
        }
    }

    private func parsePledgedCampaigns(from data: Data) throws -> [PatreonCampaign] {
        guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
              let included = json["included"] as? [[String: Any]] else {
            return []
        }

        return included.compactMap { item -> PatreonCampaign? in
            guard (item["type"] as? String) == "campaign",
                  let id = item["id"] as? String,
                  let attrs = item["attributes"] as? [String: Any],
                  let name = attrs["name"] as? String else { return nil }

            return PatreonCampaign(
                id: id,
                name: name,
                avatarURL: attrs["avatar_photo_url"] as? String,
                coverURL: attrs["cover_photo_url"] as? String,
                creatorURL: attrs["url"] as? String ?? "",
                summary: attrs["summary"] as? String,
                postCount: attrs["creation_count"] as? Int ?? 0
            )
        }
    }

    private func parsePosts(from data: Data) throws -> ([PatreonPost], String?) {
        guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw PatreonError.parseError
        }

        let dataArray = json["data"] as? [[String: Any]] ?? []
        let posts = dataArray.compactMap { parsePost($0) }

        // Extract pagination cursor
        let nextCursor = (json["meta"] as? [String: Any])
            .flatMap { $0["pagination"] as? [String: Any] }
            .flatMap { $0["cursors"] as? [String: Any] }
            .flatMap { $0["next"] as? String }

        return (posts, nextCursor)
    }

    private func parseSinglePost(from data: Data) throws -> PatreonPost {
        guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
              let dataObj = json["data"] as? [String: Any],
              let post = parsePost(dataObj) else {
            throw PatreonError.parseError
        }
        return post
    }

    private func parsePost(_ item: [String: Any]) -> PatreonPost? {
        guard let id = item["id"] as? String,
              let attrs = item["attributes"] as? [String: Any],
              let title = attrs["title"] as? String,
              let publishedStr = attrs["published_at"] as? String,
              let publishedAt = ISO8601DateFormatter().date(from: publishedStr) else {
            return nil
        }

        let canView = attrs["current_user_can_view"] as? Bool ?? false
        let content = canView ? attrs["content"] as? String : nil

        return PatreonPost(
            id: id,
            title: title,
            content: content,
            teaserText: attrs["teaser_text"] as? String,
            publishedAt: publishedAt,
            postURL: attrs["url"] as? String ?? "",
            isAccessible: canView,
            wordCount: attrs["word_count"] as? Int ?? 0
        )
    }
}

// MARK: - Data Transfer Objects

struct PatreonCampaign {
    let id: String
    let name: String
    let avatarURL: String?
    let coverURL: String?
    let creatorURL: String
    let summary: String?
    let postCount: Int
}

struct PatreonPost {
    let id: String
    let title: String
    let content: String?        // HTML
    let teaserText: String?
    let publishedAt: Date
    let postURL: String
    let isAccessible: Bool
    let wordCount: Int
}
