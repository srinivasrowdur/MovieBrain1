//
//  ContentView.swift
//  MovieBrain
//
//  Created by Srinivas Rowdur on 26/08/2025.
//

import SwiftUI
import Combine

struct MovieSearchResult: Decodable {
    struct Movie: Decodable, Identifiable, Equatable {
        let id: Int
        let title: String?
        let name: String? // For TV shows/persons
        let media_type: String?
    }
    let results: [Movie]
}

class MovieSearchViewModel: ObservableObject {
    @Published var searchText = ""
    @Published var movies: [MovieSearchResult.Movie] = []
    @Published var isLoading = false
    @Published var errorMessage: String?
    private var currentTask: Task<Void, Never>?
    
    func search() {
        guard !searchText.isEmpty else {
            movies = []
            return
        }
        isLoading = true
        errorMessage = nil
        currentTask?.cancel()
        let searchQuery = searchText.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
        currentTask = Task {
            do {
                let url = URL(string: "https://api.themoviedb.org/3/search/multi")!
                var components = URLComponents(url: url, resolvingAgainstBaseURL: true)!
                let queryItems: [URLQueryItem] = [
                    URLQueryItem(name: "query", value: searchQuery),
                    URLQueryItem(name: "include_adult", value: "false"),
                    URLQueryItem(name: "language", value: "en-US"),
                    URLQueryItem(name: "page", value: "1"),
                ]
                components.queryItems = queryItems
                var request = URLRequest(url: components.url!)
                request.httpMethod = "GET"
                request.timeoutInterval = 10
                request.allHTTPHeaderFields = [
                  "accept": "application/json",
                  "Authorization": "Bearer eyJhbGciOiJIUzI1NiJ9.eyJhdWQiOiJhNTdlMGJjM2I1ZjY1OTBhNWRjOTE0YmJiNGQxZjhhOCIsIm5iZiI6MTQ1MjAyMzc2OC4zNTUsInN1YiI6IjU2OGMxZmQ4OTI1MTQxNjlkMDAxOWQ5MiIsInNjb3BlcyI6WyJhcGlfcmVhZCJdLCJ2ZXJzaW9uIjoxfQ.1IgdmHd_G7qyB6GYZFQ76qONcS-frrO_Ll-Lq4DsDTg"
                ]
                let (data, _) = try await URLSession.shared.data(for: request)
                let decoded = try JSONDecoder().decode(MovieSearchResult.self, from: data)
                await MainActor.run {
                    self.movies = decoded.results
                    self.isLoading = false
                }
            } catch {
                await MainActor.run {
                    self.movies = []
                    self.errorMessage = error.localizedDescription
                    self.isLoading = false
                }
            }
        }
    }
}

struct ContentView: View {
    @StateObject private var viewModel = MovieSearchViewModel()
    var body: some View {
        NavigationView {
            VStack {
                if viewModel.isLoading {
                    ProgressView()
                }
                if let error = viewModel.errorMessage {
                    Text("Error: \(error)")
                        .foregroundColor(.red)
                }
                List(viewModel.movies) { movie in
                    VStack(alignment: .leading) {
                        Text(movie.title ?? movie.name ?? "Unknown Title")
                            .font(.headline)
                        if let type = movie.media_type {
                            Text(type.capitalized)
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                        }
                    }
                }
                .listStyle(.plain)
                .animation(.default, value: viewModel.movies)
            }
            .navigationTitle("Movie Search")
            .searchable(text: $viewModel.searchText, prompt: "Search Movies")
            .onSubmit(of: .search, viewModel.search)
            .onChange(of: viewModel.searchText) { _, _ in viewModel.search() }
            .padding()
        }
    }
}

#Preview {
    ContentView()
}

