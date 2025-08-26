//  MovieDetailView.swift
//  MovieBrain

import Foundation
import SwiftUI
import Combine


struct MovieCredits: Decodable {
    struct Cast: Decodable, Identifiable {
        let id: Int
        let name: String
        let character: String?
        let profile_path: String?
        var profileURL: URL? {
            guard let path = profile_path else { return nil }
            return URL(string: "https://image.tmdb.org/t/p/w200" + path)
        }
    }
    struct Crew: Decodable, Identifiable {
        let id: Int
        let name: String
        let job: String?
        let profile_path: String?
        var profileURL: URL? {
            guard let path = profile_path else { return nil }
            return URL(string: "https://image.tmdb.org/t/p/w200" + path)
        }
    }
    let cast: [Cast]
    let crew: [Crew]
}

struct MovieDetail: Decodable, Identifiable {
    let id: Int
    let title: String
    let overview: String?
    let poster_path: String?
    let release_date: String?
    let runtime: Int?
    let vote_average: Double?
    let genres: [Genre]?
    
    struct Genre: Decodable, Identifiable {
        let id: Int
        let name: String
    }
    
    var posterURL: URL? {
        guard let path = poster_path else { return nil }
        return URL(string: "https://image.tmdb.org/t/p/w400" + path)
    }
}

@MainActor
final class MovieDetailViewModel: ObservableObject {
    @Published var detail: MovieDetail?
    @Published var isLoading = false
    @Published var errorMessage: String?
    
    @Published var credits: MovieCredits?
    @Published var isLoadingCredits = false
    @Published var creditsError: String?
    
    func fetchDetail(for id: Int) async {
        isLoading = true
        errorMessage = nil
        do {
            let detail: MovieDetail = try await TMDBClient.shared.fetch(
                path: "/movie/\(id)",
                query: ["language": "en-US"]
            )
            self.detail = detail
            self.isLoading = false
        } catch {
            self.detail = nil
            self.errorMessage = Self.userFriendlyErrorMessage(from: error)
            self.isLoading = false
        }
    }
    
    func fetchCredits(for id: Int) async {
        isLoadingCredits = true
        creditsError = nil
        do {
            let credits: MovieCredits = try await TMDBClient.shared.fetch(path: "/movie/\(id)/credits", query: ["language": "en-US"])
            self.credits = credits
            self.isLoadingCredits = false
        } catch {
            self.credits = nil
            self.creditsError = Self.userFriendlyErrorMessage(from: error)
            self.isLoadingCredits = false
        }
    }
    
    static func userFriendlyErrorMessage(from error: Error) -> String {
        if let urlError = error as? URLError {
            switch urlError.code {
            case .notConnectedToInternet:
                return "No internet connection. Please check your network settings."
            case .timedOut:
                return "The request timed out. Please try again."
            case .cannotFindHost, .cannotConnectToHost:
                return "Cannot connect to the server. Please try again later."
            case .networkConnectionLost:
                return "Network connection lost. Please try again."
            default:
                return "Network error: \(urlError.localizedDescription)"
            }
        } else if error is DecodingError {
            return "Failed to load data. Please try again later."
        } else {
            return error.localizedDescription
        }
    }
}

struct MovieDetailView: View {
    let movieID: Int
    @StateObject private var viewModel = MovieDetailViewModel()
    @Environment(FavoritesManager.self) private var favoritesManager
    
    private var isFavorite: Bool {
        favoritesManager.isFavorite(id: movieID, mediaType: "movie")
    }
    
    private func toggleFavorite() {
        guard let movie = viewModel.detail else { return }
        let favoriteItem = FavoriteItem(
            id: movie.id,
            mediaType: "movie",
            title: movie.title,
            posterPath: movie.poster_path
        )
        favoritesManager.toggleFavorite(favoriteItem)
    }
    
