//
//  LoginViewController.swift
//  DemoApp
//
//  Created by yang on 2026/5/14.
//

import UIKit

/// 登录页主视图控制器 —— 纯代码 NSLayoutConstraint 布局。
class LoginViewController: UIViewController {

    // MARK: - UI Components

    private let backButton: UIButton = {
        let button = UIButton(type: .custom)
        let config = UIImage.SymbolConfiguration(pointSize: 18, weight: .semibold)
        button.setImage(UIImage(systemName: "chevron.left", withConfiguration: config), for: .normal)
        button.tintColor = UIColor(hex: 0x0F0F1B)
        button.translatesAutoresizingMaskIntoConstraints = false
        return button
    }()

    private let logoImageView: UIImageView = {
        let imageView = UIImageView()
        imageView.contentMode = .scaleAspectFit
        imageView.translatesAutoresizingMaskIntoConstraints = false
        // Try to load from Assets; fallback to a colored placeholder
        imageView.image = UIImage(named: "BrandLogo")
        if imageView.image == nil {
            imageView.image = UIImage(named: "LaunchImage")
        }
        if imageView.image == nil {
            // Minimal placeholder: a rounded rect in brand color
            let size = CGSize(width: 120, height: 120)
            let renderer = UIGraphicsImageRenderer(size: size)
            imageView.image = renderer.image { context in
                let rect = CGRect(origin: .zero, size: size)
                UIColor(hex: 0xF93838).setFill()
                context.cgContext.fillEllipse(in: rect)
            }
        }
        return imageView
    }()

    private let brandNameLabel: UILabel = {
        let label = UILabel()
        label.text = "国金证券财富服务"
        label.font = UIFont(name: "PingFangSC-Medium", size: 36) ?? .systemFont(ofSize: 36, weight: .medium)
        label.textColor = UIColor(hex: 0x0F0F1B)
        label.textAlignment = .center
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()

    private let quickLoginButton: UIButton = {
        let button = UIButton(type: .system)
        button.setTitle("快捷登录", for: .normal)
        button.titleLabel?.font = UIFont(name: "PingFangSC-Medium", size: 36) ?? .systemFont(ofSize: 36, weight: .medium)
        button.setTitleColor(.white, for: .normal)
        button.backgroundColor = UIColor(hex: 0xF93838)
        button.layer.cornerRadius = 50
        button.clipsToBounds = true
        button.translatesAutoresizingMaskIntoConstraints = false
        return button
    }()

    private let phoneLoginButton: UIButton = {
        let button = UIButton(type: .system)
        button.setTitle("手机号登录", for: .normal)
        button.titleLabel?.font = UIFont(name: "PingFangSC-Medium", size: 36) ?? .systemFont(ofSize: 36, weight: .medium)
        button.setTitleColor(UIColor(hex: 0xCCCCCC), for: .normal)
        button.backgroundColor = .white
        button.layer.cornerRadius = 50
        button.layer.borderWidth = 1
        button.layer.borderColor = UIColor(hex: 0xEEEEEE).cgColor
        button.clipsToBounds = true
        button.translatesAutoresizingMaskIntoConstraints = false
        return button
    }()

    private let agreementCheckboxButton: UIButton = {
        let button = UIButton(type: .system)
        let config = UIImage.SymbolConfiguration(pointSize: 18, weight: .regular)
        button.setImage(UIImage(systemName: "square", withConfiguration: config), for: .normal)
        button.tintColor = UIColor(hex: 0x87878D)
        button.translatesAutoresizingMaskIntoConstraints = false
        return button
    }()

    private lazy var agreementLabel: UILabel = {
        let label = UILabel()
        label.numberOfLines = 0
        label.font = UIFont(name: "PingFangSC-Regular", size: 28) ?? .systemFont(ofSize: 28, weight: .regular)
        label.textColor = UIColor(hex: 0x87878D)
        label.translatesAutoresizingMaskIntoConstraints = false
        label.attributedText = buildAgreementAttributedString()
        return label
    }()

    /// 水平容器，用于 checkbox + 协议文字，整体居中偏左
    private lazy var agreementContainerView: UIStackView = {
        let stack = UIStackView(arrangedSubviews: [agreementCheckboxButton, agreementLabel])
        stack.axis = .horizontal
        stack.alignment = .center
        stack.spacing = 8
        stack.translatesAutoresizingMaskIntoConstraints = false
        return stack
    }()

    // MARK: - State

    private var isAgreementChecked = false

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        MockRouter.shared.registerAll()
        setupView()
        setupLayout()
        setupActions()
        fetchAgreements()
        restoreAgreementState()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        navigationController?.setNavigationBarHidden(true, animated: false)
    }

    // MARK: - Setup

