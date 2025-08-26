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

@MainActor
final class PersonDetailViewModel: ObservableObject {
    @Published var detail: PersonDetail?
    @Published var isLoading = false
    @Published var errorMessage: String?
    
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
                        Spacer()
                    }
                    .padding()
                }
            } else {
                Text("No details available.")
            }
        }
        .task { await viewModel.fetchDetail(for: personID) }
        .navigationTitle("Person")
        .navigationBarTitleDisplayMode(.inline)
        .background(Color(.systemGroupedBackground))
    }
}

#Preview {
    NavigationView { PersonDetailView(personID: 287) } // Example ID
}
