//
//  SwipeableMovieCard.swift
//  MovieBrain
//
//  Created by Srinivas Rowdur on 04/02/2026.
//

import SwiftUI

struct SwipeableMovieCard: View {
    let movie: NowPlayingResponse.Movie
    let onSwipeLeft: () -> Void
    let onSwipeRight: () -> Void
    let onTap: () -> Void
    
    @State private var offset: CGSize = .zero
    @State private var rotation: Double = 0
    
    private let swipeThreshold: CGFloat = 100
    
    var body: some View {
        ZStack {
            // Card content - POSTER ONLY for visual curiosity
            AsyncImage(url: movie.posterURL) { image in
                image
                    .resizable()
                    .aspectRatio(contentMode: .fill)
            } placeholder: {
                ZStack {
                    Rectangle()
                        .fill(Color.gray.opacity(0.2))
                    VStack {
                        ProgressView()
                        Text(movie.displayTitle)
                            .font(.caption)
                            .foregroundColor(.secondary)
                            .padding(.top, 8)
                    }
                }
            }
            .frame(width: UIScreen.main.bounds.width - 60, height: 520)
            .clipped()
            .cornerRadius(20)
            .shadow(color: .black.opacity(0.3), radius: 15, x: 0, y: 10)
            
            // Swipe indicators - Better visual feedback
            if abs(offset.width) > 20 {
                VStack {
                    if offset.width > 0 {
                        // Swipe Right - Add to Watchlist
                        HStack {
                            Spacer()
                            VStack {
                                Image(systemName: "bookmark.fill")
                                    .font(.system(size: 60))
                                    .foregroundColor(.white)
                                Text("WATCHLIST")
                                    .font(.title2)
                                    .fontWeight(.black)
                                    .foregroundColor(.white)
                            }
                            .padding(35)
                            .background(
                                RoundedRectangle(cornerRadius: 20)
                                    .fill(Color.green)
                                    .shadow(color: .green.opacity(0.6), radius: 20)
                            )
                            .opacity(min(Double(offset.width / swipeThreshold), 1.0))
                            .rotationEffect(.degrees(-20))
                            Spacer()
                        }
                    } else {
                        // Swipe Left - Skip
                        HStack {
                            Spacer()
                            VStack {
                                Image(systemName: "xmark")
                                    .font(.system(size: 60))
                                    .foregroundColor(.white)
                                Text("SKIP")
                                    .font(.title2)
                                    .fontWeight(.black)
                                    .foregroundColor(.white)
                            }
                            .padding(35)
                            .background(
                                RoundedRectangle(cornerRadius: 20)
                                    .fill(Color.red)
                                    .shadow(color: .red.opacity(0.6), radius: 20)
                            )
                            .opacity(min(Double(-offset.width / swipeThreshold), 1.0))
                            .rotationEffect(.degrees(20))
                            Spacer()
                        }
                    }
                    Spacer()
                }
                .frame(width: UIScreen.main.bounds.width - 60, height: 520)
            }
        }
        .offset(offset)
        .rotationEffect(.degrees(rotation))
        .gesture(
            DragGesture()
                .onChanged { gesture in
                    offset = gesture.translation
                    rotation = Double(gesture.translation.width / 20)
                }
                .onEnded { gesture in
                    if gesture.translation.width > swipeThreshold {
                        // Swipe Right - Add to Watchlist
                        withAnimation(.spring(response: 0.5, dampingFraction: 0.6)) {
                            offset = CGSize(width: 500, height: 0)
                            rotation = 20
                        }
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                            onSwipeRight()
                            resetPosition()
                        }
                    } else if gesture.translation.width < -swipeThreshold {
                        // Swipe Left - Skip
                        withAnimation(.spring(response: 0.5, dampingFraction: 0.6)) {
                            offset = CGSize(width: -500, height: 0)
                            rotation = -20
                        }
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                            onSwipeLeft()
                            resetPosition()
                        }
                    } else {
                        // Return to center
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) {
                            resetPosition()
                        }
                    }
                }
        )
        .onTapGesture {
            onTap()
        }
    }
    
    private func resetPosition() {
        offset = .zero
        rotation = 0
    }
    
    private func formatYear(_ dateString: String) -> String {
        let components = dateString.split(separator: "-")
        return components.first.map(String.init) ?? dateString
    }
}
