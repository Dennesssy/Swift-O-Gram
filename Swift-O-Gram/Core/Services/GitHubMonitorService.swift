// GitHubMonitorService.swift
// Lightweight poller for GitHub repo commits; posts notifications via AppNotifications when new commits arrive.

import Foundation
import Combine

@MainActor
final class GitHubMonitorService: ObservableObject {
    static let shared = GitHubMonitorService()

    @Published private(set) var isMonitoring: Bool = false

    private var monitorTask: Task<Void, Never>? = nil

    private init() {}

    private var owner: String { UserDefaults.standard.string(forKey: "gh_owner") ?? "" }
    private var repo: String { UserDefaults.standard.string(forKey: "gh_repo") ?? "" }
    private var token: String? { UserDefaults.standard.string(forKey: "gh_token") }
    private var interval: TimeInterval { TimeInterval(UserDefaults.standard.double(forKey: "gh_poll_interval")) > 0 ? UserDefaults.standard.double(forKey: "gh_poll_interval") : 60 }

    private func lastShaKey() -> String {
        "gh_last_sha_\(owner)_\(repo)"
    }

    func configure(owner: String, repo: String, token: String?, interval: TimeInterval) {
        UserDefaults.standard.set(owner, forKey: "gh_owner")
        UserDefaults.standard.set(repo, forKey: "gh_repo")
        if let t = token { UserDefaults.standard.set(t, forKey: "gh_token") } else { UserDefaults.standard.removeObject(forKey: "gh_token") }
        UserDefaults.standard.set(interval, forKey: "gh_poll_interval")
    }

    func start(notifications: AppNotifications?) {
        guard !isMonitoring else { return }
        guard !owner.isEmpty && !repo.isEmpty else { return }
        isMonitoring = true
        monitorTask = Task.detached { [weak self] in
            guard let self = self else { return }
            while !Task.isCancelled {
                await self.checkOnce(notifications: notifications)
                do {
                    try await Task.sleep(nanoseconds: UInt64(self.interval * 1_000_000_000))
                } catch {
                    break
                }
            }
        }
    }

    func stop() {
        isMonitoring = false
        monitorTask?.cancel()
        monitorTask = nil
    }

    func testNow(notifications: AppNotifications?) async {
        await checkOnce(notifications: notifications)
    }

    private func checkOnce(notifications: AppNotifications?) async {
        guard !owner.isEmpty && !repo.isEmpty else { return }
        let urlStr = "https://api.github.com/repos/\(owner)/\(repo)/commits?per_page=1"
        guard let url = URL(string: urlStr) else { return }

        var req = URLRequest(url: url)
        if let tk = token, !tk.isEmpty {
            req.setValue("token \(tk)", forHTTPHeaderField: "Authorization")
        }
        req.setValue("application/vnd.github.v3+json", forHTTPHeaderField: "Accept")

        do {
            let (data, resp) = try await URLSession.shared.data(for: req)
            guard let http = resp as? HTTPURLResponse, (200..<300).contains(http.statusCode) else { return }
            guard let arr = try JSONSerialization.jsonObject(with: data) as? [[String: Any]], let first = arr.first else { return }
            if let sha = first["sha"] as? String {
                let key = lastShaKey()
                let known = UserDefaults.standard.string(forKey: key)
                if known == nil {
                    // first run, store and do not notify
                    UserDefaults.standard.set(sha, forKey: key)
                } else if known != sha {
                    // new commit
                    UserDefaults.standard.set(sha, forKey: key)
                    let commitMsg = ((first["commit"] as? [String: Any])? ["message"]) as? String ?? "New commit"
                    await MainActor.run {
                        notifications?.success("New commit in \(owner)/\(repo)", message: commitMsg)
                    }
                }
            }
        } catch {
            await MainActor.run {
                notifications?.error("GitHub monitor error", message: error.localizedDescription)
            }
        }
    }
}