    private func setupView() {
        view.backgroundColor = .white

        // Add subviews
        view.addSubview(backButton)
        view.addSubview(logoImageView)
        view.addSubview(brandNameLabel)
        view.addSubview(quickLoginButton)
        view.addSubview(phoneLoginButton)
        view.addSubview(agreementContainerView)

        // Agreement label tap gesture — empty handler to avoid "looks clickable but does nothing" UX.
        // Actual navigation is out of scope for this task.
        let agreementTap = UITapGestureRecognizer(target: self, action: #selector(agreementLabelTapped))
        agreementLabel.isUserInteractionEnabled = true
        agreementLabel.addGestureRecognizer(agreementTap)
    }

    private func setupLayout() {
        let safeArea = view.safeAreaLayoutGuide

        NSLayoutConstraint.activate([
            // ── Back button ──
            backButton.topAnchor.constraint(equalTo: safeArea.topAnchor, constant: 4),
            backButton.leadingAnchor.constraint(equalTo: safeArea.leadingAnchor, constant: 24),
            backButton.widthAnchor.constraint(equalToConstant: 28),
            backButton.heightAnchor.constraint(equalToConstant: 28),

            // ── Logo ──
            logoImageView.topAnchor.constraint(equalTo: safeArea.topAnchor, constant: 80),
            logoImageView.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            logoImageView.widthAnchor.constraint(equalToConstant: 120),
            logoImageView.heightAnchor.constraint(equalToConstant: 120),

            // ── Brand name ──
            brandNameLabel.topAnchor.constraint(equalTo: logoImageView.bottomAnchor, constant: 16),
            brandNameLabel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 24),
            brandNameLabel.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -24),

            // ── Quick login button ──
            quickLoginButton.topAnchor.constraint(equalTo: brandNameLabel.bottomAnchor, constant: 80),
            quickLoginButton.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 24),
            quickLoginButton.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -24),
            quickLoginButton.heightAnchor.constraint(equalToConstant: 100),

