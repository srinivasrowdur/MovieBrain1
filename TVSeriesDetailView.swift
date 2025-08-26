//  TVSeriesDetailView.swift
//  MovieBrain

import SwiftUI
import Combine

struct TVSeriesDetail: Decodable, Identifiable {
    let id: Int
    let name: String
    let overview: String?
    let poster_path: String?
    let first_air_date: String?
    let last_air_date: String?
    let number_of_seasons: Int?
    let number_of_episodes: Int?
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
final class TVSeriesDetailViewModel: ObservableObject {
    @Published var detail: TVSeriesDetail?
    @Published var isLoading = false
    @Published var errorMessage: String?
    
    func fetchDetail(for id: Int) async {
        isLoading = true
        errorMessage = nil
        do {
            var components = URLComponents(string: "https://api.themoviedb.org/3/tv/\(id)")!
            components.queryItems = [URLQueryItem(name: "language", value: "en-US")]
            var request = URLRequest(url: components.url!)
            request.httpMethod = "GET"
            request.timeoutInterval = 10
            request.allHTTPHeaderFields = [
                "accept": "application/json",
                "Authorization": "Bearer eyJhbGciOiJIUzI1NiJ9.eyJhdWQiOiJhNTdlMGJjM2I1ZjY1OTBhNWRjOTE0YmJiNGQxZjhhOCIsIm5iZiI6MTQ1MjAyMzc2OC4zNTUsInN1YiI6IjU2OGMxZmQ4OTI1MTQxNjlkMDAxOWQ5MiIsInNjb3BlcyI6WyJhcGlfcmVhZCJdLCJ2ZXJzaW9uIjoxfQ.1IgdmHd_G7qyB6GYZFQ76qONcS-frrO_Ll-Lq4DsDTg"
            ]
            let (data, _) = try await URLSession.shared.data(for: request)
            let decoded = try JSONDecoder().decode(TVSeriesDetail.self, from: data)
            self.detail = decoded
            self.isLoading = false
        } catch {
            self.detail = nil
            self.errorMessage = error.localizedDescription
            self.isLoading = false
        }
    }
}

struct TVSeriesDetailView: View {
    let seriesID: Int
    @StateObject private var viewModel = TVSeriesDetailViewModel()
    
    var body: some View {
        Group {
            if viewModel.isLoading {
                ProgressView()
            } else if let error = viewModel.errorMessage {
                Text("Error: \(error)").foregroundColor(.red)
            } else if let series = viewModel.detail {
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        if let poster = series.posterURL {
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
                        Text(series.name)
                            .font(.largeTitle).bold()
                        if let genres = series.genres, !genres.isEmpty {
                            Text(genres.map { $0.name }.joined(separator: ", "))
                                .font(.subheadline).foregroundColor(.secondary)
                        }
                        if let start = series.first_air_date {
                            Text("First aired: \(start)").font(.subheadline)
                        }
                        if let end = series.last_air_date, end != series.first_air_date {
                            Text("Last aired: \(end)").font(.subheadline)
                        }
                        if let seasons = series.number_of_seasons, let episodes = series.number_of_episodes {
                            Text("Seasons: \(seasons), Episodes: \(episodes)")
                                .font(.subheadline)
                        }
                        if let rating = series.vote_average {
                            Text("⭐️ \(String(format: "%.1f", rating))/10")
                                .font(.title2)
                                .foregroundColor(.yellow)
                        }
                        if let overview = series.overview {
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
        .task { await viewModel.fetchDetail(for: seriesID) }
        .navigationTitle("Details")
        .navigationBarTitleDisplayMode(.inline)
        .background(Color(.systemGroupedBackground))
    }
}

#Preview {
    NavigationView { TVSeriesDetailView(seriesID: 1399) } // Example ID
}
