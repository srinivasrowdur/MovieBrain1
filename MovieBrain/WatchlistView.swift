//
//  WatchlistView.swift
//  MovieBrain
//
//  Created by Srinivas Rowdur on 04/02/2026.
//

import SwiftUI

struct WatchlistView: View {
    @Environment(WatchlistManager.self) private var watchlistManager
    @Environment(FavoritesManager.self) private var favoritesManager
    @State private var sortOption: SortOption = .dateAdded
    
    enum SortOption: String, CaseIterable {
        case dateAdded = "Date Added"
        case rating = "Rating"
        case title = "Title"
        case releaseDate = "Release Date"
    }
    
    var sortedWatchlist: [WatchlistItem] {
        switch sortOption {
        case .dateAdded:
            return watchlistManager.watchlist.sorted { $0.dateAdded > $1.dateAdded }
        case .rating:
            return watchlistManager.watchlist.sorted { ($0.rating ?? 0) > ($1.rating ?? 0) }
        case .title:
            return watchlistManager.watchlist.sorted { $0.title < $1.title }
        case .releaseDate:
            return watchlistManager.watchlist.sorted { ($0.releaseDate ?? "") > ($1.releaseDate ?? "") }
        }
    }
    
    var body: some View {
        NavigationView {
            Group {
                if watchlistManager.watchlist.isEmpty {
                    emptyStateView
                } else {
                    watchlistContent
                }
            }
            .navigationTitle("Watchlist")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Menu {
                        Picker("Sort By", selection: $sortOption) {
                            ForEach(SortOption.allCases, id: \.self) { option in
                                Text(option.rawValue).tag(option)
                            }
                        }
                    } label: {
                        Image(systemName: "arrow.up.arrow.down")
                    }
                }
            }
        }
    }
    
    private var watchlistContent: some View {
        List {
            ForEach(sortedWatchlist) { item in
                NavigationLink(destination: MovieDetailView(movieID: item.id)) {
                    WatchlistRow(item: item)
                }
                .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                    Button(role: .destructive) {
                        watchlistManager.removeFromWatchlist(id: item.id)
                    } label: {
                        Label("Remove", systemImage: "trash")
                    }
                }
                .swipeActions(edge: .leading, allowsFullSwipe: false) {
                    Button {
                        watchlistManager.moveToFavorites(item: item, favoritesManager: favoritesManager)
                    } label: {
                        Label("Watched", systemImage: "star.fill")
                    }
                    .tint(.yellow)
                }
            }
        }
        .listStyle(.plain)
        .animation(.default, value: sortedWatchlist)
    }
    
    private var emptyStateView: some View {
        VStack(spacing: 20) {
            Image(systemName: "popcorn")
                .font(.system(size: 80))
                .foregroundColor(.gray)
            
            Text("Your Watchlist is Empty")
                .font(.title2)
                .fontWeight(.semibold)
            
            Text("Swipe right on movies in the Discover tab to add them here!")
                .font(.body)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)
            
            Image(systemName: "arrow.right.circle.fill")
                .font(.system(size: 40))
                .foregroundColor(.green)
                .padding(.top, 10)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

struct WatchlistRow: View {
    let item: WatchlistItem
    
    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            // Poster
            AsyncImage(url: item.posterURL) { image in
                image
                    .resizable()
                    .aspectRatio(contentMode: .fill)
            } placeholder: {
                ZStack {
                    RoundedRectangle(cornerRadius: 6)
                        .fill(Color.gray.opacity(0.2))
                    ProgressView()
                }
            }
            .frame(width: 60, height: 90)
            .cornerRadius(6)
            
            // Info
            VStack(alignment: .leading, spacing: 6) {
                Text(item.title)
                    .font(.headline)
                    .lineLimit(2)
                
                HStack(spacing: 12) {
                    if let rating = item.rating, rating > 0 {
                        HStack(spacing: 3) {
                            Image(systemName: "star.fill")
                                .font(.caption)
                                .foregroundColor(.yellow)
                            Text(String(format: "%.1f", rating))
                                .font(.subheadline)
                        }
                    }
                    
                    if let releaseDate = item.releaseDate {
                        Text(formatYear(releaseDate))
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }
                }
                
                if let overview = item.overview, !overview.isEmpty {
                    Text(overview)
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .lineLimit(2)
                        .padding(.top, 2)
                }
            }
        }
        .padding(.vertical, 4)
    }
    
    private func formatYear(_ dateString: String) -> String {
        let components = dateString.split(separator: "-")
        return components.first.map(String.init) ?? dateString
    }
}

#Preview {
    WatchlistView()
        .environment(WatchlistManager())
        .environment(FavoritesManager())
}
