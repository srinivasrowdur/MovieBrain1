//  PersonDetailView.swift
//  MovieBrain

import SwiftUI
import Combine
import Foundation


struct PersonDetail: Decodable, Identifiable {
    let id: Int
    let name: String
    let biography: String?
    let profile_path: String?
    let birthday: String?
    let place_of_birth: String?
    let deathday: String?
    let known_for_department: String?
    let popularity: Double?
    
    var profileURL: URL? {
        guard let path = profile_path else { return nil }
        return URL(string: "https://image.tmdb.org/t/p/w400" + path)
    }
}

struct CombinedCredits: Decodable {
    struct Credit: Decodable, Identifiable {
        let id: Int
        let media_type: String?
        let title: String?
        let name: String?
        let character: String?
        let poster_path: String?
        let release_date: String?
        let first_air_date: String?
        
        var displayTitle: String { title ?? name ?? "Untitled" }
        var displayDate: String? { release_date ?? first_air_date }
        var posterURL: URL? {
            guard let path = poster_path else { return nil }
            return URL(string: "https://image.tmdb.org/t/p/w200" + path)
        }
        
        var sortDate: Date? {
            let formatter = DateFormatter()
            formatter.dateFormat = "yyyy-MM-dd"
            if let dateStr = release_date ?? first_air_date {
                return formatter.date(from: dateStr)
            }
            return nil
        }
    }
    let cast: [Credit]
}

@MainActor
final class PersonDetailViewModel: ObservableObject {
    @Published var detail: PersonDetail?
    @Published var isLoading = false
    @Published var errorMessage: String?
    
    @Published var credits: CombinedCredits?
    @Published var isLoadingCredits = false
    @Published var creditsError: String?
    
    func fetchDetail(for id: Int) async {
        isLoading = true
        errorMessage = nil
        do {
            let person: PersonDetail = try await TMDBClient.shared.fetch(path: "/person/\(id)", query: ["language": "en-US"])
            self.detail = person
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
            let credits: CombinedCredits = try await TMDBClient.shared.fetch(path: "/person/\(id)/combined_credits", query: ["language": "en-US"])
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
                return "No internet connection. Please check your network settings."
            case .timedOut:
                return "The request timed out. Please try again later."
            case .cannotFindHost:
                return "Cannot find the server. Please check your network and try again."
            case .networkConnectionLost:
                return "Network connection was lost. Please try again."
            default:
                return "Network error: \(urlError.localizedDescription)"
            }
        } else if error is DecodingError {
            return "Failed to process data from the server."
        } else {
            return error.localizedDescription
        }
    }
}

struct PersonDetailView: View {
    let personID: Int
    @StateObject private var viewModel = PersonDetailViewModel()
    @Environment(FavoritesManager.self) private var favoritesManager
    
    private var isFavorite: Bool {
        favoritesManager.isFavorite(id: personID, mediaType: "person")
    }
    
    private func toggleFavorite() {
        guard let person = viewModel.detail else { return }
        let favoriteItem = FavoriteItem(
            id: person.id,
            mediaType: "person",
            title: person.name,
            posterPath: person.profile_path
        )
        favoritesManager.toggleFavorite(favoriteItem)
    }
    
    var body: some View {
        Group {
            if viewModel.isLoading {
                ProgressView()
                    .navigationTitle("Person")
                    .navigationBarTitleDisplayMode(.large)
            } else if let error = viewModel.errorMessage {
                Text("Error: \(error)")
                    .foregroundColor(.red)
                    .navigationTitle("Person")
                    .navigationBarTitleDisplayMode(.large)
            } else if let person = viewModel.detail {
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        if let profile = person.profileURL {
                            AsyncImage(url: profile) { image in
                                image.resizable().aspectRatio(contentMode: .fit)
                            } placeholder: {
                                Rectangle().fill(Color.gray.opacity(0.2))
                            }
                            .frame(maxWidth: 250, maxHeight: 400)
                            .cornerRadius(12)
                            .shadow(radius: 8)
                            .frame(maxWidth: .infinity)
                        }
                        if let dept = person.known_for_department {
                            Text(dept)
                                .font(.subheadline).foregroundColor(.secondary)
                        }
                        if let birthday = person.birthday {
                            Text("Born: \(birthday)").font(.subheadline)
                        }
                        if let place = person.place_of_birth {
                            Text("Place of Birth: \(place)").font(.subheadline)
                        }
                        if let death = person.deathday {
                            Text("Died: \(death)").font(.subheadline)
                        }
                        if let pop = person.popularity {
                            Text("Popularity: \(String(format: "%.1f", pop))")
                                .font(.subheadline)
                        }
                        if let bio = person.biography, !bio.isEmpty {
                            Divider()
                            Text("Biography")
                                .font(.title3).bold().padding(.bottom, 4)
                            Text(bio)
                        }
                        
                        if viewModel.isLoadingCredits {
                            ProgressView()
                        } else if let error = viewModel.creditsError {
                            Text("Credits error: \(error)").foregroundColor(.red)
                        } else if let credits = viewModel.credits, !credits.cast.isEmpty {
                            Divider()
                            Text("Credits").font(.title2).bold().padding(.bottom, 4)
                            ForEach(credits.cast.sorted { ($0.sortDate ?? .distantPast) > ($1.sortDate ?? .distantPast) }.prefix(15)) { credit in
                                if credit.media_type == "movie" {
                                    NavigationLink(destination: MovieDetailView(movieID: credit.id)) {
                                        creditRowContent(for: credit)
                                    }
                                } else if credit.media_type == "tv" {
                                    NavigationLink(destination: TVSeriesDetailView(seriesID: credit.id)) {
                                        creditRowContent(for: credit)
                                    }
                                } else {
                                    creditRowContent(for: credit)
                                }
                            }
                        }
                        
                        Spacer()
                    }
                    .padding()
                }
                .navigationTitle(person.name)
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
                    .navigationTitle("Person")
                    .navigationBarTitleDisplayMode(.large)
            }
        }
        .task {
            await viewModel.fetchDetail(for: personID)
            await viewModel.fetchCredits(for: personID)
        }
        .background(Color(.systemGroupedBackground))
    }
    
    @ViewBuilder
    private func creditRowContent(for credit: CombinedCredits.Credit) -> some View {
        HStack(alignment: .top, spacing: 10) {
            AsyncImage(url: credit.posterURL) { img in
                img.resizable().aspectRatio(contentMode: .fit)
            } placeholder: {
                Rectangle().fill(Color.gray.opacity(0.2))
            }
            .frame(width: 48, height: 72)
            .cornerRadius(5)
            VStack(alignment: .leading) {
                Text(credit.displayTitle).font(.headline)
                if let ch = credit.character, !ch.isEmpty {
                    Text("as \(ch)").font(.subheadline)
                }
                if let d = credit.displayDate, !d.isEmpty {
                    Text(d).font(.caption).foregroundColor(.secondary)
                }
                if let mt = credit.media_type {
                    Text(mt.capitalized).font(.caption2).foregroundColor(.blue)
                }
            }
        }
    }
}

#Preview {
    NavigationView { PersonDetailView(personID: 287) } // Example ID
}

