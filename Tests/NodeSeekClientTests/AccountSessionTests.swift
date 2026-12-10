import Foundation
import NodeSeekCore
import Testing
import WebKit
@testable import NodeSeekClient

@MainActor
struct AccountSessionTests {
    @Test func websitePagesShareTheDefaultDataStore() {
        #expect(SitePage.configuration().websiteDataStore === WKWebsiteDataStore.default())
    }

    @Test(arguments: [true, false])
    func pendingActionWaitsForTheExistingLoginCheck(signedIn: Bool) async throws {
        let response = try snapshot(signedIn: signedIn)
        let (started, start) = AsyncStream<Void>.makeStream()
        let (results, result) = AsyncStream<AuthenticationSnapshot>.makeStream()
        var requests = 0
        let account = session { _ in
            requests += 1
            start.yield(())
            var iterator = results.makeAsyncIterator()
            return try #require(await iterator.next())
        }
        let refresh = Task { await account.refresh() }
        var startedIterator = started.makeAsyncIterator()
        _ = await startedIterator.next()

        let (tapped, tap) = AsyncStream<Void>.makeStream()
        var events: [String] = []
        let action = Task {
            tap.yield(())
            try await account.withConfirmedSignIn(onSignedOut: { events.append("login") }) { user in
                events.append("open-\(user.id)")
            }
        }
        var tappedIterator = tapped.makeAsyncIterator()
        _ = await tappedIterator.next()
        #expect(account.signInStatus == .unconfirmed)
        #expect(events.isEmpty)

        result.yield(response)
        result.finish()
        try await action.value
        await refresh.value
        #expect(account.signInStatus == (signedIn ? .signedIn : .signedOut))
        #expect(events == (signedIn ? ["open-42"] : ["login"]))
        #expect(requests == 1)
    }

    @Test func failedConfirmationCanBeRetriedWithoutOpeningLogin() async throws {
        let response = try snapshot(signedIn: true)
        var attempts = 0
        let account = session { force in
            #expect(force)
            attempts += 1
            if attempts == 1 { throw SiteError.message("暂时无法连接") }
            return response
        }
        var openedEditor = false
        var openedLogin = false
        func open() async throws {
            try await account.withConfirmedSignIn(onSignedOut: { openedLogin = true }) { _ in
                openedEditor = true
            }
        }

        await #expect(throws: SiteError.self) { try await open() }
        #expect(account.signInStatus == .unconfirmed)
        #expect(!openedEditor && !openedLogin)

        try await open()
        #expect(openedEditor && !openedLogin)
        #expect(attempts == 2)
    }

    @Test func leavingTheScreenWhileWaitingDoesNotOpenEitherScreen() async throws {
        let response = try snapshot(signedIn: true)
        let (started, start) = AsyncStream<Void>.makeStream()
        let (results, result) = AsyncStream<AuthenticationSnapshot>.makeStream()
        let account = session { _ in
            start.yield(())
            var iterator = results.makeAsyncIterator()
            return try #require(await iterator.next())
        }
        var opened = false
        let action = Task {
            try await account.withConfirmedSignIn(onSignedOut: { opened = true }) { _ in opened = true }
        }
        var startedIterator = started.makeAsyncIterator()
        _ = await startedIterator.next()
        action.cancel()
        result.yield(response)
        result.finish()

        await #expect(throws: CancellationError.self) { try await action.value }
        #expect(account.signInStatus == .signedIn)
        #expect(!opened)
    }

