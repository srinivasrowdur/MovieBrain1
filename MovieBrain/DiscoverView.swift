//
//  DiscoverView.swift
//  MovieBrain
//
//  Created by Srinivas Rowdur on 04/02/2026.
//

import Foundation
import SwiftUI
import Combine

struct NowPlayingResponse: Decodable {
    struct Dates: Decodable {
        let maximum: String
        let minimum: String
    }
    
    struct Movie: Decodable, Identifiable {
        let id: Int
        let title: String?  // Made optional
        let overview: String?
        let poster_path: String?
        let backdrop_path: String?
        let release_date: String?
        let vote_average: Double?
        let vote_count: Int?
        let popularity: Double?
        let genre_ids: [Int]?
        let adult: Bool?
        let original_language: String?
        let original_title: String?
        let video: Bool?
        
        var displayTitle: String {
            title ?? original_title ?? "Unknown Title"
        }
        
        var posterURL: URL? {
            guard let path = poster_path else { return nil }
            return URL(string: "https://image.tmdb.org/t/p/w500" + path)
        }
        
        var backdropURL: URL? {
            guard let path = backdrop_path else { return nil }
            return URL(string: "https://image.tmdb.org/t/p/w780" + path)
        }
    }
    
    let dates: Dates?
    let page: Int
    let results: [Movie]
    let total_pages: Int
    let total_results: Int
}

@MainActor
class DiscoverViewModel: ObservableObject {
    @Published var nowPlayingMovies: [NowPlayingResponse.Movie] = []
    @Published var isLoading = false
    @Published var errorMessage: String?
    
    func fetchNowPlaying() async {
        isLoading = true
        errorMessage = nil
        
        do {
            let response: NowPlayingResponse = try await TMDBClient.shared.fetch(
                path: "/movie/now_playing",
                query: [
                    "language": "en-US",
                    "page": "1"
                   // "region": "UK"
                ]
            )
            self.nowPlayingMovies = response.results
            self.isLoading = false
        } catch {
            print("❌ Discover Error: \(error)")
            if let decodingError = error as? DecodingError {
                print("❌ Decoding Error Details: \(decodingError)")
            }
            self.nowPlayingMovies = []
            self.errorMessage = Self.userFriendlyErrorMessage(from: error)
            self.isLoading = false
        }
    }
    
    static func userFriendlyErrorMessage(from error: Error) -> String {
        if let urlError = error as? URLError {
            switch urlError.code {
            case .notConnectedToInternet:
                return "No internet connection. Please check your network."
            case .timedOut:
                return "Request timed out. Please try again."
            case .cannotFindHost, .cannotConnectToHost:
                return "Cannot connect to server. Please try again."
            case .networkConnectionLost:
                return "Network connection lost. Please try again."
            default:
                return "Network error: \(urlError.localizedDescription)"
            }
        }
        
        if let decodingError = error as? DecodingError {
            switch decodingError {
            case .keyNotFound(let key, let context):
                return "Missing data field: \(key.stringValue). \(context.debugDescription)"
            case .typeMismatch(let type, let context):
                return "Type mismatch for \(type). \(context.debugDescription)"
            case .valueNotFound(let type, let context):
                return "Missing value for \(type). \(context.debugDescription)"
            case .dataCorrupted(let context):
                return "Data corrupted: \(context.debugDescription)"
            @unknown default:
                return "Failed to decode data: \(decodingError.localizedDescription)"
            }
        }
        
        return "Error: \(error.localizedDescription)"
    }
}

struct DiscoverView: View {
    @StateObject private var viewModel = DiscoverViewModel()
    @Environment(WatchlistManager.self) private var watchlistManager
    @State private var currentIndex = 0
    @State private var showingDetail = false
    @State private var selectedMovie: NowPlayingResponse.Movie?
    
