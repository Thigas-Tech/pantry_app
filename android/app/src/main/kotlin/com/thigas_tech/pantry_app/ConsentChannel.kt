package com.thigas_tech.pantry_app

import android.app.Activity
import com.google.android.ump.ConsentDebugSettings
import com.google.android.ump.ConsentInformation
import com.google.android.ump.ConsentRequestParameters
import com.google.android.ump.FormError
import com.google.android.ump.UserMessagingPlatform
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/**
 * MethodChannel wrapper around Google's User Messaging Platform (UMP) SDK,
 * which ships inside the Google Mobile Ads SDK (user-messaging-platform
 * 4.0.0). We talk to the native SDK directly instead of depending on the
 * abandoned `user_messaging_platform` Flutter plugin (no AGP 8 namespace).
 *
 * Channel: `pantry_app/consent`. Methods:
 * - `requestConsentInfoUpdate` -> String consentStatus
 * - `showConsentFormIfRequired` -> String consentStatus
 * - `getConsentStatus` -> String consentStatus
 * - `canRequestAds` -> bool
 * - `reset` -> null
 */
class ConsentChannel(private val activity: Activity) : MethodChannel.MethodCallHandler {

    companion object {
        const val CHANNEL = "pantry_app/consent"

        fun register(engine: FlutterEngine, activity: Activity) {
            MethodChannel(engine.dartExecutor.binaryMessenger, CHANNEL)
                .setMethodCallHandler(ConsentChannel(activity))
        }
    }

    private fun consentInfo(): ConsentInformation =
        UserMessagingPlatform.getConsentInformation(activity)

    private fun statusName(): String =
        consentInfo().consentStatus.toString().lowercase()

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "requestConsentInfoUpdate" -> requestUpdate(result)
            "showConsentFormIfRequired" -> showFormIfRequired(result)
            "getConsentStatus" -> result.success(statusName())
            "canRequestAds" -> result.success(consentInfo().canRequestAds())
            "reset" -> {
                consentInfo().reset()
                result.success(null)
            }
            else -> result.notImplemented()
        }
    }

    private fun requestUpdate(result: MethodChannel.Result) {
        val params = ConsentRequestParameters.Builder()
            .setConsentDebugSettings(
                ConsentDebugSettings.Builder(activity).build()
            )
            .build()
        consentInfo().requestConsentInfoUpdate(activity, params,
            { result.success(statusName()) },
            { error: FormError ->
                result.error("ump_error", error.message, error.errorCode)
            })
    }

    private fun showFormIfRequired(result: MethodChannel.Result) {
        if (consentInfo().consentStatus == ConsentInformation.ConsentStatus.REQUIRED) {
            UserMessagingPlatform.loadConsentForm(activity,
                { form ->
                    form.show(activity) { formError: FormError? ->
                        if (formError != null) {
                            result.error(
                                "ump_form_error", formError.message, formError.errorCode
                            )
                        } else {
                            result.success(statusName())
                        }
                    }
                },
                { error: FormError ->
                    result.error("ump_load_error", error.message, error.errorCode)
                })
        } else {
            result.success(statusName())
        }
    }
}
