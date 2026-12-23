package com.rodzza.stardew_notes

import android.content.Context
import android.content.Intent
import android.net.Uri
import android.provider.Settings
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/**
 * Ponte entre o app (Dart) e o assistente flutuante.
 * O app calcula o texto; aqui só guardamos e mandamos o serviço desenhar.
 */
class AssistantChannel(private val context: Context) : MethodChannel.MethodCallHandler {
    private val prefs = AssistantPrefs(context)

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        try {
            when (call.method) {
                "status" -> result.success(
                    mapOf(
                        "granted" to Settings.canDrawOverlays(context),
                        "running" to AssistantService.running,
                        "steps" to prefs.index,
                    ),
                )
                "requestPermission" -> {
                    context.startActivity(
                        Intent(Settings.ACTION_MANAGE_OVERLAY_PERMISSION, Uri.parse("package:${context.packageName}"))
                            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK),
                    )
                    result.success(null)
                }
                "showDays" -> {
                    if (!Settings.canDrawOverlays(context)) {
                        result.error("PERMISSION_DENIED", null, null)
                        return
                    }
                    prefs.replaceDays(call.arguments as String)
                    AssistantService.show(context)
                    result.success(null)
                }
                "hide" -> {
                    AssistantService.stop(context)
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        } catch (e: RuntimeException) {
            // O Android pode recusar a tela de permissão ou o início do serviço.
            result.error("FAILED", e.message, null)
        }
    }
}
