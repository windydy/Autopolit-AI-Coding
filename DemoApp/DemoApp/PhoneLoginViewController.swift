//
//  PhoneLoginViewController.swift
//  DemoApp
//
//  Created by yang on 2026/5/16.
//

import UIKit

/// 手机号登录页 —— 纯代码 NSLayoutConstraint 布局。
/// 支持手机号输入过滤、验证码发送（60s 倒计时）、SMS 登录。
final class PhoneLoginViewController: UIViewController {

    // MARK: - UI Components

    private let phoneTextField: UITextField = {
        let tf = UITextField()
        tf.placeholder = "请输入手机号"
        tf.font = UIFont(name: "PingFangSC-Regular", size: 36) ?? .systemFont(ofSize: 36, weight: .regular)
        tf.textColor = UIColor(hex: 0x0F0F1B)
        tf.keyboardType = .phonePad
        tf.borderStyle = .none
        tf.translatesAutoresizingMaskIntoConstraints = false
        tf.clearButtonMode = .whileEditing
        return tf
    }()

    private let phoneSeparator: UIView = {
        let v = UIView()
        v.backgroundColor = UIColor(hex: 0xEEEEEE)
        v.translatesAutoresizingMaskIntoConstraints = false
        return v
    }()

    private let codeTextField: UITextField = {
        let tf = UITextField()
        tf.placeholder = "请输入验证码"
        tf.font = UIFont(name: "PingFangSC-Regular", size: 36) ?? .systemFont(ofSize: 36, weight: .regular)
        tf.textColor = UIColor(hex: 0x0F0F1B)
        tf.keyboardType = .numberPad
        tf.borderStyle = .none
        tf.translatesAutoresizingMaskIntoConstraints = false
        tf.clearButtonMode = .whileEditing
        return tf
    }()

    private let codeSeparator: UIView = {
        let v = UIView()
        v.backgroundColor = UIColor(hex: 0xEEEEEE)
        v.translatesAutoresizingMaskIntoConstraints = false
        return v
    }()

    private let sendCodeButton: UIButton = {
        let button = UIButton(type: .system)
        button.setTitle("获取验证码", for: .normal)
        button.titleLabel?.font = UIFont(name: "PingFangSC-Medium", size: 28) ?? .systemFont(ofSize: 28, weight: .medium)
        button.setTitleColor(.white, for: .normal)
        button.backgroundColor = UIColor(hex: 0x2B73FF)
        button.layer.cornerRadius = 8
        button.clipsToBounds = true
        button.translatesAutoresizingMaskIntoConstraints = false
        return button
    }()

    private let loginButton: UIButton = {
        let button = UIButton(type: .system)
        button.setTitle("登录", for: .normal)
        button.titleLabel?.font = UIFont(name: "PingFangSC-Medium", size: 36) ?? .systemFont(ofSize: 36, weight: .medium)
        button.setTitleColor(.white, for: .normal)
        button.backgroundColor = UIColor(hex: 0xF93838)
        button.layer.cornerRadius = 50
        button.clipsToBounds = true
        button.translatesAutoresizingMaskIntoConstraints = false
        return button
    }()

    // MARK: - State

