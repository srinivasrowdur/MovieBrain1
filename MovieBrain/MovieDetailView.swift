//  MovieDetailView.swift
//  MovieBrain

import Foundation
import SwiftUI
import Combine

struct MovieCredits: Decodable {
    struct Cast: Decodable, Identifiable {
        let id: Int
        let name: String
        let character: String?
        let profile_path: String?
        var profileURL: URL? {
            guard let path = profile_path else { return nil }
            return URL(string: "https://image.tmdb.org/t/p/w200" + path)
        }
    }
    struct Crew: Decodable, Identifiable {
        let id: Int
        let name: String
        let job: String?
        let profile_path: String?
        var profileURL: URL? {
            guard let path = profile_path else { return nil }
            return URL(string: "https://image.tmdb.org/t/p/w200" + path)
        }
    }
    let cast: [Cast]
    let crew: [Crew]
}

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
    
    @Published var credits: MovieCredits?
    @Published var isLoadingCredits = false
    @Published var creditsError: String?
    
    func fetchDetail(for id: Int) async {
        isLoading = true
        errorMessage = nil
        do {
            let detail: MovieDetail = try await TMDBClient.shared.fetch(
                path: "/movie/\(id)",
                query: ["language": "en-US"]
            )
            self.detail = detail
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
            let credits: MovieCredits = try await TMDBClient.shared.fetch(path: "/movie/\(id)/credits", query: ["language": "en-US"])
            self.credits = credits
            self.isLoadingCredits = false
        } catch {
            self.credits = nil
            self.creditsError = error.localizedDescription
            self.isLoadingCredits = false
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
                        
                        if viewModel.isLoadingCredits {
                            ProgressView()
                        } else if let error = viewModel.creditsError {
                            Text("Credits error: \(error)").foregroundColor(.red)
                        } else if let credits = viewModel.credits {
                            let directors = credits.crew.filter { $0.job == "Director" }
                            if !directors.isEmpty {
                                Divider()
                                Text("Director").font(.title2).bold().padding(.bottom, 2)
                                ScrollView(.horizontal, showsIndicators: false) {
                                    HStack(spacing: 16) {
                                        ForEach(directors.prefix(5), id: \.id) { director in
                                            VStack(spacing: 8) {
                                                AsyncImage(url: director.profileURL) { img in
                                                    img.resizable().aspectRatio(contentMode: .fill)
                                                } placeholder: {
                                                    Rectangle().fill(Color.gray.opacity(0.2))
                                                }
                                                .frame(width: 80, height: 110)
                                                .clipShape(RoundedRectangle(cornerRadius: 10))
                                                Text(director.name)
                                                    .font(.headline).multilineTextAlignment(.center)
                                                    .frame(maxWidth: 80)
                                                Text("Director").font(.caption).foregroundColor(.secondary)
                                            }
                                        }
                                    }.padding(.vertical, 6)
                                }
                            }
                            
                            if !credits.cast.isEmpty {
                                Divider()
                                Text("Cast").font(.title2).bold().padding(.bottom, 2)
                                ScrollView(.horizontal, showsIndicators: false) {
                                    HStack(spacing: 16) {
                                        ForEach(credits.cast.prefix(15)) { cast in
                                            VStack(alignment: .center, spacing: 6) {
                                                AsyncImage(url: cast.profileURL) { img in
                                                    img.resizable().aspectRatio(contentMode: .fill)
                                                } placeholder: {
                                                    Rectangle().fill(Color.gray.opacity(0.2))
                                                }
                                                .frame(width: 72, height: 100)
                                                .clipShape(RoundedRectangle(cornerRadius: 8))
                                                Text(cast.name)
                                                    .font(.caption).bold()
                                                    .frame(maxWidth: 72)
                                                    .multilineTextAlignment(.center)
                                                if let ch = cast.character, !ch.isEmpty {
                                                    Text(ch).font(.caption2).foregroundColor(.secondary)
                                                        .frame(maxWidth: 72)
                                                        .multilineTextAlignment(.center)
                                                }
                                            }
                                        }
                                    }.padding(.vertical, 4)
                                }
                            }
                            if !credits.crew.isEmpty {
                                Divider()
                                Text("Crew").font(.title2).bold().padding(.bottom, 2)
                                ScrollView(.horizontal, showsIndicators: false) {
                                    HStack(spacing: 16) {
                                        ForEach(credits.crew.prefix(15)) { crew in
                                            VStack(alignment: .center, spacing: 6) {
                                                AsyncImage(url: crew.profileURL) { img in
                                                    img.resizable().aspectRatio(contentMode: .fill)
                                                } placeholder: {
                                                    Rectangle().fill(Color.gray.opacity(0.2))
                                                }
                                                .frame(width: 72, height: 100)
                                                .clipShape(RoundedRectangle(cornerRadius: 8))
                                                Text(crew.name)
                                                    .font(.caption).bold()
                                                    .frame(maxWidth: 72)
                                                    .multilineTextAlignment(.center)
                                                if let job = crew.job, !job.isEmpty {
                                                    Text(job).font(.caption2).foregroundColor(.secondary)
                                                        .frame(maxWidth: 72)
                                                        .multilineTextAlignment(.center)
                                                }
                                            }
                                        }
                                    }.padding(.vertical, 4)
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
            await viewModel.fetchDetail(for: movieID)
            await viewModel.fetchCredits(for: movieID)
        }
        .navigationTitle("Details")
        .navigationBarTitleDisplayMode(.inline)
        .background(Color(.systemGroupedBackground))
    }
}

#Preview {
    NavigationView { MovieDetailView(movieID: 603692) } // Example ID
}
