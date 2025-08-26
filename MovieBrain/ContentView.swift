//
//  ContentView.swift
//  MovieBrain
//
//  Created by Srinivas Rowdur on 26/08/2025.
//

import Foundation
import SwiftUI
import Combine

struct MovieSearchResult: Decodable {
    struct Movie: Decodable, Identifiable, Equatable {
        let id: Int
        let title: String?
        let name: String? // For TV shows/persons
        let media_type: String?
        let poster_path: String?
        
        var posterURL: URL? {
            guard let path = poster_path else { return nil }
            return URL(string: "https://image.tmdb.org/t/p/w200" + path)
        }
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
        let query = searchText
        currentTask = Task {
            do {
                let result: MovieSearchResult = try await TMDBClient.shared.fetch(
                    path: "/search/multi",
                    query: [
                        "query": query,
                        "include_adult": "false",
                        "language": "en-US",
                        "page": "1"
                    ]
                )
                await MainActor.run {
                    self.movies = result.results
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
                    navigationLink(for: movie) {
                        HStack(alignment: .top) {
                            AsyncImage(url: movie.posterURL) { image in
                                image.resizable().aspectRatio(contentMode: .fit)
                            } placeholder: {
                                if movie.media_type == "person" && movie.poster_path == nil {
                                    Image(systemName: "person.crop.circle.fill")
                                        .resizable()
                                        .aspectRatio(contentMode: .fit)
                                        .foregroundColor(.gray.opacity(0.7))
                                        .background(Color.gray.opacity(0.2))
                                } else {
                                    ZStack {
                                        RoundedRectangle(cornerRadius: 6)
                                            .fill(Color.gray.opacity(0.2))
                                        ProgressView()
                                    }
                                }
                            }
                            .frame(width: 60, height: 90)
                            .cornerRadius(6)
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
    
    @ViewBuilder
    private func navigationLink(for movie: MovieSearchResult.Movie, @ViewBuilder label: () -> some View) -> some View {
        switch movie.media_type {
        case "movie":
            NavigationLink(destination: MovieDetailView(movieID: movie.id)) { label() }
        case "tv":
            NavigationLink(destination: TVSeriesDetailView(seriesID: movie.id)) { label() }
        case "person":
            NavigationLink(destination: PersonDetailView(personID: movie.id)) { label() }
        default:
            label()
        }
    }
}

#Preview {
    ContentView()
}
