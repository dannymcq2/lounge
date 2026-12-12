//
//  MessagesViewController.swift
//  LoungeMessages
//

import UIKit
import SwiftUI
import Messages
import LoungeGameUI

class MessagesViewController: MSMessagesAppViewController {
    private var hostingController: UIHostingController<RootFlowView>?
    private let model = LocalTableModel()

    override func viewDidLoad() {
        super.viewDidLoad()
        embedFlow(compact: presentationStyle != .expanded)
    }

    override func willBecomeActive(with conversation: MSConversation) {
        embedFlow(compact: presentationStyle != .expanded)
    }

    override func willTransition(to presentationStyle: MSMessagesAppPresentationStyle) {
        embedFlow(compact: presentationStyle != .expanded)
    }

    override func didTransition(to presentationStyle: MSMessagesAppPresentationStyle) {
        embedFlow(compact: presentationStyle != .expanded)
    }

    private func embedFlow(compact: Bool) {
        let root = RootFlowView(compact: compact, model: model) { [weak self] in
            self?.requestPresentationStyle(.expanded)
        }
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
}
