import Flutter
import StripeConnect
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private var stripeChannel: FlutterMethodChannel?
  private var embeddedComponentManager: EmbeddedComponentManager?
  private var accountOnboardingController: AccountOnboardingController?
  private weak var hostViewController: UIViewController?

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    hostViewController = engineBridge.engine.viewController

    let channel = FlutterMethodChannel(
      name: "com.safarbag/stripe_connect",
      binaryMessenger: engineBridge.engine.binaryMessenger
    )
    stripeChannel = channel
    channel.setMethodCallHandler { [weak self] call, result in
      guard call.method == "startOnboarding" else {
        result(FlutterMethodNotImplemented)
        return
      }
      guard
        let arguments = call.arguments as? [String: Any],
        let publishableKey = arguments["publishableKey"] as? String,
        publishableKey.hasPrefix("pk_test_")
      else {
        result(
          FlutterError(
            code: "invalid_stripe_configuration",
            message: "A Stripe test publishable key is required.",
            details: nil
          )
        )
        return
      }
      guard let self, let hostViewController = self.hostViewController else {
        result(
          FlutterError(
            code: "stripe_host_unavailable",
            message: "SafarBag could not open Stripe onboarding.",
            details: nil
          )
        )
        return
      }
      guard self.accountOnboardingController == nil else {
        result(
          FlutterError(
            code: "stripe_onboarding_in_progress",
            message: "Stripe onboarding is already open.",
            details: nil
          )
        )
        return
      }

      STPAPIClient.shared.publishableKey = publishableKey
      let manager = EmbeddedComponentManager(fetchClientSecret: { [weak self] in
        await self?.fetchAccountSession()
      })
      self.embeddedComponentManager = manager

      let controller = manager.createAccountOnboardingController()
      controller.delegate = self
      controller.title = "Mode de virement"
      self.accountOnboardingController = controller
      controller.present(from: hostViewController)
      result(nil)
    }
  }

  private func fetchAccountSession() async -> String? {
    guard let stripeChannel else { return nil }
    return await withCheckedContinuation { continuation in
      stripeChannel.invokeMethod("fetchAccountSession", arguments: nil) {
        value in
        continuation.resume(returning: value as? String)
      }
    }
  }
}

extension AppDelegate: AccountOnboardingControllerDelegate {
  func accountOnboardingDidExit(_ accountOnboarding: AccountOnboardingController) {
    accountOnboardingController = nil
    embeddedComponentManager = nil
    stripeChannel?.invokeMethod("onboardingFinished", arguments: nil)
  }
}
