//  MovieDetailView.swift
//  MovieBrain

import SwiftUI
import Combine

struct MovieDetail: Decodable, Identifiable {
    let id: Int
    let title: String
    let overview: String?
    let poster_path: String?
    let release_date: String?
    let runtime: Int?
    let vote_average: Double?
    let genres: [Genre]?
    
    struct Genre: Decodable, Identifiable {
        let id: Int
        let name: String
    }
    
    var posterURL: URL? {
        guard let path = poster_path else { return nil }
        return URL(string: "https://image.tmdb.org/t/p/w400" + path)
    }
}

@MainActor
final class MovieDetailViewModel: ObservableObject {
    @Published var detail: MovieDetail?
    @Published var isLoading = false
    @Published var errorMessage: String?
    
    func fetchDetail(for id: Int) async {
        isLoading = true
        errorMessage = nil
        do {
            var components = URLComponents(string: "https://api.themoviedb.org/3/movie/\(id)")!
            components.queryItems = [URLQueryItem(name: "language", value: "en-US")]
            var request = URLRequest(url: components.url!)
            request.httpMethod = "GET"
            request.timeoutInterval = 10
            request.allHTTPHeaderFields = [
                "accept": "application/json",
                "Authorization": "Bearer eyJhbGciOiJIUzI1NiJ9.eyJhdWQiOiJhNTdlMGJjM2I1ZjY1OTBhNWRjOTE0YmJiNGQxZjhhOCIsIm5iZiI6MTQ1MjAyMzc2OC4zNTUsInN1YiI6IjU2OGMxZmQ4OTI1MTQxNjlkMDAxOWQ5MiIsInNjb3BlcyI6WyJhcGlfcmVhZCJdLCJ2ZXJzaW9uIjoxfQ.1IgdmHd_G7qyB6GYZFQ76qONcS-frrO_Ll-Lq4DsDTg"
            ]
            let (data, _) = try await URLSession.shared.data(for: request)
            let decoded = try JSONDecoder().decode(MovieDetail.self, from: data)
            self.detail = decoded
            self.isLoading = false
        } catch {
            self.detail = nil
            self.errorMessage = error.localizedDescription
            self.isLoading = false
        }
    }
}

struct MovieDetailView: View {
    let movieID: Int
    @StateObject private var viewModel = MovieDetailViewModel()
    
    var body: some View {
        Group {
            if viewModel.isLoading {
                ProgressView()
            } else if let error = viewModel.errorMessage {
                Text("Error: \(error)").foregroundColor(.red)
            } else if let movie = viewModel.detail {
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        if let poster = movie.posterURL {
                            AsyncImage(url: poster) { image in
                                image.resizable().aspectRatio(contentMode: .fit)
                            } placeholder: {
                                Rectangle().fill(Color.gray.opacity(0.2))
                            }
                            .frame(maxWidth: 250, maxHeight: 400)
                            .cornerRadius(12)
                            .shadow(radius: 8)
                            .frame(maxWidth: .infinity)
                        }
                        Text(movie.title)
                            .font(.largeTitle).bold()
                        if let genres = movie.genres, !genres.isEmpty {
                            Text(genres.map { $0.name }.joined(separator: ", "))
                                .font(.subheadline).foregroundColor(.secondary)
                        }
                        if let release = movie.release_date {
                            Text("Release: \(release)").font(.subheadline)
                        }
                        if let runtime = movie.runtime {
                            Text("Runtime: \(runtime) min").font(.subheadline)
                        }
                        if let rating = movie.vote_average {
                            Text("⭐️ \(String(format: "%.1f", rating))/10")
                                .font(.title2)
                                .foregroundColor(.yellow)
                        }
                        if let overview = movie.overview {
                            Divider()
                            Text("Overview")
                                .font(.title3).bold().padding(.bottom, 4)
                            Text(overview)
                        }
                        Spacer()
                    }
                    .padding()
                }
            } else {
                Text("No details available.")
            }
        }
        .task { await viewModel.fetchDetail(for: movieID) }
        .navigationTitle("Details")
        .navigationBarTitleDisplayMode(.inline)
        .background(Color(.systemGroupedBackground))
    }
}

#Preview {
    NavigationView { MovieDetailView(movieID: 603692) } // Example ID
}
