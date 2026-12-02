package com.scrollstop.app

import android.content.Context
import android.content.Intent
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.Path
import android.graphics.PixelFormat
import android.graphics.RectF
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.provider.Settings
import android.util.TypedValue
import android.view.Gravity
import android.view.MotionEvent
import android.view.View
import android.view.WindowManager
import android.widget.Button
import android.widget.LinearLayout
import android.widget.TextView
import kotlin.math.abs
import kotlin.math.max
import kotlin.math.min

/**
 * Mengelola seluruh tampilan overlay Android berbasis WindowManager:
 * 1. Floating Pill yang dapat digeser bebas (draggable) dengan ikon vektor 4-tier dinamis.
 * 2. Gate Overlay layar penuh saat tantangan kognitif terpicu atau batas kuota tercapai.
 */
class OverlayManager(
    private val context: Context,
    private val onPillTap: () -> Unit,
    private val onRequestOpenAppAction: (String) -> Unit,
    private val onRequestGoHome: () -> Unit
) {
    private val windowManager = context.getSystemService(Context.WINDOW_SERVICE) as WindowManager
    private val mainHandler = Handler(Looper.getMainLooper())

    private var pillView: LinearLayout? = null
    private var pillParams: WindowManager.LayoutParams? = null
    private var iconView: TierGaugeIconView? = null
    private var countLabel: TextView? = null
    private var subLabel: TextView? = null

    private var gateOverlayView: LinearLayout? = null
    private var gateParams: WindowManager.LayoutParams? = null

    private var currentTier: String = "calm"
    private var currentProgress: Float = 0f
    private var currentSessionCount: Int = 0
    private var currentSessionLimit: Int = 30
    private var currentDailyCount: Int = 0
    private var currentDailyLimit: Int = 90
    private var currentIsLocked: Boolean = false
    private var currentPendingChallenge: Boolean = false

    private fun overlayWindowType(): Int {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY
        } else {
            @Suppress("DEPRECATION")
            WindowManager.LayoutParams.TYPE_PHONE
        }
    }

    fun canDrawOverlays(): Boolean = Settings.canDrawOverlays(context)

    fun updatePillState(
        tier: String,
        progress: Float,
        sessionCount: Int,
        sessionLimit: Int,
        dailyCount: Int,
        dailyLimit: Int,
        isLocked: Boolean,
        pendingChallenge: Boolean,
        shouldShow: Boolean
    ) {
        currentTier = tier
        currentProgress = progress.coerceIn(0f, 1f)
        currentSessionCount = sessionCount
        currentSessionLimit = max(1, sessionLimit)
        currentDailyCount = dailyCount
        currentDailyLimit = max(1, dailyLimit)
        currentIsLocked = isLocked
        currentPendingChallenge = pendingChallenge

        mainHandler.post {
            if (!shouldShow || !canDrawOverlays()) {
                hidePillInternal()
                return@post
            }

            if (pillView == null) {
                createAndAttachPillInternal()
            }
            refreshPillVisualsInternal()
        }
    }

    fun showChallengeGate(sessionCount: Int, sessionLimit: Int, interval: Int) {
        mainHandler.post {
            if (!canDrawOverlays()) return@post
            hideGateInternal()

            val container = buildEditorialGateContainer(
                badgeText = "JEDA KOGNITIF • KELIPATAN $interval",
                badgeColor = Color.parseColor("#D49E3B"),
                titleText = "Checkpoint Kognitif Aktif",
                bodyText = "Anda telah menonton $sessionCount dari $sessionLimit video pada sesi ini.\n\nSelesaikan 1 soal verifikasi singkat di ScrollStop sebelum melanjutkan scroll.",
                primaryButtonText = "Selesaikan Tantangan",
                primaryButtonColor = Color.parseColor("#D49E3B"),
                onPrimaryClick = {
                    onRequestOpenAppAction("open_challenge")
                },
                secondaryButtonText = "Keluar ke Layar Utama",
                onSecondaryClick = {
                    hideGateInternal()
                    onRequestGoHome()
                }
            )
            attachGateViewInternal(container)
        }
    }

    fun showLockGate(scope: String, sessionCount: Int, sessionLimit: Int, dailyCount: Int, dailyLimit: Int) {
        mainHandler.post {
            if (!canDrawOverlays()) return@post
            hideGateInternal()

            val scopeTitle = if (scope == "daily") "Batas Harian Tercapai" else "Batas Sesi Tercapai"
            val container = buildEditorialGateContainer(
                badgeText = "TERKUNCI • ${scope.uppercase()}",
                badgeColor = Color.parseColor("#D15858"),
                titleText = scopeTitle,
                bodyText = "Pemakaian saat ini:\nSesi $sessionCount/$sessionLimit  •  Harian $dailyCount/$dailyLimit\n\nAkses ke feed video pendek dihentikan sementara. Kembali ke layar utama atau lakukan verifikasi buka kunci darurat.",
                primaryButtonText = "Keluar ke Layar Utama",
                primaryButtonColor = Color.parseColor("#D15858"),
                onPrimaryClick = {
                    hideGateInternal()
                    onRequestGoHome()
                },
                secondaryButtonText = "Buka Kunci Darurat",
                onSecondaryClick = {
                    hideGateInternal()
                    onRequestOpenAppAction("open_lock")
                }
            )
            attachGateViewInternal(container)
        }
    }

    fun hideGate() {
        mainHandler.post { hideGateInternal() }
    }

    fun hideAll() {
        mainHandler.post {
            hideGateInternal()
            hidePillInternal()
        }
    }

    private fun createAndAttachPillInternal() {
        if (pillView != null || !canDrawOverlays()) return

        val density = context.resources.displayMetrics.density
        val padH = (12 * density).toInt()
        val padV = (8 * density).toInt()

        val root = LinearLayout(context).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER_VERTICAL
            setPadding(padH, padV, padH, padV)
            elevation = 6 * density
        }

        val icon = TierGaugeIconView(context).apply {
            layoutParams = LinearLayout.LayoutParams((26 * density).toInt(), (26 * density).toInt()).apply {
                marginEnd = (8 * density).toInt()
            }
        }

        val textCol = LinearLayout(context).apply {
            orientation = LinearLayout.VERTICAL
        }

        val mainText = TextView(context).apply {
            textSize = 13f
            typeface = Typeface.MONOSPACE
            setTextColor(Color.parseColor("#ECECE6"))
            includeFontPadding = false
        }

        val secondaryText = TextView(context).apply {
            textSize = 9.5f
            typeface = Typeface.MONOSPACE
            setTextColor(Color.parseColor("#A3A69C"))
            includeFontPadding = false
        }

        textCol.addView(mainText)
        textCol.addView(secondaryText)
        root.addView(icon)
        root.addView(textCol)

        val displayMetrics = context.resources.displayMetrics
        val params = WindowManager.LayoutParams(
            WindowManager.LayoutParams.WRAP_CONTENT,
            WindowManager.LayoutParams.WRAP_CONTENT,
            overlayWindowType(),
            WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE or WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN,
            PixelFormat.TRANSLUCENT
        ).apply {
            gravity = Gravity.TOP or Gravity.START
            x = (displayMetrics.widthPixels - (140 * density)).toInt().coerceAtLeast(16)
            y = (displayMetrics.heightPixels * 0.22f).toInt()
        }

        attachDragListener(root, params)

        try {
            windowManager.addView(root, params)
            pillView = root
            pillParams = params
            iconView = icon
            countLabel = mainText
            subLabel = secondaryText
        } catch (_: Exception) {
            pillView = null
            pillParams = null
        }
    }

    private fun refreshPillVisualsInternal() {
        val root = pillView ?: return
        val density = context.resources.displayMetrics.density
        val tierColor = tierAccentColor(currentTier)

        val bg = GradientDrawable().apply {
            shape = GradientDrawable.RECTANGLE
            cornerRadius = 999f * density
            setColor(Color.argb(240, 28, 30, 27))
            setStroke((1.2f * density).toInt().coerceAtLeast(1), tierColor)
        }
        root.background = bg

        iconView?.updateState(currentTier, currentProgress)

        if (currentIsLocked) {
            countLabel?.text = "TERKUNCI"
            countLabel?.setTextColor(tierColor)
            subLabel?.text = "H:$currentDailyCount/$currentDailyLimit"
        } else if (currentPendingChallenge) {
            countLabel?.text = "JEDA $currentSessionCount"
            countLabel?.setTextColor(Color.parseColor("#D49E3B"))
            subLabel?.text = "TANTANGAN"
        } else {
            countLabel?.text = "$currentSessionCount/$currentSessionLimit"
            countLabel?.setTextColor(Color.parseColor("#ECECE6"))
            subLabel?.text = "H:$currentDailyCount/$currentDailyLimit"
        }

        try {
            pillParams?.let { windowManager.updateViewLayout(root, it) }
        } catch (_: Exception) {
            // Aman jika view belum/sudah terlepas
        }
    }

    private fun attachDragListener(targetView: View, params: WindowManager.LayoutParams) {
        val density = context.resources.displayMetrics.density
        val touchSlopPx = 8f * density

        var initialX = 0
        var initialY = 0
        var initialTouchX = 0f
        var initialTouchY = 0f
        var moved = false

        targetView.setOnTouchListener { view, event ->
            val metrics = context.resources.displayMetrics
            val maxX = max(0, metrics.widthPixels - view.width)
            val maxY = max(0, metrics.heightPixels - view.height)

            when (event.actionMasked) {
                MotionEvent.ACTION_DOWN -> {
                    initialX = params.x
                    initialY = params.y
                    initialTouchX = event.rawX
                    initialTouchY = event.rawY
                    moved = false
                    true
                }

                MotionEvent.ACTION_MOVE -> {
                    val dx = event.rawX - initialTouchX
                    val dy = event.rawY - initialTouchY
                    if (abs(dx) > touchSlopPx || abs(dy) > touchSlopPx) {
                        moved = true
                    }
                    params.x = min(maxX, max(0, (initialX + dx).toInt()))
                    params.y = min(maxY, max(0, (initialY + dy).toInt()))
                    try {
                        windowManager.updateViewLayout(view, params)
                    } catch (_: Exception) {
                    }
                    true
                }

                MotionEvent.ACTION_UP -> {
                    if (!moved) {
                        onPillTap()
                    } else {
                        // Clamp akhir ke tepi layar agar pill tidak terpotong
                        params.x = min(maxX, max(0, params.x))
                        params.y = min(maxY, max(0, params.y))
                        try {
                            windowManager.updateViewLayout(view, params)
                        } catch (_: Exception) {
                        }
                    }
                    true
                }

                else -> false
            }
        }
    }

    private fun buildEditorialGateContainer(
        badgeText: String,
        badgeColor: Int,
        titleText: String,
        bodyText: String,
        primaryButtonText: String,
        primaryButtonColor: Int,
        onPrimaryClick: () -> Unit,
        secondaryButtonText: String,
        onSecondaryClick: () -> Unit
    ): LinearLayout {
        val density = context.resources.displayMetrics.density
        val dp = { v: Int -> (v * density).toInt() }

        val backdrop = LinearLayout(context).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER
            setBackgroundColor(Color.argb(244, 20, 21, 19))
            setPadding(dp(24), dp(24), dp(24), dp(24))
        }

        val card = LinearLayout(context).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(dp(22), dp(22), dp(22), dp(22))
            background = GradientDrawable().apply {
                shape = GradientDrawable.RECTANGLE
                cornerRadius = 12f * density
                setColor(Color.parseColor("#1C1E1B"))
                setStroke(dp(1), Color.parseColor("#2E312B"))
            }
            layoutParams = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                LinearLayout.LayoutParams.WRAP_CONTENT
            )
        }

        val badge = TextView(context).apply {
            text = badgeText
            textSize = 11f
            typeface = Typeface.MONOSPACE
            setTextColor(badgeColor)
            letterSpacing = 0.08f
        }

        val title = TextView(context).apply {
            text = titleText
            textSize = 20f
            setTypeface(Typeface.DEFAULT, Typeface.BOLD)
            setTextColor(Color.parseColor("#ECECE6"))
            setPadding(0, dp(10), 0, dp(8))
        }

        val body = TextView(context).apply {
            text = bodyText
            textSize = 14f
            setTextColor(Color.parseColor("#A3A69C"))
            setLineSpacing(4f * density, 1.0f)
            setPadding(0, 0, 0, dp(20))
        }

        val primaryBtn = Button(context).apply {
            text = primaryButtonText
            isAllCaps = false
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 14f)
            setTextColor(Color.parseColor("#141513"))
            background = GradientDrawable().apply {
                shape = GradientDrawable.RECTANGLE
                cornerRadius = 8f * density
                setColor(primaryButtonColor)
            }
            setPadding(dp(16), dp(12), dp(16), dp(12))
            layoutParams = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                LinearLayout.LayoutParams.WRAP_CONTENT
            ).apply {
                bottomMargin = dp(10)
            }
            setOnClickListener { onPrimaryClick() }
        }

        val secondaryBtn = Button(context).apply {
            text = secondaryButtonText
            isAllCaps = false
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 13.5f)
            setTextColor(Color.parseColor("#ECECE6"))
            background = GradientDrawable().apply {
                shape = GradientDrawable.RECTANGLE
                cornerRadius = 8f * density
                setColor(Color.parseColor("#242722"))
                setStroke(dp(1), Color.parseColor("#3B3F37"))
            }
            setPadding(dp(16), dp(12), dp(16), dp(12))
            layoutParams = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                LinearLayout.LayoutParams.WRAP_CONTENT
            )
            setOnClickListener { onSecondaryClick() }
        }

        card.addView(badge)
        card.addView(title)
        card.addView(body)
        card.addView(primaryBtn)
        card.addView(secondaryBtn)
        backdrop.addView(card)
        return backdrop
    }

    private fun attachGateViewInternal(view: LinearLayout) {
        val params = WindowManager.LayoutParams(
            WindowManager.LayoutParams.MATCH_PARENT,
            WindowManager.LayoutParams.MATCH_PARENT,
            overlayWindowType(),
            WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN,
            PixelFormat.TRANSLUCENT
        ).apply {
            gravity = Gravity.CENTER
        }

        try {
            windowManager.addView(view, params)
            gateOverlayView = view
            gateParams = params
        } catch (_: Exception) {
            gateOverlayView = null
            gateParams = null
        }
    }

    private fun hidePillInternal() {
        val view = pillView ?: return
        try {
            windowManager.removeViewImmediate(view)
        } catch (_: Exception) {
            try {
                windowManager.removeView(view)
            } catch (_: Exception) {
            }
        } finally {
            pillView = null
            pillParams = null
            iconView = null
            countLabel = null
            subLabel = null
        }
    }

    private fun hideGateInternal() {
        val view = gateOverlayView ?: return
        try {
            windowManager.removeViewImmediate(view)
        } catch (_: Exception) {
            try {
                windowManager.removeView(view)
            } catch (_: Exception) {
            }
        } finally {
            gateOverlayView = null
            gateParams = null
        }
    }

    private fun tierAccentColor(tier: String): Int {
        return when (tier) {
            "notice" -> Color.parseColor("#D49E3B")
            "strain" -> Color.parseColor("#E07855")
            "locked" -> Color.parseColor("#D15858")
            else -> Color.parseColor("#56A682")
        }
    }
}