    #if DEBUG
    @Test(arguments: [true, false])
    func signOutChecksTheWebsiteBeforeChangingAccounts(stillSignedIn: Bool) async throws {
        let member = try snapshot(signedIn: true)
        let result = try snapshot(signedIn: stillSignedIn)
        var reads = 0
        let website = SiteDataStore(disk: nil) {
            reads += 1
            return reads == 1 ? member : result
        }
        website.responsesForUITests = ["POST /api/account/signOut": Data(#"{"success":true}"#.utf8)]
        let account = AccountSession(website: website) { _ in member }
        await account.refresh()
        if stillSignedIn {
            await #expect(throws: SiteError.self) { try await account.signOut(userID: 42) }
        } else {
            try await account.signOut(userID: 42)
        }
        #expect(account.signInStatus == (stillSignedIn ? .signedIn : .signedOut))
        #expect(reads == 2)
    }

    @Test func blockedSignOutPreservesTheAccountForVerification() async throws {
        let member = try snapshot(signedIn: true)
        let website = SiteDataStore(disk: nil) { member }
        website.responsesForUITests = [:]
        website.responseStepsForUITests = ["POST /api/account/signOut": [
            .init(data: nil, delayMilliseconds: nil, error: "官网未返回可读取的数据 (403)", subsequentResponses: nil)
        ]]
        let account = AccountSession(website: website) { _ in member }
        await account.refresh()
        await #expect(throws: CancellationError.self) { try await account.signOut(userID: 99) }
        do {
            try await account.signOut(userID: 42)
            Issue.record("Expected a verification prompt")
        } catch {
            #expect(LoadFailure(error).kind == .verificationRequired)
        }
        #expect(account.signInStatus == .signedIn)
        #expect(account.user?.id == 42)
    }
    #endif

    @Test(arguments: [true, false])
    func switchingAccountsOrSigningOutDeletesSavedPages(signOut: Bool) async throws {
        let directory = URL.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        let suite = UUID().uuidString
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let disk = PersistentResponseStore(directory: directory)
        let website = SiteDataStore(disk: disk, defaults: defaults)
        let member = try snapshot(signedIn: true)
        website.observe(member)
        let saved = [
            website.feedKey(.home, includeBlocked: false, viewerID: 42),
            website.threadKey(id: 10, page: 2, includeBlocked: false, viewerID: 42)
        ]
        for key in saved {
            disk.insert(Data("42".utf8), kind: key.kind, path: key.path, owner: key.userID)
        }
        await disk.finishPendingWrites()
        website.observe(member)
        for key in saved {
            #expect(website.cached(Int.self, key: key) == 42)
        }

        if signOut {
            website.resetAuthentication()
        } else {
            website.observe(try snapshot(signedIn: true, id: 99))
        }
        await disk.finishPendingWrites()
        let reopened = PersistentResponseStore(directory: directory)
        for key in saved {
            #expect(reopened.data(kind: key.kind, path: key.path, owner: key.userID) == nil)
        }
    }

    @Test func aWriteFromBeforeSignOutCannotSucceedAfterTheSameAccountReturns() async throws {
        let member = try snapshot(signedIn: true)
        let website = SiteDataStore(disk: nil) { member }
        _ = try await website.bootstrap()
        var sent = false
        await #expect(throws: CancellationError.self) {
            try await website.write(path: "/api/content/new-comment", userID: 42, postID: 10) {
                sent = true
                website.resetAuthentication()
                website.observe(member)
                return true
            }
        }
        #expect(sent)
    }

    @Test func localSignOutOnlyClearsNodeSeekCookies() async throws {
        let store = WKWebsiteDataStore.nonPersistent()
        for domain in ["www.nodeseek.com", ".nodeseek.com", "example.org", "notnodeseek.com"] {
            let cookie = try #require(HTTPCookie(properties: [
                .name: "test", .value: "sample", .domain: domain, .path: "/"
            ]))
            await store.httpCookieStore.setCookie(cookie)
        }
        await AccountSession.clearWebsiteLogin(in: store)
        let remaining = await store.httpCookieStore.allCookies()
        #expect(remaining.map(\.domain).sorted() == ["example.org", "notnodeseek.com"])
    }

    private func session(load: @escaping @MainActor (Bool) async throws -> AuthenticationSnapshot) -> AccountSession {
        AccountSession(website: SiteDataStore(disk: nil), loadAuthentication: load)
    }

    private func snapshot(signedIn: Bool, id: Int = 42) throws -> AuthenticationSnapshot {
        let user = signedIn ? #"{"id":\#(id),"name":"Test user"}"# : "null"
        return try JSONDecoder().decode(AuthenticationSnapshot.self, from: Data("{\"ready\":true,\"user\":\(user)}".utf8))
    }
}
