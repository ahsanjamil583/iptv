import UIKit
import AVKit

class AirPlayDialogViewController: UIViewController {

    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
    }

    private func setupUI() {
        // Dim background with dark gray color instead of pure black
        view.backgroundColor = UIColor(white: 0.1, alpha: 0.8)

        // Container view with dark gray shade
        let container = UIView()
        container.backgroundColor = UIColor(white: 0.15, alpha: 1.0)
        container.layer.cornerRadius = 12
        container.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(container)

        NSLayoutConstraint.activate([
            container.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            container.centerYAnchor.constraint(equalTo: view.centerYAnchor),
            container.widthAnchor.constraint(equalToConstant: 300),
            container.heightAnchor.constraint(equalToConstant: 180)
        ])

        // Explanatory label
        let label = UILabel()
        label.text = "Tap the AirPlay icon below to stream your video to supported devices."
        label.textColor = .white
        label.textAlignment = .center
        label.numberOfLines = 0
        label.font = UIFont.systemFont(ofSize: 16)
        label.translatesAutoresizingMaskIntoConstraints = false
        container.addSubview(label)

        NSLayoutConstraint.activate([
            label.topAnchor.constraint(equalTo: container.topAnchor, constant: 20),
            label.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: 16),
            label.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -16)
        ])

        // AirPlay button with padding from the label
        let routePicker = AVRoutePickerView()
        routePicker.activeTintColor = .systemBlue
        routePicker.tintColor = .lightGray
        routePicker.translatesAutoresizingMaskIntoConstraints = false
        container.addSubview(routePicker)

        NSLayoutConstraint.activate([
            routePicker.centerXAnchor.constraint(equalTo: container.centerXAnchor),
            routePicker.topAnchor.constraint(equalTo: label.bottomAnchor, constant: 20), // Added top padding
            routePicker.widthAnchor.constraint(equalToConstant: 50),
            routePicker.heightAnchor.constraint(equalToConstant: 50)
        ])

        // Close button at bottom-right corner with red color
        let closeButton = UIButton(type: .system)
        closeButton.setTitle("Close", for: .normal)
        closeButton.setTitleColor(.systemRed, for: .normal) // Set to red
        closeButton.addTarget(self, action: #selector(dismissDialog), for: .touchUpInside)
        closeButton.translatesAutoresizingMaskIntoConstraints = false
        container.addSubview(closeButton)

        NSLayoutConstraint.activate([
            closeButton.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -16),
            closeButton.bottomAnchor.constraint(equalTo: container.bottomAnchor, constant: -16)
        ])
    }

    @objc private func dismissDialog() {
        AirPlayStatusBridge.shared.publishCurrentStatus()
        self.dismiss(animated: true, completion: nil)
    }
}