/**
 * Custom Canvas View untuk ikon dinamis 4-tier pada floating pill.
 * Mengubah geometri & warna sejalan dengan TierDynamicIcon di Flutter.
 */
private class TierGaugeIconView(context: Context) : View(context) {
    private var tier: String = "calm"
    private var progress: Float = 0f

    private val trackPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        style = Paint.Style.STROKE
        color = Color.parseColor("#353831")
    }

    private val strokePaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        style = Paint.Style.STROKE
        strokeCap = Paint.Cap.ROUND
    }

    private val fillPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        style = Paint.Style.FILL
    }

    private val arcRect = RectF()
    private val path = Path()

    fun updateState(newTier: String, newProgress: Float) {
        tier = newTier
        progress = newProgress.coerceIn(0f, 1f)
        invalidate()
    }

    override fun onDraw(canvas: Canvas) {
        super.onDraw(canvas)
        val w = width.toFloat()
        val h = height.toFloat()
        val size = min(w, h)
        if (size <= 0f) return

        val stroke = max(2f, size * 0.11f)
        val pad = stroke * 0.9f
        val cx = w / 2f
        val cy = h / 2f
        val radius = (size / 2f) - pad

        val color = when (tier) {
            "notice" -> Color.parseColor("#D49E3B")
            "strain" -> Color.parseColor("#E07855")
            "locked" -> Color.parseColor("#D15858")
            else -> Color.parseColor("#56A682")
        }

        trackPaint.strokeWidth = stroke
        strokePaint.strokeWidth = stroke
        strokePaint.color = color
        fillPaint.color = color

        arcRect.set(cx - radius, cy - radius, cx + radius, cy + radius)

        // Cincin lintasan & busur progres
        canvas.drawCircle(cx, cy, radius, trackPaint)
        val sweep = max(12f, progress * 360f)
        canvas.drawArc(arcRect, -90f, sweep, false, strokePaint)

        // Simbol inti berbeda per tier
        when (tier) {
            "calm" -> {
                // Titik fokus stabil di tengah
                canvas.drawCircle(cx, cy, size * 0.13f, fillPaint)
            }
            "notice" -> {
                // Jarum instrumen miring (waspada ringan)
                canvas.drawLine(cx, cy + size * 0.08f, cx + size * 0.18f, cy - size * 0.16f, strokePaint)
                canvas.drawCircle(cx, cy + size * 0.08f, size * 0.08f, fillPaint)
            }
            "strain" -> {
                // Garis seru presisi
                canvas.drawLine(cx, cy - size * 0.18f, cx, cy + size * 0.04f, strokePaint)
                canvas.drawCircle(cx, cy + size * 0.17f, size * 0.07f, fillPaint)
            }
            "locked" -> {
                // Gembok editorial mini
                val boxW = size * 0.36f
                val boxH = size * 0.28f
                val left = cx - boxW / 2f
                val top = cy - size * 0.02f
                canvas.drawRoundRect(left, top, left + boxW, top + boxH, 3f, 3f, fillPaint)
                path.reset()
                path.arcTo(
                    cx - boxW * 0.34f,
                    top - boxH * 0.72f,
                    cx + boxW * 0.34f,
                    top + boxH * 0.15f,
                    180f,
                    180f,
                    true
                )
                canvas.drawPath(path, strokePaint)
            }
        }
    }
}
