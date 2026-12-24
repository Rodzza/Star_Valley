package com.rodzza.stardew_notes

import android.annotation.SuppressLint
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.graphics.Color
import android.graphics.PixelFormat
import android.graphics.Rect
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.os.Build
import android.os.IBinder
import android.provider.Settings
import android.util.DisplayMetrics
import android.util.TypedValue
import android.view.Gravity
import android.view.HapticFeedbackConstants
import android.view.MotionEvent
import android.view.View
import android.view.ViewConfiguration
import android.view.ViewGroup.LayoutParams.WRAP_CONTENT
import android.view.WindowManager
import android.widget.ImageView
import android.widget.LinearLayout
import android.widget.ScrollView
import android.widget.TextView
import kotlin.math.abs
import kotlin.math.hypot
import kotlin.math.max
import kotlin.math.min
import kotlin.math.roundToInt

/**
 * Botão flutuante translúcido e arrastável. Tocar nele abre ou fecha o painel com as dicas do dia.
 * Só desenha texto que o app já calculou; não lê o jogo nem a tela.
 */
class AssistantService : Service() {
    companion object {
        private const val CHANNEL_ID = "valley_overlay"
        private const val NOTIFICATION_ID = 4711

        /** Depois desta pausa sem confirmar o dia, o painel pergunta "Ainda é ...?". */
        private const val CONFIRM_AFTER_MS = 30L * 60 * 1000

        private const val BUBBLE = 48f
        private const val PANEL_WIDTH = 270f
        private const val PANEL_GAP = 6f
        private const val TARGET = 64f
        private const val TARGET_BOTTOM = 48f
        private const val IDLE_ALPHA = 0.75f

        private const val PURPLE = 0xFF6B4BB3.toInt()
        private const val GREEN = 0xFF1F7A4D.toInt()
        private const val GRAY = 0xFF3A4652.toInt()

        /** Continua verdadeiro com o botão escondido no "✕": ele volta quando o app abre. */
        @Volatile
        var running = false
            private set

        fun show(context: Context) {
            val intent = Intent(context, AssistantService::class.java)
            if (Build.VERSION.SDK_INT >= 26) context.startForegroundService(intent) else context.startService(intent)
        }

        fun stop(context: Context) {
            context.stopService(Intent(context, AssistantService::class.java))
        }
    }

    private lateinit var prefs: AssistantPrefs
    private lateinit var windowManager: WindowManager

    /** Botão e painel na tela; nulo quando escondido. */
    private var overlay: Overlay? = null

    /** Alvo "✕" que aparece embaixo da tela enquanto o botão é arrastado. */
    private var target: TextView? = null

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onCreate() {
        super.onCreate()
        prefs = AssistantPrefs(this)
        windowManager = getSystemService(WINDOW_SERVICE) as WindowManager
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        // O Android exige virar serviço em primeiro plano antes de qualquer outra coisa.
        becomeForeground(hidden = false)
        if (!Settings.canDrawOverlays(this) || prefs.days.isEmpty()) {
            stopSelf()
            return START_NOT_STICKY
        }
        overlay?.fill() ?: run { overlay = Overlay() }
        running = true
        return START_STICKY
    }

    override fun onDestroy() {
        removeOverlay()
        running = false
        super.onDestroy()
    }

    private fun removeOverlay() {
        hideTarget()
        overlay?.let { remove(it.root) }
        overlay = null
    }

    private fun remove(view: View) {
        try {
            windowManager.removeView(view)
        } catch (_: IllegalArgumentException) {
            // O Android já tinha tirado.
        }
    }

    // ---------- notificação obrigatória do serviço em primeiro plano ----------

