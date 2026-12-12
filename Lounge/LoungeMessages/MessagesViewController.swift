//
//  MessagesViewController.swift
//  LoungeMessages
//

import UIKit
import SwiftUI
import Messages
import LoungeCore
import LoungeClient

/// Sends and opens an invite bubble. The URL carries only a session id and invite token.
class MessagesViewController: MSMessagesAppViewController {
    private var hostingController: UIHostingController<MessagesInviteView>?
    private var invite: InviteLink?
    private var status: String?
    private var isSending = false

    override func viewDidLoad() {
        super.viewDidLoad()
        embed()
    }

    override func willBecomeActive(with conversation: MSConversation) {
        invite = Self.link(from: conversation.selectedMessage)
        embed()
    }

    override func didSelect(_ message: MSMessage, conversation: MSConversation) {
        invite = Self.link(from: message)
        embed()
    }

    private static func link(from message: MSMessage?) -> InviteLink? {
        guard let url = message?.url else { return nil }
        return InvitePayload.parse(url)
    }

    private func embed() {
        let root = MessagesInviteView(
            invite: invite,
            status: status,
            isSending: isSending,
            onHost: { [weak self] in self?.hostAndSend() },
            onOpen: { [weak self] in self?.openInApp() }
        )
        if let hostingController {
            hostingController.rootView = root
            return
        }
        let host = UIHostingController(rootView: root)
        addChild(host)
        host.view.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(host.view)
        NSLayoutConstraint.activate([
            host.view.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            host.view.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            host.view.topAnchor.constraint(equalTo: view.topAnchor),
            host.view.bottomAnchor.constraint(equalTo: view.bottomAnchor),
        ])
        host.didMove(toParent: self)
        hostingController = host
    }

    private func hostAndSend() {
        guard !isSending else { return }
        isSending = true
        status = nil
        embed()
        let store = SharedTableStore()
        let baseString = store.serverBaseURL
        var name = store.displayName
        if name.isEmpty {
            name = DefaultDisplayNames.random()
            store.displayName = name
        }
        Task {
            do {
                guard let base = LoungeServerURL.httpBase(from: baseString) else {
                    throw LoungeHTTPError(status: 0, message: "The server address isn’t valid.")
                }
                let created = try await LiveInvite.create(serverBaseURL: base, displayName: name)
                store.lastSessionId = created.sessionId.rawValue
                await MainActor.run {
                    self.insertInvite(created)
                }
            } catch let error as LoungeHTTPError {
                await MainActor.run {
                    self.isSending = false
                    self.status = error.message
                    self.embed()
                }
            } catch is KeychainIdentityError {
                await MainActor.run {
                    self.isSending = false
                    self.status = "Couldn’t save this device’s identity."
                    self.embed()
                }
            } catch {
                await MainActor.run {
                    self.isSending = false
                    self.status = "Couldn’t start a table."
                    self.embed()
                }
            }
        }
    }

    private func insertInvite(_ created: CreateSessionResponse) {
        guard let conversation = activeConversation else {
            isSending = false
            status = "Open a conversation to send an invite."
            embed()
            return
        }
        let url = InvitePayload.joinURL(sessionId: created.sessionId, inviteToken: created.inviteToken)
        let message = MSMessage()
        message.url = url
        let layout = MSMessageTemplateLayout()
        layout.caption = "Join a table"
        layout.subcaption = "Opens Lounge"
        message.layout = layout
        conversation.insert(message) { [weak self] error in
            DispatchQueue.main.async {
                guard let self else { return }
                self.isSending = false
                if let error {
                    self.status = error.localizedDescription
                    self.embed()
                    return
                }
                self.status = "Invite sent."
                self.embed()
                let open = InvitePayload.memberURL(sessionId: created.sessionId)
                self.extensionContext?.open(open, completionHandler: nil)
            }
        }
    }

    private func openInApp() {
        guard let invite else { return }
        let url: URL
        if let token = invite.inviteToken {
            url = InvitePayload.joinURL(sessionId: invite.sessionId, inviteToken: token)
        } else {
            url = InvitePayload.memberURL(sessionId: invite.sessionId)
        }
        extensionContext?.open(url, completionHandler: nil)
    }
}

private struct MessagesInviteView: View {
    var invite: InviteLink?
    var status: String?
    var isSending: Bool
    var onHost: () -> Void
    var onOpen: () -> Void

    var body: some View {
        VStack(spacing: 12) {
            Text("Lounge")
                .font(.headline)
            if invite != nil {
                Button("Open in Lounge", action: onOpen)
                    .buttonStyle(.borderedProminent)
            }
            Button(action: onHost) {
                if isSending {
                    ProgressView()
                } else {
                    Text("Host and send invite")
                }
            }
            .buttonStyle(.bordered)
            .disabled(isSending)
            if let status {
                Text(status)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
