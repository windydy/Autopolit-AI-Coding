//
//  Toast.swift
//  DemoApp
//
//  Created by yang on 2026/5/14.
//

import UIKit

enum Toast {

    /// Show a toast message on the key window. Fades out after 2 seconds.
    static func show(_ message: String) {
        guard let window = UIApplication.shared.connectedScenes
            .compactMap({ $0 as? UIWindowScene })
            .first?.windows
            .first(where: { $0.isKeyWindow }) else {
                print("Toast: no key window available, dropping: \(message)")
                return
            }

        // Dismiss any existing toast
        window.viewWithTag(99999)?.removeFromSuperview()

        let containerView = UIView()
        containerView.tag = 99999
        containerView.backgroundColor = UIColor.black.withAlphaComponent(0.75)
        containerView.layer.cornerRadius = 8
        containerView.alpha = 0
        containerView.translatesAutoresizingMaskIntoConstraints = false

        let label = UILabel()
        label.text = message
        label.textColor = .white
        label.font = UIFont.systemFont(ofSize: 16)
        label.textAlignment = .center
        label.numberOfLines = 0
        label.translatesAutoresizingMaskIntoConstraints = false
        containerView.addSubview(label)

        window.addSubview(containerView)

        NSLayoutConstraint.activate([
            label.topAnchor.constraint(equalTo: containerView.topAnchor, constant: 12),
            label.leadingAnchor.constraint(equalTo: containerView.leadingAnchor, constant: 16),
            label.trailingAnchor.constraint(equalTo: containerView.trailingAnchor, constant: -16),
            label.bottomAnchor.constraint(equalTo: containerView.bottomAnchor, constant: -12),
            containerView.centerXAnchor.constraint(equalTo: window.centerXAnchor),
            containerView.centerYAnchor.constraint(equalTo: window.centerYAnchor),
            containerView.leadingAnchor.constraint(greaterThanOrEqualTo: window.leadingAnchor, constant: 40),
            containerView.trailingAnchor.constraint(lessThanOrEqualTo: window.trailingAnchor, constant: -40)
        ])

        // Fade in
        UIView.animate(withDuration: 0.2) {
            containerView.alpha = 1
        }

        // Fade out and remove after 2s
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
            UIView.animate(withDuration: 0.3, animations: {
                containerView.alpha = 0
            }, completion: { _ in
                containerView.removeFromSuperview()
            })
        }
    }
}
