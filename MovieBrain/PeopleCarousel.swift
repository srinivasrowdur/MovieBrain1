//  PeopleCarousel.swift
//  MovieBrain

import SwiftUI

struct PeopleCarousel<Item: Identifiable>: View {
    let title: String
    let items: [Item]
    let name: (Item) -> String
    let subtitle: (Item) -> String?
    let imageURL: (Item) -> URL?
    
    var body: some View {
        if !items.isEmpty {
            Divider()
            Text(title).font(.title2).bold().padding(.bottom, 2)
            ScrollView(.horizontal, showsIndicators: false) {
                LazyHStack(spacing: 16) {
                    ForEach(items.prefix(15)) { item in
                        VStack(spacing: 8) {
                            AsyncImage(url: imageURL(item)) { img in
                                img.resizable().aspectRatio(contentMode: .fill)
                            } placeholder: {
                                Rectangle().fill(Color.gray.opacity(0.2))
                            }
                            .frame(width: 72, height: 100)
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                            Text(name(item))
                                .font(.caption).bold()
                                .frame(maxWidth: 72)
                                .multilineTextAlignment(.center)
                            if let sub = subtitle(item), !sub.isEmpty {
                                Text(sub)
                                    .font(.caption2)
                                    .foregroundColor(.secondary)
                                    .frame(maxWidth: 72)
                                    .multilineTextAlignment(.center)
                            }
                        }
                    }
                }
                .padding(.vertical, 4)
            }
        }
    }
}