    private fun becomeForeground(hidden: Boolean) {
        val builder = if (Build.VERSION.SDK_INT >= 26) {
            (getSystemService(NOTIFICATION_SERVICE) as NotificationManager)
                .createNotificationChannel(NotificationChannel(CHANNEL_ID, "Botão flutuante", NotificationManager.IMPORTANCE_LOW))
            Notification.Builder(this, CHANNEL_ID)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(this)
        }
        val notification = builder
            .setSmallIcon(android.R.drawable.ic_dialog_info)
            .setContentTitle("Stardew Notes")
            .setContentText(
                if (hidden) "Botão escondido. Toque aqui para mostrar de novo." else "Botão flutuante ativo. Toque para abrir o app.",
            )
            .setContentIntent(if (hidden) showAgain() else openApp())
            .setOngoing(true)
            .build()
        if (Build.VERSION.SDK_INT >= 34) {
            startForeground(NOTIFICATION_ID, notification, ServiceInfo.FOREGROUND_SERVICE_TYPE_SPECIAL_USE)
        } else {
            startForeground(NOTIFICATION_ID, notification)
        }
    }

    private val intentFlags = PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE

    private fun openApp(): PendingIntent? =
        packageManager.getLaunchIntentForPackage(packageName)?.let { PendingIntent.getActivity(this, 0, it, intentFlags) }

    private fun showAgain(): PendingIntent {
        val intent = Intent(this, AssistantService::class.java)
        return if (Build.VERSION.SDK_INT >= 26) {
            PendingIntent.getForegroundService(this, 1, intent, intentFlags)
        } else {
            PendingIntent.getService(this, 1, intent, intentFlags)
        }
    }

    // ---------- medidas e peças ----------

    private fun dp(v: Float) = TypedValue.applyDimension(TypedValue.COMPLEX_UNIT_DIP, v, resources.displayMetrics).roundToInt()

    private fun screen(): Rect {
        if (Build.VERSION.SDK_INT >= 30) return windowManager.currentWindowMetrics.bounds
        val metrics = DisplayMetrics()
        @Suppress("DEPRECATION")
        windowManager.defaultDisplay.getRealMetrics(metrics)
        return Rect(0, 0, metrics.widthPixels, metrics.heightPixels)
    }

    private fun windowParams(width: Int, height: Int, flags: Int, gravity: Int): WindowManager.LayoutParams {
        @Suppress("DEPRECATION")
        val type = if (Build.VERSION.SDK_INT >= 26) {
            WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY
        } else {
            WindowManager.LayoutParams.TYPE_PHONE
        }
        return WindowManager.LayoutParams(width, height, type, flags, PixelFormat.TRANSLUCENT).also { it.gravity = gravity }
    }

    private fun shape(color: Int, radius: Float) = GradientDrawable().apply {
        setColor(color)
        cornerRadius = dp(radius).toFloat()
    }

    private fun label(content: String, size: Float, color: Int, bold: Boolean = false, top: Float = 0f) = TextView(this).apply {
        text = content
        setTextSize(TypedValue.COMPLEX_UNIT_SP, size)
        setTextColor(color)
        if (bold) setTypeface(typeface, Typeface.BOLD)
        setPadding(0, dp(top), 0, 0)
    }

    /** Botão em pílula, com área de toque confortável. */
    private fun chip(content: String, color: Int, onClick: () -> Unit) = label(content, 13f, Color.WHITE, bold = true).apply {
        gravity = Gravity.CENTER
        minHeight = dp(40f)
        setPadding(dp(12f), dp(6f), dp(12f), dp(6f))
        background = shape(color, 20f)
        setOnClickListener { onClick() }
        layoutParams = LinearLayout.LayoutParams(WRAP_CONTENT, WRAP_CONTENT).apply { rightMargin = dp(8f) }
    }

    // ---------- alvo "✕" para esconder arrastando ----------

    private fun showTarget() {
        if (target != null) return
        val view = label("✕", 24f, Color.WHITE).apply {
            gravity = Gravity.CENTER
            background = GradientDrawable().apply {
                shape = GradientDrawable.OVAL
                setColor(0xCC1B1B1B.toInt())
                setStroke(dp(2f), 0x66FFFFFF)
            }
            contentDescription = "Solte aqui para esconder o botão"
        }
        val params = windowParams(
            dp(TARGET),
            dp(TARGET),
            WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE or WindowManager.LayoutParams.FLAG_NOT_TOUCHABLE,
            Gravity.BOTTOM or Gravity.CENTER_HORIZONTAL,
        )
        params.y = dp(TARGET_BOTTOM)
        windowManager.addView(view, params)
        target = view
    }

