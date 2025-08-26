//
//  MainTabView.swift
//  MovieBrain
//
//  Created by Srinivas Rowdur on 04/02/2026.
//

import SwiftUI

struct MainTabView: View {
    @State private var selectedTab = 0
    
    var body: some View {
        TabView(selection: $selectedTab) {
            ContentView()
                .tabItem {
                    Label("Search", systemImage: "magnifyingglass")
                }
                .tag(0)
            
            DiscoverView()
                .tabItem {
                    Label("Discover", systemImage: "flame.fill")
                }
                .tag(1)
            
            WatchlistView()
                .tabItem {
                    Label("Watchlist", systemImage: "bookmark.fill")
                }
                .tag(2)
            
            FavoritesView()
                .tabItem {
                    Label("Favorites", systemImage: "star.fill")
                }
                .tag(3)
        }
    }
}

#Preview {
    MainTabView()
        .environment(FavoritesManager())
        .environment(WatchlistManager())
}
