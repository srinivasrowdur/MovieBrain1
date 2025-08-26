//
//  FavoritesView.swift
//  MovieBrain
//
//  Created by Srinivas Rowdur on 04/02/2026.
//

import SwiftUI

struct FavoritesView: View {
    @Environment(FavoritesManager.self) private var favoritesManager
    @State private var selectedFilter: MediaFilter = .all
    
    enum MediaFilter: String, CaseIterable {
        case all = "All"
        case movie = "Movie"
        case tv = "TV"
        case person = "Person"
    }
    
    var filteredFavorites: [FavoriteItem] {
        if selectedFilter == .all {
            return favoritesManager.favorites
        }
        return favoritesManager.favorites.filter { $0.mediaType == selectedFilter.rawValue.lowercased() }
    }
    
    var body: some View {
        NavigationView {
            VStack {
                if !favoritesManager.favorites.isEmpty {
                    Picker("Filter", selection: $selectedFilter) {
                        ForEach(MediaFilter.allCases, id: \.self) { filter in
                            Text(filter.rawValue).tag(filter)
                        }
                    }
                    .pickerStyle(.segmented)
                    .padding(.horizontal)
                }
                
                if filteredFavorites.isEmpty {
                    emptyStateView
                } else {
                    favoritesList
                }
            }
            .navigationTitle("Favorites")
        }
    }
    
    private var favoritesList: some View {
        List {
            ForEach(filteredFavorites) { favorite in
                navigationLink(for: favorite) {
                    HStack(alignment: .top) {
                        AsyncImage(url: favorite.posterURL) { image in
                            image.resizable().aspectRatio(contentMode: .fit)
                        } placeholder: {
                            if favorite.mediaType == "person" && favorite.posterPath == nil {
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
                        
                        VStack(alignment: .leading, spacing: 4) {
                            Text(favorite.title)
                                .font(.headline)
                            Text(favorite.mediaType.capitalized)
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                            if let dateText = formattedDate(for: favorite.dateAdded) {
                                Text(dateText)
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                        }
                    }
                }
            }
            .onDelete(perform: deleteFavorites)
        }
        .listStyle(.plain)
        .animation(.default, value: filteredFavorites)
    }
    
    private var emptyStateView: some View {
        VStack(spacing: 16) {
            Image(systemName: selectedFilter == .all ? "star.slash" : "line.horizontal.3.decrease.circle")
                .font(.system(size: 60))
                .foregroundColor(.gray)
            
            Text(selectedFilter == .all ? "No Favorites Yet" : "No \(selectedFilter.rawValue)s")
                .font(.title2)
                .fontWeight(.semibold)
            
            Text(selectedFilter == .all ? 
                 "Start adding movies, TV shows, or people to your favorites!" :
                 "You haven't favorited any \(selectedFilter.rawValue.lowercased())s yet.")
                .font(.body)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
    
    @ViewBuilder
    private func navigationLink(for favorite: FavoriteItem, @ViewBuilder label: () -> some View) -> some View {
        switch favorite.mediaType {
        case "movie":
            NavigationLink(destination: MovieDetailView(movieID: favorite.id)) { label() }
        case "tv":
            NavigationLink(destination: TVSeriesDetailView(seriesID: favorite.id)) { label() }
        case "person":
            NavigationLink(destination: PersonDetailView(personID: favorite.id)) { label() }
        default:
            label()
        }
    }
    
    private func deleteFavorites(at offsets: IndexSet) {
        for index in offsets {
            let favorite = filteredFavorites[index]
            favoritesManager.removeFavorite(id: favorite.id, mediaType: favorite.mediaType)
        }
    }
    
    private func formattedDate(for date: Date) -> String? {
        let calendar = Calendar.current
        let now = Date()
        let components = calendar.dateComponents([.minute, .hour, .day, .weekOfYear, .month, .year], from: date, to: now)
        
        // Less than 1 hour: Don't show anything (too recent)
        if let minutes = components.minute, minutes < 60 {
            return nil
        }
        
        // Less than 24 hours: Show hours
        if let hours = components.hour, hours < 24 {
            return "Added \(hours)h ago"
        }
        
        // Less than 7 days: Show days
        if let days = components.day, days < 7 {
            return days == 1 ? "Added yesterday" : "Added \(days)d ago"
        }
        
        // Less than 4 weeks: Show weeks
        if let weeks = components.weekOfYear, weeks < 4 {
            return weeks == 1 ? "Added last week" : "Added \(weeks)w ago"
        }
        
        // Less than 12 months: Show months
        if let months = components.month, months < 12 {
            return months == 1 ? "Added last month" : "Added \(months)mo ago"
        }
        
        // More than a year: Show years
        if let years = components.year, years > 0 {
            return years == 1 ? "Added last year" : "Added \(years)y ago"
        }
        
        return nil
    }
}

#Preview {
    FavoritesView()
        .environment(FavoritesManager())
}