    private fun hideTarget() {
        target?.let(::remove)
        target = null
    }

    /** Solto no "✕": some da tela, mas o serviço continua para o botão poder voltar. */
    private fun dismiss() {
        removeOverlay()
        becomeForeground(hidden = true)
    }

    /** O botão e o painel de dicas que ele abre. */
    private inner class Overlay : View.OnTouchListener {
        val root = LinearLayout(this@AssistantService).apply {
            orientation = LinearLayout.VERTICAL
            alpha = IDLE_ALPHA
        }
        private val panel = LinearLayout(this@AssistantService).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(dp(12f), dp(10f), dp(12f), dp(10f))
            background = shape(0xF2101A24.toInt(), 12f)
        }
        private val scroll = ScrollView(this@AssistantService).apply {
            addView(panel)
            visibility = View.GONE
        }
        private val position = windowParams(
            WRAP_CONTENT,
            WRAP_CONTENT,
            WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE,
            Gravity.TOP or Gravity.START,
        )
        private var expanded = false

        private val slop = ViewConfiguration.get(this@AssistantService).scaledTouchSlop
        private var startX = 0
        private var startY = 0
        private var touchX = 0f
        private var touchY = 0f
        private var moved = false
        private var overTarget = false

        init {
            // A imagem já é um círculo com fundo transparente.
            val bubble = ImageView(this@AssistantService).apply {
                setImageResource(R.drawable.valley_bubble)
                scaleType = ImageView.ScaleType.FIT_CENTER
                contentDescription = "Stardew Notes: abrir ou fechar as dicas do dia"
                @SuppressLint("ClickableViewAccessibility")
                setOnTouchListener(this@Overlay)
                // O leitor de tela não arrasta: para ele, o toque duplo chega como clique.
                setOnClickListener { expand(!expanded) }
            }
            root.addView(bubble, LinearLayout.LayoutParams(dp(BUBBLE), dp(BUBBLE)))
            root.addView(scroll, LinearLayout.LayoutParams(dp(PANEL_WIDTH), WRAP_CONTENT).apply { topMargin = dp(PANEL_GAP) })
            val s = screen()
            moveTo(prefs.x ?: s.width(), prefs.y ?: (s.height() / 3), dp(BUBBLE), dp(BUBBLE))
            fill()
            windowManager.addView(root, position)
        }

        private fun moveTo(x: Int, y: Int, width: Int, height: Int) {
            val s = screen()
            position.x = x.coerceIn(0, max(0, s.width() - width))
            position.y = y.coerceIn(0, max(0, s.height() - height))
        }

        private fun update() = windowManager.updateViewLayout(root, position)

        // ---------- painel ----------

        fun fill() {
            panel.removeAllViews()
            val days = prefs.days
            val index = prefs.index.coerceIn(0, max(0, days.size - 1))
            val day = days.getOrNull(index)
            val title = day?.optString("title").orEmpty()
            if (System.currentTimeMillis() - prefs.confirmedAt > CONFIRM_AFTER_MS) {
                panel.addView(label("Ainda é $title no jogo?", 15f, Color.WHITE, bold = true))
                panel.addView(row(chip("Sim", GREEN) { goTo(index) }, sleepChip(index)))
            } else {
                panel.addView(label(title, 15f, Color.WHITE, bold = true))
                val lines = day?.optJSONArray("lines")
                for (i in 0 until (lines?.length() ?: 0)) {
                    panel.addView(label(lines!!.optString(i), 13f, 0xFFE6EDF3.toInt(), top = 6f))
                }
                val last = index >= days.size - 1
                if (last) panel.addView(label("Abra o Stardew Notes para carregar mais dias.", 12f, 0xFFFFD38A.toInt(), top = 10f))
                val back = if (index > 0) chip("◀ Voltar", GRAY) { goTo(index - 1) } else null
                panel.addView(row(back, if (last) null else sleepChip(index)))
            }
            panel.addView(
                label("Esconder botão", 13f, 0xFF7FD6A5.toInt(), bold = true, top = 12f).apply { setOnClickListener { stopSelf() } },
            )
            if (expanded) fitPanel()
        }

