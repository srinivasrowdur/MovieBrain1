//  TMDBClient.swift
//  MovieBrain

import Foundation

struct TMDBClient {
    static let shared = TMDBClient()
    private let baseURL = "https://api.themoviedb.org/3"
    private let authorization = "Bearer eyJhbGciOiJIUzI1NiJ9.eyJhdWQiOiJhNTdlMGJjM2I1ZjY1OTBhNWRjOTE0YmJiNGQxZjhhOCIsIm5iZiI6MTQ1MjAyMzc2OC4zNTUsInN1YiI6IjU2OGMxZmQ4OTI1MTQxNjlkMDAxOWQ5MiIsInNjb3BlcyI6WyJhcGlfcmVhZCJdLCJ2ZXJzaW9uIjoxfQ.1IgdmHd_G7qyB6GYZFQ76qONcS-frrO_Ll-Lq4DsDTg"

    func fetch<T: Decodable>(path: String, query: [String: String] = [:]) async throws -> T {
        var components = URLComponents(string: baseURL + path)!
        components.queryItems = query.map { URLQueryItem(name: $0.key, value: $0.value) }
        var request = URLRequest(url: components.url!)
        request.httpMethod = "GET"
        request.timeoutInterval = 10
        request.allHTTPHeaderFields = [
            "accept": "application/json",
            "Authorization": authorization
        ]
        let (data, _) = try await URLSession.shared.data(for: request)
        return try JSONDecoder().decode(T.self, from: data)
    }
}
