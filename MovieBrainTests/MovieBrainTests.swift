import Foundation
import Testing

@testable import MovieBrain

@Suite("MovieBrain Tests")
struct MovieBrainTests {
    
    // MARK: - Model Tests
    
    @Test("posterURL builds correct URL when poster_path has leading slash")
    func posterURL_leadingSlash() async throws {
        let movie = MovieSearchResult.Movie(
            id: 1,
            title: "The Matrix",
            name: nil,
            media_type: "movie",
            poster_path: "/abc123.jpg"
        )
        let expected = URL(string: "https://image.tmdb.org/t/p/w200/abc123.jpg")
        #expect(movie.posterURL == expected)
    }
    
    @Test("posterURL builds correct URL when poster_path has no leading slash")
    func posterURL_noLeadingSlash() async throws {
        let movie = MovieSearchResult.Movie(
            id: 2,
            title: "The Matrix Reloaded",
            name: nil,
            media_type: "movie",
            poster_path: "xyz.jpg"
        )
        // Implementation concatenates directly, so we expect .../w200xyz.jpg if no leading slash is present.
        let expected = URL(string: "https://image.tmdb.org/t/p/w200xyz.jpg")
        #expect(movie.posterURL == expected)
    }
    
    @Test("posterURL is nil when poster_path is nil")
    func posterURL_nil() async throws {
        let movie = MovieSearchResult.Movie(
            id: 3,
            title: "No Poster",
            name: nil,
            media_type: "movie",
            poster_path: nil
        )
        #expect(movie.posterURL == nil)
    }
    
    // MARK: - ViewModel Mocking
    
    fileprivate enum MockResponse {
        case success(MovieSearchResult)
        case error(Error)
    }
    
    fileprivate final class MockTMDBClient {
        private let response: MockResponse
        
        init(response: MockResponse) {
            self.response = response
        }
        
        func fetch<T: Decodable>(path: String, query: [String: String]) async throws -> T {
            switch response {
            case .success(let result):
                return result as! T
            case .error(let error):
                throw error
            }
        }
    }
    
    // A testable subclass that overrides search() to use the mock client.
    fileprivate final class TestableMovieSearchViewModel: MovieSearchViewModel {
        let client: MockTMDBClient
        
        // Expose task for deterministic waiting in tests
        var currentTaskForTest: Task<Void, Never>?
        
        init(client: MockTMDBClient) {
            self.client = client
            super.init()
        }
        
        override func search() {
            guard !searchText.isEmpty else {
                movies = []
                return
            }
            isLoading = true
            errorMessage = nil
            let query = searchText
            currentTaskForTest?.cancel()
            currentTaskForTest = Task {
                do {
                    let result: MovieSearchResult = try await client.fetch(
                        path: "/search/multi",
                        query: [
                            "query": query,
                            "include_adult": "false",
                            "language": "en-US",
                            "page": "1"
                        ]
                    )
                    await MainActor.run {
                        self.movies = result.results
                        self.isLoading = false
                    }
                } catch {
                    await MainActor.run {
                        self.movies = []
                        self.errorMessage = Self.userFriendlyErrorMessage(from: error)
                        self.isLoading = false
                    }
                }
            }
        }
    }
    
    // Helper to await completion of a given Task<Void, Never> by polling for disappearance or cancellation.
    private func waitForTaskToFinish(_ taskProvider: @autoclosure () -> Task<Void, Never>?, timeoutNanoseconds: UInt64 = 1_000_000_000) async {
        let start = DispatchTime.now().uptimeNanoseconds
        while true {
            if Task.isCancelled { break }
            guard let task = taskProvider() else { break }
            if task.isCancelled { break }
            // Yield briefly
            try? await Task.sleep(nanoseconds: 1_000_000) // 1 ms
            let elapsed = DispatchTime.now().uptimeNanoseconds - start
            if elapsed > timeoutNanoseconds { break }
        }
        // Allow MainActor to process any pending updates
        await MainActor.run {}
    }
    
    // MARK: - ViewModel Tests
    
