import ManagedSettings
import ManagedSettingsUI
import UIKit

class ShieldConfigurationProvider: ShieldConfigurationDataSource {

    override func configuration(shielding application: Application) -> ShieldConfiguration {
        makeConfig()
    }

    override func configuration(shielding application: Application, in category: ActivityCategory) -> ShieldConfiguration {
        makeConfig()
    }

    override func configuration(shielding webDomain: WebDomain) -> ShieldConfiguration {
        makeConfig()
    }

    override func configuration(shielding webDomain: WebDomain, in category: ActivityCategory) -> ShieldConfiguration {
        makeConfig()
    }

    private func makeConfig() -> ShieldConfiguration {
        let title = ShieldConfiguration.Label(
            text: "App Blocked",
            color: .white
        )
        let subtitle = ShieldConfiguration.Label(
            text: "This app is currently blocked.",
            color: UIColor.white.withAlphaComponent(0.7)
        )

        return ShieldConfiguration(
            backgroundBlurStyle: .systemUltraThinMaterialDark,
            backgroundColor: UIColor(red: 0.1, green: 0.1, blue: 0.15, alpha: 1.0),
            icon: UIImage(systemName: "hand.raised.fill"),
            title: title,
            subtitle: subtitle
        )
    }
}
