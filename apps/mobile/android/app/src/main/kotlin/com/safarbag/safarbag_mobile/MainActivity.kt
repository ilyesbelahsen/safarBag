package com.safarbag.safarbag_mobile

import androidx.lifecycle.ViewModel
import androidx.lifecycle.ViewModelProvider
import com.stripe.android.connect.AccountOnboardingController
import com.stripe.android.connect.EmbeddedComponentManager
import com.stripe.android.connect.StripeComponentController.OnDismissListener
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.suspendCancellableCoroutine
import kotlinx.coroutines.withContext
import kotlin.coroutines.resume

class MainActivity : FlutterFragmentActivity() {
    private lateinit var stripeChannel: MethodChannel
    private var accountOnboardingController: AccountOnboardingController? = null
    private val connectViewModel by lazy {
        ViewModelProvider(this)[StripeConnectViewModel::class.java]
    }

    override fun onCreate(savedInstanceState: android.os.Bundle?) {
        super.onCreate(savedInstanceState)
        EmbeddedComponentManager.onActivityCreate(this)
        if (connectViewModel.onboardingInProgress) {
            connectViewModel.embeddedComponentManager?.let(::showAccountOnboarding)
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        stripeChannel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.safarbag/stripe_connect",
        )
        connectViewModel.attachChannel(stripeChannel)
        stripeChannel.setMethodCallHandler { call, result ->
            if (call.method != "startOnboarding") {
                result.notImplemented()
                return@setMethodCallHandler
            }

            val arguments = call.arguments as? Map<*, *>
            val publishableKey = arguments?.get("publishableKey") as? String
            if (publishableKey == null || !publishableKey.startsWith("pk_test_")) {
                result.error(
                    "invalid_stripe_configuration",
                    "A Stripe test publishable key is required.",
                    null,
                )
                return@setMethodCallHandler
            }
            if (accountOnboardingController != null) {
                result.error(
                    "stripe_onboarding_in_progress",
                    "Stripe onboarding is already open.",
                    null,
                )
                return@setMethodCallHandler
            }

            showAccountOnboarding(
                connectViewModel.getOrCreateManager(publishableKey),
            )
            result.success(null)
        }
    }

    private fun showAccountOnboarding(manager: EmbeddedComponentManager) {
        val controller = manager.createAccountOnboardingController(
            activity = this,
            title = "Mode de virement",
        )
        controller.onDismissListener = OnDismissListener {
            connectViewModel.onboardingInProgress = false
            accountOnboardingController = null
            stripeChannel.invokeMethod("onboardingFinished", null)
        }
        accountOnboardingController = controller
        connectViewModel.onboardingInProgress = true
        controller.show()
    }
}

class StripeConnectViewModel : ViewModel() {
    private var stripeChannel: MethodChannel? = null
    private var publishableKey: String? = null
    var embeddedComponentManager: EmbeddedComponentManager? = null
        private set
    var onboardingInProgress = false

    fun attachChannel(channel: MethodChannel) {
        stripeChannel = channel
    }

    fun getOrCreateManager(key: String): EmbeddedComponentManager {
        val current = embeddedComponentManager
        if (current != null && publishableKey == key) return current

        publishableKey = key
        return EmbeddedComponentManager(
            publishableKey = key,
            fetchClientSecret = ::fetchAccountSession,
        ).also { embeddedComponentManager = it }
    }

    private suspend fun fetchAccountSession(): String? =
        withContext(Dispatchers.Main.immediate) {
            suspendCancellableCoroutine { continuation ->
                val channel = stripeChannel
                if (channel == null) {
                    continuation.resume(null)
                    return@suspendCancellableCoroutine
                }
                channel.invokeMethod(
                    "fetchAccountSession",
                    null,
                    object : MethodChannel.Result {
                        override fun success(value: Any?) {
                            if (continuation.isActive) {
                                continuation.resume(value as? String)
                            }
                        }

                        override fun error(
                            code: String,
                            message: String?,
                            details: Any?,
                        ) {
                            if (continuation.isActive) continuation.resume(null)
                        }

                        override fun notImplemented() {
                            if (continuation.isActive) continuation.resume(null)
                        }
                    },
                )
            }
        }
}
