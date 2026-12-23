package com.rodzza.stardew_notes

import android.content.Context
import org.json.JSONArray
import org.json.JSONException
import org.json.JSONObject

/** O que o assistente guarda no aparelho para funcionar com o app fechado. Mesmas chaves da versão anterior. */
class AssistantPrefs(context: Context) {
    private val prefs = context.getSharedPreferences("valley_overlay", Context.MODE_PRIVATE)

    /** Dias já calculados pelo app: [{title, lines: [...]}, ...]. O primeiro é o dia marcado no app. */
    val days: List<JSONObject>
        get() = try {
            val list = JSONArray(prefs.getString("days", null) ?: "[]")
            (0 until list.length()).mapNotNull(list::optJSONObject)
        } catch (_: JSONException) {
            emptyList()
        }

    /** Quantos dias a pessoa avançou com "Dormi" desde o último envio do app. */
    val index: Int get() = prefs.getInt("dayIndex", 0)

    /** Quando o dia foi confirmado pela última vez, em milissegundos. */
    val confirmedAt: Long get() = prefs.getLong("confirmedAt", 0)

    val x: Int? get() = if (prefs.contains("x")) prefs.getInt("x", 0) else null
    val y: Int? get() = if (prefs.contains("y")) prefs.getInt("y", 0) else null

    /** Troca os dias e zera o avanço. */
    fun replaceDays(json: String) {
        prefs.edit().putString("days", json).apply()
        confirm(0)
    }

    fun confirm(index: Int) =
        prefs.edit().putInt("dayIndex", index).putLong("confirmedAt", System.currentTimeMillis()).apply()

    fun savePosition(x: Int, y: Int) = prefs.edit().putInt("x", x).putInt("y", y).apply()
}
