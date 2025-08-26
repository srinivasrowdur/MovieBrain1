//  PersonDetailView.swift
//  MovieBrain

import SwiftUI
import Combine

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
            var components = URLComponents(string: "https://api.themoviedb.org/3/person/\(id)")!
            components.queryItems = [URLQueryItem(name: "language", value: "en-US")]
            var request = URLRequest(url: components.url!)
            request.httpMethod = "GET"
            request.timeoutInterval = 10
            request.allHTTPHeaderFields = [
                "accept": "application/json",
                "Authorization": "Bearer eyJhbGciOiJIUzI1NiJ9.eyJhdWQiOiJhNTdlMGJjM2I1ZjY1OTBhNWRjOTE0YmJiNGQxZjhhOCIsIm5iZiI6MTQ1MjAyMzc2OC4zNTUsInN1YiI6IjU2OGMxZmQ4OTI1MTQxNjlkMDAxOWQ5MiIsInNjb3BlcyI6WyJhcGlfcmVhZCJdLCJ2ZXJzaW9uIjoxfQ.1IgdmHd_G7qyB6GYZFQ76qONcS-frrO_Ll-Lq4DsDTg"
            ]
            let (data, _) = try await URLSession.shared.data(for: request)
            let decoded = try JSONDecoder().decode(PersonDetail.self, from: data)
            self.detail = decoded
            self.isLoading = false
        } catch {
            self.detail = nil
            self.errorMessage = error.localizedDescription
            self.isLoading = false
        }
    }
    
    func fetchCredits(for id: Int) async {
        isLoadingCredits = true
        creditsError = nil
        do {
            var components = URLComponents(string: "https://api.themoviedb.org/3/person/\(id)/combined_credits")!
            components.queryItems = [URLQueryItem(name: "language", value: "en-US")]
            var request = URLRequest(url: components.url!)
            request.httpMethod = "GET"
            request.timeoutInterval = 10
            request.allHTTPHeaderFields = [
                "accept": "application/json",
                "Authorization": "Bearer eyJhbGciOiJIUzI1NiJ9.eyJhdWQiOiJhNTdlMGJjM2I1ZjY1OTBhNWRjOTE0YmJiNGQxZjhhOCIsIm5iZiI6MTQ1MjAyMzc2OC4zNTUsInN1YiI6IjU2OGMxZmQ4OTI1MTQxNjlkMDAxOWQ5MiIsInNjb3BlcyI6WyJhcGlfcmVhZCJdLCJ2ZXJzaW9uIjoxfQ.1IgdmHd_G7qyB6GYZFQ76qONcS-frrO_Ll-Lq4DsDTg"
            ]
            let (data, _) = try await URLSession.shared.data(for: request)
            let decoded = try JSONDecoder().decode(CombinedCredits.self, from: data)
            self.credits = decoded
            self.isLoadingCredits = false
        } catch {
            self.credits = nil
            self.creditsError = error.localizedDescription
            self.isLoadingCredits = false
        }
    }
}

struct PersonDetailView: View {
    let personID: Int
    @StateObject private var viewModel = PersonDetailViewModel()
    
    var body: some View {
        Group {
            if viewModel.isLoading {
                ProgressView()
            } else if let error = viewModel.errorMessage {
                Text("Error: \(error)").foregroundColor(.red)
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
                        Text(person.name)
                            .font(.largeTitle).bold()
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
                        
                        Spacer()
                    }
                    .padding()
                }
            } else {
                Text("No details available.")
            }
        }
        .task {
            await viewModel.fetchDetail(for: personID)
            await viewModel.fetchCredits(for: personID)
        }
        .navigationTitle("Person")
        .navigationBarTitleDisplayMode(.inline)
        .background(Color(.systemGroupedBackground))
    }
}

#Preview {
    NavigationView { PersonDetailView(personID: 287) } // Example ID
}

