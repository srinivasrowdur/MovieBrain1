//
//  WatchlistManager.swift
//  MovieBrain
//
//  Created by Srinivas Rowdur on 04/02/2026.
//

import Foundation
import SwiftUI

@Observable
class WatchlistManager {
    var watchlist: [WatchlistItem] = []
    
    private let saveKey = "SavedWatchlist"
    
    init() {
        loadWatchlist()
    }
    
    func addToWatchlist(_ item: WatchlistItem) {
        guard !isInWatchlist(id: item.id) else { return }
        watchlist.append(item)
        saveWatchlist()
    }
    
    func removeFromWatchlist(id: Int) {
        watchlist.removeAll { $0.id == id }
        saveWatchlist()
    }
    
    func isInWatchlist(id: Int) -> Bool {
        watchlist.contains { $0.id == id }
    }
    
    func moveToFavorites(item: WatchlistItem, favoritesManager: FavoritesManager) {
        let favoriteItem = FavoriteItem(
            id: item.id,
            mediaType: "movie",
            title: item.title,
            posterPath: item.posterPath
        )
        favoritesManager.addFavorite(favoriteItem)
        removeFromWatchlist(id: item.id)
    }
    
    // MARK: - Persistence
    
    private func saveWatchlist() {
        if let encoded = try? JSONEncoder().encode(watchlist) {
            UserDefaults.standard.set(encoded, forKey: saveKey)
        }
    }
    
    private func loadWatchlist() {
        guard let data = UserDefaults.standard.data(forKey: saveKey),
              let decoded = try? JSONDecoder().decode([WatchlistItem].self, from: data) else {
            return
        }
        watchlist = decoded
    }
}

struct WatchlistItem: Codable, Identifiable, Equatable {
    let id: Int
    let title: String
    let posterPath: String?
    let releaseDate: String?
    let rating: Double?
    let overview: String?
    let dateAdded: Date
    
    var posterURL: URL? {
        guard let path = posterPath else { return nil }
        return URL(string: "https://image.tmdb.org/t/p/w200" + path)
    }
    
    init(id: Int, title: String, posterPath: String?, releaseDate: String?, rating: Double?, overview: String?) {
        self.id = id
        self.title = title
        self.posterPath = posterPath
        self.releaseDate = releaseDate
        self.rating = rating
        self.overview = overview
        self.dateAdded = Date()
    }
}