            // ── Phone login button ──
            phoneLoginButton.topAnchor.constraint(equalTo: quickLoginButton.bottomAnchor, constant: 24),
            phoneLoginButton.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 24),
            phoneLoginButton.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -24),
            phoneLoginButton.heightAnchor.constraint(equalToConstant: 100),

            // ── Agreement container ──
            agreementContainerView.bottomAnchor.constraint(equalTo: safeArea.bottomAnchor, constant: -20),
            agreementContainerView.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 24),
            agreementContainerView.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -24),
        ])

        // Checkbox fixed size
        NSLayoutConstraint.activate([
            agreementCheckboxButton.widthAnchor.constraint(equalToConstant: 28),
            agreementCheckboxButton.heightAnchor.constraint(equalToConstant: 28),
        ])
    }

    private func setupActions() {
        // Back button
        backButton.addTarget(self, action: #selector(backButtonTapped), for: .touchUpInside)

        // Quick login button
        quickLoginButton.addTarget(self, action: #selector(quickLoginTapped), for: .touchUpInside)

        // Phone login button
        phoneLoginButton.addTarget(self, action: #selector(phoneLoginTapped), for: .touchUpInside)

        // Agreement checkbox toggle
        agreementCheckboxButton.addTarget(self, action: #selector(agreementCheckboxTapped), for: .touchUpInside)
    }

    // MARK: - Actions

    @objc private func backButtonTapped() {
        print("[LoginViewController] back button tapped")
        navigationController?.popViewController(animated: true)
    }

    @objc private func quickLoginTapped() {
        if !isAgreementChecked {
            Toast.show("请先同意用户协议和隐私协议")
            return
        }

        // Disable button during request to prevent double-tap
        quickLoginButton.isEnabled = false

        guard let url = URL(string: "https://mock.example.com/api/auth/quick-login") else { return }
        var request = URLRequest(url: url)
        request.httpMethod = "POST"

        let task = URLSession.shared.dataTask(with: request) { [weak self] data, response, error in
            defer {
                DispatchQueue.main.async {
                    self?.quickLoginButton.isEnabled = true
                }
            }

            if let error = error {
                DispatchQueue.main.async {
                    Toast.show("网络请求失败: \(error.localizedDescription)")
                }
                return
            }

            guard let data = data else {
                DispatchQueue.main.async {
                    Toast.show("响应数据为空")
                }
                return
            }

            do {
                let decoder = JSONDecoder()
                let response = try decoder.decode(LoginResponse<LoginData>.self, from: data)

                DispatchQueue.main.async {
                    switch response.code {
                    case 0:
                        if let token = response.data?.token {
                            UserDefaults.standard.loginToken = token
                            UserDefaults.standard.loginRefreshToken = response.data?.refreshToken
                            if let expiresIn = response.data?.expiresIn {
                                UserDefaults.standard.loginTokenExpiry = Date().addingTimeInterval(Double(expiresIn))
                            }
                            print("[LoginViewController] quick login success, token saved")
                            Toast.show("登录成功")
                        } else {
                            Toast.show("登录成功，但未获取到 token")
                        }
                    case 4006:
                        print("[LoginViewController] quick login returned 4006 — device unbound, push to phone login")
                        let phoneVC = PhoneLoginViewController()
                        self?.navigationController?.pushViewController(phoneVC, animated: true)
                    default:
                        Toast.show(response.message)
                    }
                }
            } catch {
                DispatchQueue.main.async {
                    Toast.show("响应解析失败")
                }
            }
        }
        task.resume()
    }

    @objc private func phoneLoginTapped() {
        if !isAgreementChecked {
            Toast.show("请先同意用户协议和隐私协议")
            return
        }
        let phoneVC = PhoneLoginViewController()
        navigationController?.pushViewController(phoneVC, animated: true)
    }

    @objc private func agreementCheckboxTapped() {
        isAgreementChecked.toggle()
        let imageName = isAgreementChecked ? "checkmark.square" : "square"
        let config = UIImage.SymbolConfiguration(pointSize: 18, weight: .regular)
        agreementCheckboxButton.setImage(UIImage(systemName: imageName, withConfiguration: config), for: .normal)
        agreementCheckboxButton.tintColor = isAgreementChecked ? UIColor(hex: 0xF93838) : UIColor(hex: 0x87878D)
        print("[LoginViewController] agreement checkbox: \(isAgreementChecked ? "checked" : "unchecked")")
        UserDefaults.standard.agreedToProtocols = isAgreementChecked
    }

    /// Empty tap handler for agreement links — avoids UX issue of "looks clickable but does nothing."
    /// Actual navigation to agreement pages is out of scope for this task.
    @objc private func agreementLabelTapped() {
        print("[LoginViewController] agreement label tapped — navigation out of scope")
    }

    // MARK: - Network

    /// Restore checkbox state from UserDefaults (survives app restarts).
    private func restoreAgreementState() {
        isAgreementChecked = UserDefaults.standard.agreedToProtocols
        let imageName = isAgreementChecked ? "checkmark.square" : "square"
        let config = UIImage.SymbolConfiguration(pointSize: 18, weight: .regular)
        agreementCheckboxButton.setImage(UIImage(systemName: imageName, withConfiguration: config), for: .normal)
        agreementCheckboxButton.tintColor = isAgreementChecked ? UIColor(hex: 0xF93838) : UIColor(hex: 0x87878D)
    }

    /// Fetch agreement metadata from the mock server.
    private func fetchAgreements() {
        guard let url = URL(string: "https://mock.example.com/api/user/agreements") else { return }

        let task = URLSession.shared.dataTask(with: url) { [weak self] data, response, error in
            guard let self = self else { return }

            if let error = error {
                print("[LoginViewController] fetchAgreements error: \(error.localizedDescription)")
                return
            }

            guard let data = data else { return }

            do {
                let decoder = JSONDecoder()
                let result = try decoder.decode(LoginResponse<AgreementData>.self, from: data)
                if let agreements = result.data {
                    print("[LoginViewController] agreements fetched: user=\(agreements.userAgreement?.title ?? "nil"), privacy=\(agreements.privacyPolicy?.title ?? "nil")")
                }
            } catch {
                print("[LoginViewController] agreements decode error: \(error)")
            }
        }
        task.resume()
    }

    // MARK: - Helpers

    /// Build attributed string with blue links for agreement names.
    private func buildAgreementAttributedString() -> NSMutableAttributedString {
        let fullText = "已阅读并同意《用户服务协议》和《隐私政策》"
        let attributes: [NSAttributedString.Key: Any] = [
            .font: UIFont(name: "PingFangSC-Regular", size: 28) ?? .systemFont(ofSize: 28, weight: .regular),
            .foregroundColor: UIColor(hex: 0x87878D),
        ]
        let attributed = NSMutableAttributedString(string: fullText, attributes: attributes)

        let linkColor = UIColor(hex: 0x2B73FF)

        // 《用户服务协议》 range
        if let range = fullText.range(of: "《用户服务协议》") {
            let nsRange = NSRange(range, in: fullText)
            attributed.addAttribute(.foregroundColor, value: linkColor, range: nsRange)
            attributed.addAttribute(.underlineStyle, value: NSUnderlineStyle.single.rawValue, range: nsRange)
        }

        // 《隐私政策》 range
        if let range = fullText.range(of: "《隐私政策》") {
            let nsRange = NSRange(range, in: fullText)
            attributed.addAttribute(.foregroundColor, value: linkColor, range: nsRange)
            attributed.addAttribute(.underlineStyle, value: NSUnderlineStyle.single.rawValue, range: nsRange)
        }

        return attributed
    }
}

// MARK: - UIColor Hex Extension

private extension UIColor {
    convenience init(hex: UInt32) {
        let r = CGFloat((hex >> 16) & 0xFF) / 255.0
        let g = CGFloat((hex >> 8) & 0xFF) / 255.0
        let b = CGFloat(hex & 0xFF) / 255.0
        self.init(red: r, green: g, blue: b, alpha: 1.0)
    }
}