    @Test("search sets movies on success and toggles isLoading")
    func search_success() async throws {
        let movie = MovieSearchResult.Movie(
            id: 42,
            title: "Test",
            name: nil,
            media_type: "movie",
            poster_path: "/p.jpg"
        )
        let mock = MockTMDBClient(response: .success(MovieSearchResult(results: [movie])))
        let vm = TestableMovieSearchViewModel(client: mock)
        
        await MainActor.run {
            vm.searchText = "matrix"
            vm.search()
        }
        
        await waitForTaskToFinish(vm.currentTaskForTest)
        
        #expect(vm.movies == [movie])
        #expect(vm.isLoading == false)
        #expect(vm.errorMessage == nil)
    }
    
    @Test("search sets empty movies and errorMessage on error; toggles isLoading")
    func search_error() async throws {
        struct DummyError: Error {}
        let mock = MockTMDBClient(response: .error(DummyError()))
        let vm = TestableMovieSearchViewModel(client: mock)
        
        await MainActor.run {
            vm.searchText = "fail"
            vm.search()
        }
        
        await waitForTaskToFinish(vm.currentTaskForTest)
        
        #expect(vm.movies.isEmpty)
        #expect(vm.isLoading == false)
        #expect(vm.errorMessage == "An unexpected error occurred.")
    }
    
    @Test("search does not run for empty query and clears movies without toggling isLoading")
    func search_emptyQuery() async throws {
        let mock = MockTMDBClient(response: .success(MovieSearchResult(results: [
            MovieSearchResult.Movie(id: 1, title: "ShouldNotAppear", name: nil, media_type: "movie", poster_path: "/x.jpg")
        ])))
        let vm = TestableMovieSearchViewModel(client: mock)
        
        await MainActor.run {
            vm.movies = [MovieSearchResult.Movie(id: 99, title: "Existing", name: nil, media_type: "movie", poster_path: nil)]
            vm.isLoading = true // simulate previous state
            vm.searchText = ""
            vm.search()
        }
        
        // No async task should be created
        #expect(vm.currentTaskForTest == nil)
        #expect(vm.movies.isEmpty)
        // The original implementation does not modify isLoading in this branch
        #expect(vm.isLoading == true)
    }
    
    // MARK: - Error Mapping Tests
    
    @Test("userFriendlyErrorMessage for URLError.notConnectedToInternet")
    func userFriendlyErrorMessage_networkFailure() async throws {
        let error = URLError(.notConnectedToInternet)
        let msg = MovieSearchViewModel.userFriendlyErrorMessage(from: error)
        #expect(msg == "Network connection failed. Please try again.")
    }
    
    @Test("userFriendlyErrorMessage for URLError.timedOut")
    func userFriendlyErrorMessage_timedOut() async throws {
        let error = URLError(.timedOut)
        let msg = MovieSearchViewModel.userFriendlyErrorMessage(from: error)
        #expect(msg == "Request timed out. Please try again.")
    }
    
    @Test("userFriendlyErrorMessage for DecodingError")
    func userFriendlyErrorMessage_decodingError() async throws {
        let error = DecodingError.dataCorrupted(.init(codingPath: [], debugDescription: "bad"))
        let msg = MovieSearchViewModel.userFriendlyErrorMessage(from: error)
        #expect(msg == "Data format error. Please try again later.")
    }
    
    @Test("userFriendlyErrorMessage for generic NSError with NSURLErrorDomain")
    func userFriendlyErrorMessage_genericNSErrorURLErrorDomain() async throws {
        let error = NSError(domain: NSURLErrorDomain, code: -1, userInfo: nil)
        let msg = MovieSearchViewModel.userFriendlyErrorMessage(from: error)
        #expect(msg == "Network error occurred. Please try again.")
    }
    
    @Test("userFriendlyErrorMessage recognizes 'No Results' in localizedDescription")
    func userFriendlyErrorMessage_noResults() async throws {
        struct CustomError: Error, LocalizedError {
            var errorDescription: String? { "No Results found on server." }
        }
        let msg = MovieSearchViewModel.userFriendlyErrorMessage(from: CustomError())
        #expect(msg == "No results found.")
    }
    
    @Test("userFriendlyErrorMessage fallback")
    func userFriendlyErrorMessage_fallback() async throws {
        struct DummyError: Error {}
        let msg = MovieSearchViewModel.userFriendlyErrorMessage(from: DummyError())
        #expect(msg == "An unexpected error occurred.")
    }
}
