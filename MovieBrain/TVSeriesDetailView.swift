//  TVSeriesDetailView.swift
//  MovieBrain

import Foundation
import SwiftUI
import Combine


struct TVSeriesDetail: Decodable, Identifiable {
    let id: Int
    let name: String
    let overview: String?
    let poster_path: String?
    let first_air_date: String?
    let last_air_date: String?
    let number_of_seasons: Int?
    let number_of_episodes: Int?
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

struct TVCredits: Decodable {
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

@MainActor
final class TVSeriesDetailViewModel: ObservableObject {
    @Published var detail: TVSeriesDetail?
    @Published var isLoading = false
    @Published var errorMessage: String?
    
    @Published var credits: TVCredits?
    @Published var isLoadingCredits = false
    @Published var creditsError: String?
    
    func fetchDetail(for id: Int) async {
        isLoading = true
        errorMessage = nil
        do {
            let detail: TVSeriesDetail = try await TMDBClient.shared.fetch(
                path: "/tv/\(id)",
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
            let credits: TVCredits = try await TMDBClient.shared.fetch(
                path: "/tv/\(id)/credits",
                query: ["language": "en-US"]
            )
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
                return "No internet connection. Please check your network and try again."
            case .timedOut:
                return "The request timed out. Please try again later."
            case .cannotFindHost:
                return "Cannot find the server. Please check the URL or try again later."
            case .networkConnectionLost:
                return "Network connection was lost. Please try again."
            default:
                return urlError.localizedDescription
            }
        } else if error is DecodingError {
            return "Failed to process data from the server."
        } else {
            return error.localizedDescription
        }
    }
}

struct TVSeriesDetailView: View {
    let seriesID: Int
    @StateObject private var viewModel = TVSeriesDetailViewModel()
    @Environment(FavoritesManager.self) private var favoritesManager
    
    private var isFavorite: Bool {
        favoritesManager.isFavorite(id: seriesID, mediaType: "tv")
    }
    
    private func toggleFavorite() {
        guard let series = viewModel.detail else { return }
        let favoriteItem = FavoriteItem(
            id: series.id,
            mediaType: "tv",
            title: series.name,
            posterPath: series.poster_path
        )
        favoritesManager.toggleFavorite(favoriteItem)
    }
    
    var body: some View {
        Group {
            if viewModel.isLoading {
                ProgressView()
            } else if let error = viewModel.errorMessage {
                Text("Error: \(error)").foregroundColor(.red)
            } else if let series = viewModel.detail {
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        if let poster = series.posterURL {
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
                        if let genres = series.genres, !genres.isEmpty {
                            Text(genres.map { $0.name }.joined(separator: ", "))
                                .font(.subheadline).foregroundColor(.secondary)
                        }
                        if let start = series.first_air_date {
                            Text("First aired: \(start)").font(.subheadline)
                        }
                        if let end = series.last_air_date, end != series.first_air_date {
                            Text("Last aired: \(end)").font(.subheadline)
                        }
                        if let seasons = series.number_of_seasons, let episodes = series.number_of_episodes {
                            Text("Seasons: \(seasons), Episodes: \(episodes)")
                                .font(.subheadline)
                        }
                        if let rating = series.vote_average {
                            Text("⭐️ \(String(format: "%.1f", rating))/10")
                                .font(.title2)
                                .foregroundColor(.yellow)
                        }
                        if let overview = series.overview {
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
                }
                .navigationTitle(series.name)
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
            } else {
                Text("No details available.")
                    .navigationTitle("TV Series")
                    .navigationBarTitleDisplayMode(.large)
            }
        }
        .task { 
            await viewModel.fetchDetail(for: seriesID)
            await viewModel.fetchCredits(for: seriesID)
        }
        // For loading and error states:
        .modifier(NavigationTitleFallbackModifier(viewModel: viewModel))
        .background(Color(.systemGroupedBackground))
    }
}

private struct NavigationTitleFallbackModifier: ViewModifier {
    @ObservedObject var viewModel: TVSeriesDetailViewModel
    
    func body(content: Content) -> some View {
        content
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.large)
    }
    
    private var title: String {
        if viewModel.isLoading {
            return "TV Series"
        }
        if viewModel.errorMessage != nil {
            return "TV Series"
        }
        // If detail is loaded, navigationTitle is set in the else-if block, so fallback here:
        return ""
    }
}

#Preview {
    NavigationView { TVSeriesDetailView(seriesID: 1399) } // Example ID
}