    private var countdownTimer: Timer?
    private var countdownSeconds = 0
    private var isSendingCode = false
    private var isLoggingIn = false

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        setupView()
        setupLayout()
        setupActions()
        updateLoginButtonState()
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        navigationController?.setNavigationBarHidden(false, animated: false)
        navigationItem.title = "手机号登录/注册"
        // Dismiss any previous navigation bar customization
        navigationController?.navigationBar.tintColor = UIColor(hex: 0x0F0F1B)
    }

    deinit {
        countdownTimer?.invalidate()
        countdownTimer = nil
    }

    // MARK: - Setup

    private func setupView() {
        view.backgroundColor = .white

        phoneTextField.delegate = self
        codeTextField.delegate = self

        view.addSubview(phoneTextField)
        view.addSubview(phoneSeparator)
        view.addSubview(codeTextField)
        view.addSubview(codeSeparator)
        view.addSubview(sendCodeButton)
        view.addSubview(loginButton)

        // Dismiss keyboard on background tap
        let tapGesture = UITapGestureRecognizer(target: self, action: #selector(dismissKeyboard))
        tapGesture.cancelsTouchesInView = false
        view.addGestureRecognizer(tapGesture)
    }

    private func setupLayout() {
        let safeArea = view.safeAreaLayoutGuide

        // Phone input container — we'll position phone text + separator
        let phoneInputHeight: CGFloat = 60
        let codeInputHeight: CGFloat = 60

        NSLayoutConstraint.activate([
            // ── Phone text field ──
            phoneTextField.topAnchor.constraint(equalTo: safeArea.topAnchor, constant: 40),
            phoneTextField.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 24),
            phoneTextField.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -24),
            phoneTextField.heightAnchor.constraint(equalToConstant: phoneInputHeight),

            // ── Phone separator (1px at bottom of phone field) ──
            phoneSeparator.topAnchor.constraint(equalTo: phoneTextField.bottomAnchor),
            phoneSeparator.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 24),
            phoneSeparator.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -24),
            phoneSeparator.heightAnchor.constraint(equalToConstant: 1),

            // ── Code text field ──
            codeTextField.topAnchor.constraint(equalTo: phoneSeparator.bottomAnchor, constant: 24),
            codeTextField.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 24),
            codeTextField.trailingAnchor.constraint(equalTo: sendCodeButton.leadingAnchor, constant: -12),
            codeTextField.heightAnchor.constraint(equalToConstant: codeInputHeight),

            // ── Code separator ──
            codeSeparator.topAnchor.constraint(equalTo: codeTextField.bottomAnchor),
            codeSeparator.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 24),
            codeSeparator.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -24),
            codeSeparator.heightAnchor.constraint(equalToConstant: 1),

            // ── Send code button ──
            sendCodeButton.centerYAnchor.constraint(equalTo: codeTextField.centerYAnchor),
            sendCodeButton.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -24),
            sendCodeButton.widthAnchor.constraint(equalToConstant: 180),
            sendCodeButton.heightAnchor.constraint(equalToConstant: 60),

            // ── Login button ──
            loginButton.topAnchor.constraint(equalTo: codeSeparator.bottomAnchor, constant: 80),
            loginButton.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 24),
            loginButton.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -24),
            loginButton.heightAnchor.constraint(equalToConstant: 100),
        ])
    }

    private func setupActions() {
        sendCodeButton.addTarget(self, action: #selector(sendCodeButtonTapped), for: .touchUpInside)
        loginButton.addTarget(self, action: #selector(loginButtonTapped), for: .touchUpInside)
    }

    // MARK: - Actions

    @objc private func dismissKeyboard() {
        view.endEditing(true)
    }

    @objc private func sendCodeButtonTapped() {
        guard !isSendingCode else { return }

        let phone = phoneTextField.text ?? ""
        if phone.isEmpty || phone.count < 11 {
            Toast.show("请输入正确的手机号")
            return
        }

        isSendingCode = true
        sendCodeButton.isEnabled = false

        guard let url = URL(string: "https://mock.example.com/api/auth/send-sms") else { return }
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try? JSONSerialization.data(withJSONObject: ["phone": phone])

        let task = URLSession.shared.dataTask(with: request) { [weak self] data, response, error in
            defer {
                DispatchQueue.main.async {
                    self?.isSendingCode = false
                }
            }

            if let error = error {
                DispatchQueue.main.async {
                    Toast.show("网络请求失败: \(error.localizedDescription)")
                    self?.sendCodeButton.isEnabled = true
                }
                return
            }

            guard let data = data else {
                DispatchQueue.main.async {
                    Toast.show("响应数据为空")
                    self?.sendCodeButton.isEnabled = true
                }
                return
            }

            do {
                let decoder = JSONDecoder()
                let response = try decoder.decode(LoginResponse<SmsSendData>.self, from: data)

                DispatchQueue.main.async {
                    switch response.code {
                    case 0:
                        self?.startCountdown(seconds: 60)
                    default:
                        Toast.show(response.message)
                        self?.sendCodeButton.isEnabled = true
                    }
                }
            } catch {
                DispatchQueue.main.async {
                    Toast.show("响应解析失败")
                    self?.sendCodeButton.isEnabled = true
                }
            }
        }
        task.resume()
    }

    @objc private func loginButtonTapped() {
        guard !isLoggingIn else { return }

        // Check protocol agreement
        guard UserDefaults.standard.agreedToProtocols else {
            Toast.show("请先阅读并同意《用户协议》和《隐私政策》")
            return
        }

        let phone = phoneTextField.text ?? ""
        let code = codeTextField.text ?? ""

        if phone.count != 11 {
            Toast.show("请输入正确的手机号")
            return
        }
        if code.count != 6 {
            Toast.show("请输入6位验证码")
            return
        }

        isLoggingIn = true
        loginButton.isEnabled = false

        guard let url = URL(string: "https://mock.example.com/api/auth/sms-login") else { return }
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        let body: [String: Any] = ["phone": phone, "smsCode": code, "agreeProtocols": true]
        request.httpBody = try? JSONSerialization.data(withJSONObject: body)

        let task = URLSession.shared.dataTask(with: request) { [weak self] data, response, error in
            defer {
                DispatchQueue.main.async {
                    self?.isLoggingIn = false
                    self?.loginButton.isEnabled = true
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
                            print("[PhoneLoginViewController] login success, token saved")
                            Toast.show("登录成功")
                            self?.navigationController?.popViewController(animated: true)
                        } else {
                            Toast.show("登录成功，但未获取到 token")
                        }
                    case 4003:
                        Toast.show("验证码错误，请重新输入")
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

    // MARK: - Countdown

    private func startCountdown(seconds: Int) {
        countdownSeconds = seconds
        sendCodeButton.isEnabled = false
        sendCodeButton.backgroundColor = UIColor(hex: 0xEEEEEE)
        sendCodeButton.setTitleColor(UIColor(hex: 0x87878D), for: .normal)
        updateCountdownButtonTitle()

        countdownTimer?.invalidate()
        countdownTimer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            guard let self = self else { return }
            self.countdownSeconds -= 1
            if self.countdownSeconds <= 0 {
                self.stopCountdown()
            } else {
                self.updateCountdownButtonTitle()
            }
        }
    }

    private func stopCountdown() {
        countdownTimer?.invalidate()
        countdownTimer = nil
        countdownSeconds = 0
        sendCodeButton.isEnabled = true
        sendCodeButton.backgroundColor = UIColor(hex: 0x2B73FF)
        sendCodeButton.setTitleColor(.white, for: .normal)
        sendCodeButton.setTitle("获取验证码", for: .normal)
    }

    private func updateCountdownButtonTitle() {
        if countdownSeconds > 0 {
            sendCodeButton.setTitle("重新发送(\(countdownSeconds)s)", for: .normal)
        }
    }

    // MARK: - Login Button State

    private func updateLoginButtonState() {
        let phone = phoneTextField.text ?? ""
        let code = codeTextField.text ?? ""
        loginButton.isEnabled = phone.count == 11 && code.count == 6
        loginButton.backgroundColor = loginButton.isEnabled ? UIColor(hex: 0xF93838) : UIColor(hex: 0xEEEEEE)
    }
}

// MARK: - UITextFieldDelegate

extension PhoneLoginViewController: UITextFieldDelegate {

    func textField(_ textField: UITextField, shouldChangeCharactersIn range: NSRange, replacementString string: String) -> Bool {
        // Only allow digits
        let allowedCharacters = CharacterSet.decimalDigits
        guard string.rangeOfCharacter(from: allowedCharacters.inverted) == nil || string.isEmpty else {
            return false
        }

        if textField == phoneTextField {
            let currentText = phoneTextField.text ?? ""
            let newText = (currentText as NSString).replacingCharacters(in: range, with: string)
            // Truncate at 11 digits
            if newText.count > 11 {
                return false
            }
            // Update and check login state
            DispatchQueue.main.async { [weak self] in
                self?.updateLoginButtonState()
            }
        } else if textField == codeTextField {
            let currentText = codeTextField.text ?? ""
            let newText = (currentText as NSString).replacingCharacters(in: range, with: string)
            // Truncate at 6 digits
            if newText.count > 6 {
                return false
            }
            // Update and check login state
            DispatchQueue.main.async { [weak self] in
                self?.updateLoginButtonState()
            }
        }

        return true
    }

    /// Add a "Done" button to the keyboard input accessory view.
    func textFieldShouldBeginEditing(_ textField: UITextField) -> Bool {
        let toolbar = UIToolbar(frame: CGRect(x: 0, y: 0, width: view.frame.width, height: 44))
        let flexibleSpace = UIBarButtonItem(barButtonSystemItem: .flexibleSpace, target: nil, action: nil)
        let doneButton = UIBarButtonItem(title: "Done", style: .done, target: self, action: #selector(dismissKeyboard))
        toolbar.setItems([flexibleSpace, doneButton], animated: false)
        textField.inputAccessoryView = toolbar
        return true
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