    var body: some View {
        Group {
            if viewModel.isLoading {
                ProgressView()
                    .navigationTitle("Movie")
                    .navigationBarTitleDisplayMode(.large)
            } else if let error = viewModel.errorMessage {
                Text("Error: \(error)").foregroundColor(.red)
                    .navigationTitle("Movie")
                    .navigationBarTitleDisplayMode(.large)
            } else if let movie = viewModel.detail {
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        if let poster = movie.posterURL {
                            AsyncImage(url: poster) { image in
                                image.resizable().aspectRatio(contentMode: .fit)
                            } placeholder: {
                                Rectangle().fill(Color.gray.opacity(0.2))
                            }
                            .frame(maxWidth: 250, maxHeight: 400)
                            .cornerRadius(12)
                            .shadow(radius: 8)
                            .frame(maxWidth: .infinity)
                        }
                        if let genres = movie.genres, !genres.isEmpty {
                            Text(genres.map { $0.name }.joined(separator: ", "))
                                .font(.subheadline).foregroundColor(.secondary)
                        }
                        if let release = movie.release_date {
                            Text("Release: \(release)").font(.subheadline)
                        }
                        if let runtime = movie.runtime {
                            Text("Runtime: \(runtime) min").font(.subheadline)
                        }
                        if let rating = movie.vote_average {
                            Text("⭐️ \(String(format: "%.1f", rating))/10")
                                .font(.title2)
                                .foregroundColor(.yellow)
                        }
                        if let overview = movie.overview {
                            Divider()
                            Text("Overview")
                                .font(.title3).bold().padding(.bottom, 4)
                            Text(overview)
                        }
                        
                        if viewModel.isLoadingCredits {
                            ProgressView()
                        } else if let error = viewModel.creditsError {
                            Text("Credits error: \(error)").foregroundColor(.red)
                        } else if let credits = viewModel.credits {
                            let directors = credits.crew.filter { $0.job == "Director" }
                            if !directors.isEmpty {
                                PeopleCarousel(
                                    title: directors.count > 1 ? "Directors" : "Director",
                                    items: directors,
                                    name: { $0.name },
                                    subtitle: { _ in "Director" },
                                    imageURL: { $0.profileURL },
                                    onPersonTap: { AnyView(PersonDetailView(personID: $0.id)) }
                                )
                            }
                            if !credits.cast.isEmpty {
                                PeopleCarousel(
                                    title: "Cast",
                                    items: credits.cast,
                                    name: { $0.name },
                                    subtitle: { $0.character },
                                    imageURL: { $0.profileURL },
                                    onPersonTap: { AnyView(PersonDetailView(personID: $0.id)) }
                                )
                            }
                            if !credits.crew.isEmpty {
                                PeopleCarousel(
                                    title: "Crew",
                                    items: credits.crew,
                                    name: { $0.name },
                                    subtitle: { $0.job },
                                    imageURL: { $0.profileURL },
                                    onPersonTap: { AnyView(PersonDetailView(personID: $0.id)) }
                                )
                            }
                        }
                        
                        Spacer()
                    }
                    .padding()
                    .navigationTitle(movie.title)
                    .navigationBarTitleDisplayMode(.large)
                    .toolbar {
                        ToolbarItem(placement: .primaryAction) {
                            Button(action: toggleFavorite) {
                                Image(systemName: isFavorite ? "star.fill" : "star")
                                    .foregroundStyle(isFavorite ? .yellow : .gray)
                                    .imageScale(.large)
                            }
                            .animation(.spring(response: 0.3, dampingFraction: 0.6), value: isFavorite)
                        }
                    }
                }
            } else {
                Text("No details available.")
                    .navigationTitle("Movie")
                    .navigationBarTitleDisplayMode(.large)
            }
        }
        .task {
            await viewModel.fetchDetail(for: movieID)
            await viewModel.fetchCredits(for: movieID)
        }
        .background(Color(.systemGroupedBackground))
    }
}

#Preview {
    NavigationView { MovieDetailView(movieID: 603692) } // Example ID
}

