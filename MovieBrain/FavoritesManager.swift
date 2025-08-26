//
//  FavoritesManager.swift
//  MovieBrain
//
//  Created by Srinivas Rowdur on 04/02/2026.
//

import Foundation
import SwiftUI

@Observable
class FavoritesManager {
    var favorites: [FavoriteItem] = []
    
    private let saveKey = "SavedFavorites"
    
    init() {
        loadFavorites()
    }
    
    func addFavorite(_ item: FavoriteItem) {
        guard !isFavorite(id: item.id, mediaType: item.mediaType) else { return }
        favorites.append(item)
        saveFavorites()
    }
    
    func removeFavorite(id: Int, mediaType: String) {
        favorites.removeAll { $0.id == id && $0.mediaType == mediaType }
        saveFavorites()
    }
    
    func toggleFavorite(_ item: FavoriteItem) {
        if isFavorite(id: item.id, mediaType: item.mediaType) {
            removeFavorite(id: item.id, mediaType: item.mediaType)
        } else {
            addFavorite(item)
        }
    }
    
    func isFavorite(id: Int, mediaType: String) -> Bool {
        favorites.contains { $0.id == id && $0.mediaType == mediaType }
    }
    
    // MARK: - Persistence
    
    private func saveFavorites() {
        if let encoded = try? JSONEncoder().encode(favorites) {
            UserDefaults.standard.set(encoded, forKey: saveKey)
        }
    }
    
    private func loadFavorites() {
        guard let data = UserDefaults.standard.data(forKey: saveKey),
              let decoded = try? JSONDecoder().decode([FavoriteItem].self, from: data) else {
            return
        }
        favorites = decoded
    }
}

struct FavoriteItem: Codable, Identifiable, Equatable {
    let id: Int
    let mediaType: String // "movie", "tv", "person"
    let title: String
    let posterPath: String?
    let dateAdded: Date
    
    var posterURL: URL? {
        guard let path = posterPath else { return nil }
        return URL(string: "https://image.tmdb.org/t/p/w200" + path)
    }
    
    init(id: Int, mediaType: String, title: String, posterPath: String?) {
        self.id = id
        self.mediaType = mediaType
        self.title = title
        self.posterPath = posterPath
        self.dateAdded = Date()
    }
}