        private fun sleepChip(index: Int) = chip("🌙 Dormi, +1 dia", PURPLE) { goTo(index + 1) }

        private fun row(vararg chips: View?) = LinearLayout(this@AssistantService).apply {
            setPadding(0, dp(10f), 0, 0)
            chips.filterNotNull().forEach(::addView)
        }

        private fun goTo(index: Int) {
            prefs.confirm(index.coerceIn(0, max(0, prefs.days.size - 1)))
            fill()
            update()
        }

        private fun expand(open: Boolean) {
            expanded = open
            if (open) {
                fill() // reavalia se precisa perguntar "Ainda é ...?"
                scroll.visibility = View.VISIBLE
                root.alpha = 0.95f
            } else {
                collapse()
                snapToEdge()
            }
            update()
        }

        private fun collapse() {
            expanded = false
            scroll.visibility = View.GONE
            root.alpha = IDLE_ALPHA
        }

        /** Limita a altura do painel: o jogo roda deitado, onde sobra pouco espaço. */
        private fun fitPanel() {
            panel.measure(
                View.MeasureSpec.makeMeasureSpec(dp(PANEL_WIDTH), View.MeasureSpec.EXACTLY),
                View.MeasureSpec.makeMeasureSpec(0, View.MeasureSpec.UNSPECIFIED),
            )
            val height = min(panel.measuredHeight, (screen().height() * 0.6f).toInt())
            scroll.layoutParams = scroll.layoutParams.apply { this.height = height }
            moveTo(position.x, position.y, dp(PANEL_WIDTH), dp(BUBBLE) + dp(PANEL_GAP) + height)
        }

        private fun snapToEdge() {
            val width = screen().width()
            val left = position.x + dp(BUBBLE) / 2 < width / 2
            moveTo(if (left) 0 else width, position.y, dp(BUBBLE), dp(BUBBLE))
            prefs.savePosition(position.x, position.y)
        }

        // ---------- arrastar; um toque sem arrastar abre ou fecha o painel ----------

        override fun onTouch(view: View, event: MotionEvent): Boolean {
            when (event.actionMasked) {
                MotionEvent.ACTION_DOWN -> {
                    startX = position.x
                    startY = position.y
                    touchX = event.rawX
                    touchY = event.rawY
                    moved = false
                    overTarget = false
                }
                MotionEvent.ACTION_MOVE -> drag(event.rawX - touchX, event.rawY - touchY)
                MotionEvent.ACTION_UP -> when {
                    !moved -> view.performClick()
                    overTarget -> dismiss()
                    else -> drop()
                }
                MotionEvent.ACTION_CANCEL -> if (moved) drop()
            }
            return true
        }

        private fun drag(dx: Float, dy: Float) {
            if (!moved) {
                if (abs(dx) < slop && abs(dy) < slop) return
                moved = true
                collapse()
                showTarget()
            }
            moveTo(startX + dx.roundToInt(), startY + dy.roundToInt(), dp(BUBBLE), dp(BUBBLE))
            update()
            markOverTarget()
        }

        private fun drop() {
            hideTarget()
            snapToEdge()
            update()
        }

        /** Perto do "✕", ele cresce e o celular vibra de leve. */
        private fun markOverTarget() {
            val s = screen()
            val dx = position.x + dp(BUBBLE) / 2f - s.width() / 2f
            val dy = position.y + dp(BUBBLE) / 2f - (s.height() - dp(TARGET_BOTTOM) - dp(TARGET) / 2f)
            val near = hypot(dx, dy) < dp(80f)
            if (near == overTarget) return
            overTarget = near
            val scale = if (near) 1.25f else 1f
            target?.animate()?.scaleX(scale)?.scaleY(scale)?.setDuration(120)?.start()
            if (near) target?.performHapticFeedback(HapticFeedbackConstants.VIRTUAL_KEY)
        }
    }
}
