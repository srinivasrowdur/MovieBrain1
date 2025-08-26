//  PeopleCarousel.swift
//  MovieBrain

import SwiftUI

struct PeopleCarousel<Item: Identifiable>: View {
    let title: String
    let items: [Item]
    let name: (Item) -> String
    let subtitle: (Item) -> String?
    let imageURL: (Item) -> URL?
    let onPersonTap: ((Item) -> AnyView?)?

    init(
        title: String,
        items: [Item],
        name: @escaping (Item) -> String,
        subtitle: @escaping (Item) -> String? = { _ in nil },
        imageURL: @escaping (Item) -> URL?,
        onPersonTap: ((Item) -> AnyView?)? = nil
    ) {
        self.title = title
        self.items = items
        self.name = name
        self.subtitle = subtitle
        self.imageURL = imageURL
        self.onPersonTap = onPersonTap
    }
    
    var body: some View {
        if !items.isEmpty {
            Divider()
            Text(title).font(.title2).bold().padding(.bottom, 2)
            ScrollView(.horizontal, showsIndicators: false) {
                LazyHStack(spacing: 16) {
                    ForEach(items.prefix(15)) { item in
                        let card = VStack(spacing: 8) {
                            AsyncImage(url: imageURL(item)) { img in
                                img.resizable().aspectRatio(contentMode: .fill)
                            } placeholder: {
                                if imageURL(item) == nil {
                                    Image(systemName: "person.crop.circle.fill")
                                        .resizable()
                                        .aspectRatio(contentMode: .fit)
                                        .foregroundColor(.gray.opacity(0.7))
                                        .background(Color.gray.opacity(0.2))
                                } else {
                                    Rectangle()
                                        .fill(Color.gray.opacity(0.2))
                                }
                            }
                            .frame(width: 100, height: 140)
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                            Text(name(item))
                                .font(.subheadline).bold()
                                .lineLimit(2)
                                .fixedSize(horizontal: false, vertical: true)
                                .frame(maxWidth: 100)
                                .multilineTextAlignment(.center)
                            if let sub = subtitle(item), !sub.isEmpty {
                                Text(sub)
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                                    .lineLimit(2)
                                    .fixedSize(horizontal: false, vertical: true)
                                    .frame(maxWidth: 100)
                                    .multilineTextAlignment(.center)
                            }
                        }
                        
                        if let destinationView = onPersonTap?(item) {
                            NavigationLink(destination: destinationView) {
                                card
                            }
                            .buttonStyle(PlainButtonStyle())
                        } else {
                            card
                        }
                    }
                }
                .padding(.vertical, 4)
            }
        }
    }
}
