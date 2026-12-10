//
//  NetworkService.swift
//  ShelfLife
//
//  Created by Еркебулан Кенжегали on 10.12.2026.
//

import Foundation

enum NetworkError: Error {
    case badURL
    case badResponse
}

struct SearchResponse: Decodable {
    let docs: [SearchDoc]
}

struct SearchDoc: Decodable {
    let key: String
    let title: String
    let authorName: [String]?
    let coverId: Int?
    let pages: Int?

    enum CodingKeys: String, CodingKey {
        case key, title
        case authorName = "author_name"
        case coverId = "cover_i"
        case pages = "number_of_pages_median"
    }

    func toBook() -> Book {
        Book(workKey: key,
             title: title,
             author: authorName?.first ?? "Unknown author",
             coverId: coverId,
             pages: pages)
    }
}

struct WorkDetail: Decodable {
    let description: BookDescription?
}

struct BookDescription: Decodable {
    let text: String

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        if let plain = try? container.decode(String.self) {
            text = plain
        } else {
            struct Wrapped: Decodable { let value: String }
            text = try container.decode(Wrapped.self).value
        }
    }
}

final class NetworkService {

    static let shared = NetworkService()
    private init() {}

    private let baseURL = "https://openlibrary.org"

    func searchBooks(query: String) async throws -> [Book] {
        var components = URLComponents(string: baseURL + "/search.json")
        components?.queryItems = [
            URLQueryItem(name: "q", value: query),
            URLQueryItem(name: "limit", value: "20"),
            URLQueryItem(name: "fields", value: "key,title,author_name,cover_i,number_of_pages_median")
        ]
        guard let url = components?.url else { throw NetworkError.badURL }

        let (data, response) = try await URLSession.shared.data(from: url)

        guard let http = response as? HTTPURLResponse,
              (200...299).contains(http.statusCode) else {
            throw NetworkError.badResponse
        }

        let decoded = try JSONDecoder().decode(SearchResponse.self, from: data)
        return decoded.docs.map { $0.toBook() }
    }

    func fetchDescription(workKey: String) async throws -> String? {
        guard let url = URL(string: baseURL + workKey + ".json") else {
            throw NetworkError.badURL
        }
        let (data, _) = try await URLSession.shared.data(from: url)
        let detail = try JSONDecoder().decode(WorkDetail.self, from: data)
        return detail.description?.text
    }

    static func coverURL(coverId: Int?, size: String = "M") -> URL? {
        guard let coverId else { return nil }
        return URL(string: "https://covers.openlibrary.org/b/id/\(coverId)-\(size).jpg")
    }
}