    var body: some View {
        NavigationView {
            ZStack {
                Color(.systemGroupedBackground)
                    .ignoresSafeArea()
                
                Group {
                    if viewModel.isLoading {
                        ProgressView("Loading Now Playing...")
                    } else if let error = viewModel.errorMessage {
                        errorView(error)
                    } else if viewModel.nowPlayingMovies.isEmpty {
                        emptyStateView
                    } else if currentIndex >= viewModel.nowPlayingMovies.count {
                        allDoneView
                    } else {
                        swipeableCardsView
                    }
                }
            }
            .navigationTitle("Discover")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: {
                        currentIndex = 0
                        Task {
                            await viewModel.fetchNowPlaying()
                        }
                    }) {
                        Image(systemName: "arrow.clockwise")
                    }
                }
            }
            .task {
                print("🎬 DiscoverView appeared, movies count: \(viewModel.nowPlayingMovies.count)")
                if viewModel.nowPlayingMovies.isEmpty && viewModel.errorMessage == nil {
                    print("🎬 Fetching now playing movies...")
                    await viewModel.fetchNowPlaying()
                    print("🎬 Fetch complete. Movies: \(viewModel.nowPlayingMovies.count), Error: \(viewModel.errorMessage ?? "none")")
                }
            }
            .sheet(isPresented: $showingDetail) {
                if let movie = selectedMovie {
                    NavigationView {
                        MovieDetailView(movieID: movie.id)
                    }
                }
            }
        }
    }
    
    private var swipeableCardsView: some View {
        ZStack {
            // Show 3 cards with VERY VISIBLE Tinder-style stacking
            ForEach(Array(viewModel.nowPlayingMovies.enumerated()), id: \.element.id) { index, movie in
                if index >= currentIndex && index < currentIndex + 3 {
                    let cardPosition = index - currentIndex
                    
                    SwipeableMovieCard(
                        movie: movie,
                        onSwipeLeft: {
                            handleSwipeLeft(for: movie)
                        },
                        onSwipeRight: {
                            handleSwipeRight(for: movie)
                        },
                        onTap: {
                            selectedMovie = movie
                            showingDetail = true
                        }
                    )
                    .zIndex(Double(viewModel.nowPlayingMovies.count - index))
                    // Stack effect - cards very visible from BOTTOM
                    .offset(
                        x: CGFloat(cardPosition * 16),  // Horizontal shift (fan effect)
                        y: CGFloat(cardPosition * 40)   // More downward - more visible!
                    )
                    .scaleEffect(1.0 - (CGFloat(cardPosition) * 0.10)) // Get smaller
                    .rotationEffect(.degrees(Double(cardPosition) * -2)) // Rotation
                    .allowsHitTesting(index == currentIndex)
                }
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 60)
        .padding(.bottom, 60)
    }
    
    private var allDoneView: some View {
        VStack(spacing: 20) {
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 80))
                .foregroundColor(.green)
            
            Text("All Caught Up!")
                .font(.title)
                .fontWeight(.bold)
            
            Text("You've seen all the now playing movies.\nCheck back later for more!")
                .font(.body)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
            
            Button("Start Over") {
                currentIndex = 0
            }
            .buttonStyle(.borderedProminent)
            .padding(.top)
        }
        .padding()
    }
    
    private func handleSwipeLeft(for movie: NowPlayingResponse.Movie) {
        print("⬅️ Skipped: \(movie.displayTitle)")
        withAnimation {
            currentIndex += 1
        }
    }
    
    private func handleSwipeRight(for movie: NowPlayingResponse.Movie) {
        print("➡️ Added to watchlist: \(movie.displayTitle)")
        
        let watchlistItem = WatchlistItem(
            id: movie.id,
            title: movie.displayTitle,
            posterPath: movie.poster_path,
            releaseDate: movie.release_date,
            rating: movie.vote_average,
            overview: movie.overview
        )
        
        watchlistManager.addToWatchlist(watchlistItem)
        
        withAnimation {
            currentIndex += 1
        }
    }
    
    private var emptyStateView: some View {
        VStack(spacing: 16) {
            Image(systemName: "film.stack")
                .font(.system(size: 60))
                .foregroundColor(.gray)
            
            Text("No Movies Available")
                .font(.title2)
                .fontWeight(.semibold)
            
            Text("Check back later for new releases!")
                .font(.body)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
    
    private func errorView(_ message: String) -> some View {
        ScrollView {
            VStack(spacing: 16) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .font(.system(size: 60))
                    .foregroundColor(.red)
                
                Text("Error Loading Movies")
                    .font(.title2)
                    .fontWeight(.semibold)
                
                Text(message)
                    .font(.body)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)
                
                Button("Try Again") {
                    Task {
                        await viewModel.fetchNowPlaying()
                    }
                }
                .buttonStyle(.borderedProminent)
                .padding(.top)
            }
            .padding()
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
}

struct MovieCard: View {
    let movie: NowPlayingResponse.Movie
    
    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            // Poster Image
            AsyncImage(url: movie.posterURL) { image in
                image
                    .resizable()
                    .aspectRatio(contentMode: .fill)
            } placeholder: {
                ZStack {
                    RoundedRectangle(cornerRadius: 8)
                        .fill(Color.gray.opacity(0.2))
                    ProgressView()
                }
            }
            .frame(width: 100, height: 150)
            .cornerRadius(8)
            .shadow(radius: 4)
            
            // Movie Info
            VStack(alignment: .leading, spacing: 8) {
                Text(movie.displayTitle)
                    .font(.headline)
                    .lineLimit(2)
                    .foregroundColor(.primary)
                
                if let releaseDate = movie.release_date {
                    HStack(spacing: 4) {
                        Image(systemName: "calendar")
                            .font(.caption)
                        Text(formatDate(releaseDate))
                            .font(.subheadline)
                    }
                    .foregroundColor(.secondary)
                }
                
                if let rating = movie.vote_average, rating > 0 {
                    HStack(spacing: 4) {
                        Image(systemName: "star.fill")
                            .font(.caption)
                            .foregroundColor(.yellow)
                        Text(String(format: "%.1f", rating))
                            .font(.subheadline)
                            .fontWeight(.semibold)
                        Text("(\(movie.vote_count ?? 0) votes)")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
                
                if let overview = movie.overview, !overview.isEmpty {
                    Text(overview)
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .lineLimit(3)
                        .padding(.top, 4)
                }
                
                Spacer()
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .shadow(color: .black.opacity(0.1), radius: 5, x: 0, y: 2)
    }
    
    private func formatDate(_ dateString: String) -> String {
        let inputFormatter = DateFormatter()
        inputFormatter.dateFormat = "yyyy-MM-dd"
        
        let outputFormatter = DateFormatter()
        outputFormatter.dateStyle = .medium
        
        if let date = inputFormatter.date(from: dateString) {
            return outputFormatter.string(from: date)
        }
        return dateString
    }
}

#Preview {
    DiscoverView()
}
