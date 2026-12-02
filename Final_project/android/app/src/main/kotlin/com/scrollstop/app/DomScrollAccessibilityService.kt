package com.scrollstop.app

import android.accessibilityservice.AccessibilityService
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.os.Handler
import android.os.Looper
import android.view.accessibility.AccessibilityEvent
import android.view.accessibility.AccessibilityNodeInfo
import io.flutter.plugin.common.EventChannel
import java.time.LocalDate
import kotlin.math.max

/**
 * AccessibilityService utama untuk memantau perpindahan video pendek (Reels/Shorts/TikTok)
 * pada paket aplikasi target, menghitung kuota sesi & harian dengan debounce,
 * memperbarui overlay dinamis, memicu jeda tantangan tiap kelipatan N, dan memblokir akses saat terkunci.
 */
class DomScrollAccessibilityService : AccessibilityService() {

    companion object {
        private const val PREFS_NAME = "scrollstop_native_prefs"
        private const val KEY_ENABLED = "is_enabled"
        private const val KEY_SESSION_LIMIT = "session_limit"
        private const val KEY_DAILY_LIMIT = "daily_limit"
        private const val KEY_CHALLENGE_INTERVAL = "challenge_interval"
        private const val KEY_TARGET_PACKAGES = "target_packages"
        private const val KEY_SESSION_COUNT = "session_count"
        private const val KEY_DAILY_COUNT = "daily_count"
        private const val KEY_IS_LOCKED = "is_locked"
        private const val KEY_LOCK_REASON = "lock_reason"
        private const val KEY_PENDING_CHALLENGE = "pending_challenge"
        private const val KEY_LAST_CHALLENGE_AT = "last_challenge_at"
        private const val KEY_LAST_RESET_DATE = "last_reset_date"

        private const val SCROLL_COOLDOWN_MS = 1150L
        private const val DUPLICATE_SIGNATURE_MS = 2600L

        val DEFAULT_TARGET_PACKAGES = setOf(
            "com.instagram.android",
            "com.zhiliaoapp.musically",
            "com.ss.android.ugc.trill",
            "com.google.android.youtube"
        )

        @Volatile
        var instance: DomScrollAccessibilityService? = null
            private set

        @Volatile
        var eventSink: EventChannel.EventSink? = null

        @Volatile
        var pendingOverlayAction: String? = null

        private val mainHandler = Handler(Looper.getMainLooper())

        fun readPersistedSnapshot(context: Context): Map<String, Any?> {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val today = LocalDate.now().toString()
            val savedDate = prefs.getString(KEY_LAST_RESET_DATE, today) ?: today
            val dateChanged = savedDate != today

            val sessionCount = if (dateChanged) 0 else prefs.getInt(KEY_SESSION_COUNT, 0)
            val dailyCount = if (dateChanged) 0 else prefs.getInt(KEY_DAILY_COUNT, 0)
            val lockReason = prefs.getString(KEY_LOCK_REASON, null)
            val isLocked = if (dateChanged && lockReason == "daily") false else prefs.getBoolean(KEY_IS_LOCKED, false)
            val pendingChallenge = if (dateChanged) false else prefs.getBoolean(KEY_PENDING_CHALLENGE, false)

            return mapOf(
                "isEnabled" to prefs.getBoolean(KEY_ENABLED, false),
                "sessionLimit" to prefs.getInt(KEY_SESSION_LIMIT, 30),
                "dailyLimit" to prefs.getInt(KEY_DAILY_LIMIT, 90),
                "challengeInterval" to prefs.getInt(KEY_CHALLENGE_INTERVAL, 20),
                "targetPackages" to (prefs.getStringSet(KEY_TARGET_PACKAGES, DEFAULT_TARGET_PACKAGES)?.toList()
                    ?: DEFAULT_TARGET_PACKAGES.toList()),
                "sessionCount" to sessionCount,
                "dailyCount" to dailyCount,
                "isLocked" to isLocked,
                "lockReason" to if (isLocked) lockReason else null,
                "pendingChallenge" to pendingChallenge,
                "dateKey" to today
            )
        }

        fun persistConfigSnapshot(context: Context, args: Map<*, *>) {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val packagesRaw = (args["targetPackages"] as? List<*>)
                ?.mapNotNull { it?.toString()?.trim() }
                ?.filter { it.isNotEmpty() }
                ?.toSet()
                ?: DEFAULT_TARGET_PACKAGES

            val sessionCount = (args["sessionCount"] as? Number)?.toInt() ?: 0
            val dailyCount = (args["dailyCount"] as? Number)?.toInt() ?: 0
            val isLocked = args["isLocked"] as? Boolean ?: false
            val lockReason = args["lockReason"] as? String
            val challengeInterval = (args["challengeInterval"] as? Number)?.toInt() ?: 20

            prefs.edit()
                .putBoolean(KEY_ENABLED, args["isEnabled"] as? Boolean ?: false)
                .putInt(KEY_SESSION_LIMIT, max(1, (args["sessionLimit"] as? Number)?.toInt() ?: 30))
                .putInt(KEY_DAILY_LIMIT, max(1, (args["dailyLimit"] as? Number)?.toInt() ?: 90))
                .putInt(KEY_CHALLENGE_INTERVAL, max(1, challengeInterval))
                .putStringSet(KEY_TARGET_PACKAGES, packagesRaw)
                .putInt(KEY_SESSION_COUNT, max(0, sessionCount))
                .putInt(KEY_DAILY_COUNT, max(0, dailyCount))
                .putBoolean(KEY_IS_LOCKED, isLocked)
                .putString(KEY_LOCK_REASON, lockReason)
                .putString(KEY_LAST_RESET_DATE, LocalDate.now().toString())
                .apply()
        }

        fun resolveChallenge(context: Context) {
            val active = instance
            if (active != null) {
                active.resolveChallengeFromFlutter()
            } else {
                context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                    .edit()
                    .putBoolean(KEY_PENDING_CHALLENGE, false)
                    .apply()
            }
        }

        fun unlockSession(context: Context, reason: String) {
            val active = instance
            if (active != null) {
                active.unlockSessionFromFlutter(reason)
            } else {
                val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
                val currentReason = prefs.getString(KEY_LOCK_REASON, null)
                val dailyCount = prefs.getInt(KEY_DAILY_COUNT, 0)
                val dailyLimit = prefs.getInt(KEY_DAILY_LIMIT, 90)
                val editor = prefs.edit()
                    .putInt(KEY_SESSION_COUNT, 0)
                    .putBoolean(KEY_IS_LOCKED, false)
                    .putString(KEY_LOCK_REASON, null)
                    .putBoolean(KEY_PENDING_CHALLENGE, false)
                    .putInt(KEY_LAST_CHALLENGE_AT, 0)
                if (currentReason == "daily") {
                    editor.putInt(KEY_DAILY_LIMIT, max(dailyLimit, dailyCount + 15))
                }
                editor.apply()
            }
        }

        fun emitEvent(payload: Map<String, Any?>) {
            mainHandler.post {
                try {
                    eventSink?.success(payload)
                } catch (_: Exception) {
                    // EventSink terputus; state tetap tersimpan di SharedPreferences
                }
            }
        }
    }

    private lateinit var prefs: SharedPreferences
    private var overlayManager: OverlayManager? = null

    private var isEnabled: Boolean = false
    private var sessionLimit: Int = 30
    private var dailyLimit: Int = 90
    private var challengeInterval: Int = 20
    private var targetPackages: Set<String> = DEFAULT_TARGET_PACKAGES

    private var sessionCount: Int = 0
    private var dailyCount: Int = 0
    private var isLocked: Boolean = false
    private var lockReason: String? = null
    private var pendingChallenge: Boolean = false
    private var lastChallengeAtCount: Int = 0
    private var lastResetDate: String = LocalDate.now().toString()

    private val lastScrollTimestampByPkg = mutableMapOf<String, Long>()
    private val lastSignatureByPkg = mutableMapOf<String, String>()
    private val lastSignatureTimeByPkg = mutableMapOf<String, Long>()
    private var lastHomeKickMs: Long = 0L

    override fun onServiceConnected() {
        super.onServiceConnected()
        instance = this
        prefs = getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        loadFromPrefs()
        ensureDailyReset()

        overlayManager = OverlayManager(
            context = this,
            onPillTap = {
                val action = when {
                    isLocked -> "open_lock"
                    pendingChallenge -> "open_challenge"
                    else -> "open_app"
                }
                openScrollStopApp(action)
            },
            onRequestOpenAppAction = { action ->
                openScrollStopApp(action)
            },
            onRequestGoHome = {
                performGoHome()
            }
        )

        refreshOverlayState()
    }

    override fun onAccessibilityEvent(event: AccessibilityEvent?) {
        if (event == null) return
        val pkg = event.packageName?.toString() ?: return

        ensureDailyReset()

        if (!isEnabled) {
            overlayManager?.hideAll()
            return
        }

        // Abaikan event dari aplikasi ScrollStop sendiri agar tidak mengganggu interaksi UI
        if (pkg == applicationContext.packageName) {
            return
        }

        val isTarget = targetPackages.contains(pkg)
        if (!isTarget) {
            return
        }

        // Jika dalam status terkunci, segera paksa kembali ke home screen dan tampilkan lock gate
        if (isLocked) {
            if (event.eventType == AccessibilityEvent.TYPE_WINDOW_STATE_CHANGED ||
                event.eventType == AccessibilityEvent.TYPE_VIEW_SCROLLED
            ) {
                val now = System.currentTimeMillis()
                if (now - lastHomeKickMs > 900L) {
                    lastHomeKickMs = now
                    val scope = lockReason ?: "session"
                    overlayManager?.showLockGate(scope, sessionCount, sessionLimit, dailyCount, dailyLimit)
                    performGoHome()
                    emitEvent(
                        mapOf(
                            "event" to "limit_reached",
                            "scope" to scope,
                            "sessionCount" to sessionCount,
                            "dailyCount" to dailyCount,
                            "packageName" to pkg
                        )
                    )
                }
            }
            return
        }

        // Jika tantangan kognitif masih tertunda, cegah scroll lanjutan dengan gate overlay
        if (pendingChallenge) {
            if (event.eventType == AccessibilityEvent.TYPE_WINDOW_STATE_CHANGED ||
                event.eventType == AccessibilityEvent.TYPE_VIEW_SCROLLED
            ) {
                overlayManager?.showChallengeGate(sessionCount, sessionLimit, challengeInterval)
                emitEvent(
                    mapOf(
                        "event" to "challenge_required",
                        "sessionCount" to sessionCount,
                        "dailyCount" to dailyCount,
                        "packageName" to pkg
                    )
                )
            }
            return
        }

        if (event.eventType == AccessibilityEvent.TYPE_VIEW_SCROLLED) {
            handleViewScrolled(event, pkg)
        } else if (event.eventType == AccessibilityEvent.TYPE_WINDOW_STATE_CHANGED) {
            refreshOverlayState()
        }
    }

    override fun onInterrupt() {
        overlayManager?.hideAll()
    }

    override fun onDestroy() {
        overlayManager?.hideAll()
        if (instance === this) {
            instance = null
        }
        super.onDestroy()
    }

    private fun handleViewScrolled(event: AccessibilityEvent, pkg: String) {
        if (!isShortFormFeedEvent(event, pkg)) return

        val now = System.currentTimeMillis()
        val prevTime = lastScrollTimestampByPkg[pkg] ?: 0L
        if (now - prevTime < SCROLL_COOLDOWN_MS) {
            return
        }

        // Deduplikasi burst event dari RecyclerView/ViewPager2 pada indeks yang sama
        val signature = "${event.fromIndex}:${event.toIndex}:${event.itemCount}"
        val prevSig = lastSignatureByPkg[pkg]
        val prevSigTime = lastSignatureTimeByPkg[pkg] ?: 0L
        if (event.fromIndex >= 0 && signature == prevSig && (now - prevSigTime) < DUPLICATE_SIGNATURE_MS) {
            return
        }

        lastScrollTimestampByPkg[pkg] = now
        lastSignatureByPkg[pkg] = signature
        lastSignatureTimeByPkg[pkg] = now

        sessionCount += 1
        dailyCount += 1
        saveToPrefs()

        val tier = computeTier()
        refreshOverlayState()

        emitEvent(
            mapOf(
                "event" to "scroll_increment",
                "sessionCount" to sessionCount,
                "dailyCount" to dailyCount,
                "tier" to tier,
                "packageName" to pkg
            )
        )

        // Prioritaskan batas harian lalu batas sesi
        if (dailyCount >= dailyLimit) {
            triggerLock("daily", pkg)
            return
        }
        if (sessionCount >= sessionLimit) {
            triggerLock("session", pkg)
            return
        }

        // Cek checkpoint tantangan kognitif tiap kelipatan challengeInterval
        if (challengeInterval > 0 &&
            sessionCount > 0 &&
            sessionCount % challengeInterval == 0 &&
            sessionCount != lastChallengeAtCount
        ) {
            pendingChallenge = true
            lastChallengeAtCount = sessionCount
            saveToPrefs()
            refreshOverlayState()
            overlayManager?.showChallengeGate(sessionCount, sessionLimit, challengeInterval)
            emitEvent(
                mapOf(
                    "event" to "challenge_required",
                    "sessionCount" to sessionCount,
                    "dailyCount" to dailyCount,
                    "packageName" to pkg
                )
            )
        }
    }

    /**
     * Memfilter agar scroll mikro atau guliran horizontal tanpa perpindahan video
     * tidak ikut terhitung sebagai satu video pendek baru.
     */
    private fun isShortFormFeedEvent(event: AccessibilityEvent, pkg: String): Boolean {
        val fromIdx = event.fromIndex
        val toIdx = event.toIndex
        val scrollDeltaY = if (android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.P) {
            event.scrollDeltaY
        } else {
            0
        }
        val scrollDeltaX = if (android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.P) {
            event.scrollDeltaX
        } else {
            0
        }

        // Abaikan event guliran horizontal murni jika tidak ada perpindahan indeks
        if (scrollDeltaX != 0 && scrollDeltaY == 0 && fromIdx == toIdx) {
            return false
        }

        val className = event.className?.toString()?.lowercase() ?: ""
        val sourceNode: AccessibilityNodeInfo? = try {
            event.source
        } catch (_: Exception) {
            null
        }
        val viewId = try {
            sourceNode?.viewIdResourceName?.lowercase() ?: ""
        } catch (_: Exception) {
            ""
        } finally {
            try {
                sourceNode?.recycle()
            } catch (_: Exception) {
            }
        }

        // Untuk YouTube, prioritaskan node Shorts/Reels bila terdeteksi; bila ID terobfuskasi,
        // izinkan ViewPager/RecyclerView dengan perpindahan item penuh.
        if (pkg == "com.google.android.youtube") {
            val isShortsHint = viewId.contains("reel") || viewId.contains("shorts") || className.contains("viewpager")
            val hasIndexAdvance = fromIdx >= 0 && toIdx >= 0 && toIdx != fromIdx
            return isShortsHint || hasIndexAdvance || scrollDeltaY != 0
        }

        return className.contains("viewpager") ||
            className.contains("recyclerview") ||
            className.contains("listview") ||
            viewId.contains("reel") ||
            viewId.contains("pager") ||
            viewId.contains("feed") ||
            scrollDeltaY != 0 ||
            (fromIdx >= 0 && toIdx >= 0)
    }

    private fun triggerLock(scope: String, pkg: String) {
        isLocked = true
        lockReason = scope
        pendingChallenge = false
        saveToPrefs()
        refreshOverlayState()
        overlayManager?.showLockGate(scope, sessionCount, sessionLimit, dailyCount, dailyLimit)
        emitEvent(
            mapOf(
                "event" to "limit_reached",
                "scope" to scope,
                "sessionCount" to sessionCount,
                "dailyCount" to dailyCount,
                "packageName" to pkg
            )
        )
        performGoHome()
    }

    fun applyConfigFromFlutter(args: Map<*, *>) {
        ensureDailyReset()

        isEnabled = args["isEnabled"] as? Boolean ?: isEnabled
        sessionLimit = max(1, (args["sessionLimit"] as? Number)?.toInt() ?: sessionLimit)
        dailyLimit = max(1, (args["dailyLimit"] as? Number)?.toInt() ?: dailyLimit)
        challengeInterval = max(1, (args["challengeInterval"] as? Number)?.toInt() ?: challengeInterval)

        val packagesRaw = (args["targetPackages"] as? List<*>)
            ?.mapNotNull { it?.toString()?.trim() }
            ?.filter { it.isNotEmpty() }
            ?.toSet()
        if (packagesRaw != null && packagesRaw.isNotEmpty()) {
            targetPackages = packagesRaw
        }

        if (args.containsKey("sessionCount")) {
            sessionCount = max(0, (args["sessionCount"] as? Number)?.toInt() ?: sessionCount)
        }
        if (args.containsKey("dailyCount")) {
            dailyCount = max(0, (args["dailyCount"] as? Number)?.toInt() ?: dailyCount)
        }
        if (args.containsKey("isLocked")) {
            isLocked = args["isLocked"] as? Boolean ?: isLocked
        }
        if (args.containsKey("lockReason")) {
            lockReason = args["lockReason"] as? String
        }

        if (!isLocked) {
            overlayManager?.hideGate()
        }
        if (sessionCount < lastChallengeAtCount) {
            lastChallengeAtCount = 0
        }

        saveToPrefs()
        refreshOverlayState()
    }

    fun resolveChallengeFromFlutter() {
        pendingChallenge = false
        saveToPrefs()
        overlayManager?.hideGate()
        refreshOverlayState()
    }

    fun unlockSessionFromFlutter(reason: String) {
        if (lockReason == "daily") {
            // Tambah ekstensi darurat terukur agar tidak langsung terkunci ulang pada swipe berikutnya
            dailyLimit = max(dailyLimit, dailyCount + 15)
            sessionCount = 0
        } else {
            sessionCount = 0
        }
        isLocked = false
        lockReason = null
        pendingChallenge = false
        lastChallengeAtCount = 0
        saveToPrefs()
        overlayManager?.hideGate()
        refreshOverlayState()
    }

    fun performGoHome(): Boolean {
        return try {
            performGlobalAction(GLOBAL_ACTION_HOME)
        } catch (_: Exception) {
            false
        }
    }

    fun refreshOverlayState() {
        val ratioSession = sessionCount.toFloat() / max(1, sessionLimit).toFloat()
        val ratioDaily = dailyCount.toFloat() / max(1, dailyLimit).toFloat()
        val maxRatio = max(ratioSession, ratioDaily)
        val tier = computeTier()
        overlayManager?.updatePillState(
            tier = tier,
            progress = maxRatio,
            sessionCount = sessionCount,
            sessionLimit = sessionLimit,
            dailyCount = dailyCount,
            dailyLimit = dailyLimit,
            isLocked = isLocked,
            pendingChallenge = pendingChallenge,
            shouldShow = isEnabled
        )
    }

    private fun computeTier(): String {
        if (isLocked) return "locked"
        val ratioSession = sessionCount.toFloat() / max(1, sessionLimit).toFloat()
        val ratioDaily = dailyCount.toFloat() / max(1, dailyLimit).toFloat()
        val ratio = max(ratioSession, ratioDaily)
        return when {
            ratio >= 1.0f -> "locked"
            ratio >= 0.75f -> "strain"
            ratio >= 0.40f -> "notice"
            else -> "calm"
        }
    }

    private fun ensureDailyReset() {
        val today = LocalDate.now().toString()
        if (today != lastResetDate) {
            lastResetDate = today
            dailyCount = 0
            sessionCount = 0
            lastChallengeAtCount = 0
            pendingChallenge = false
            if (lockReason == "daily") {
                isLocked = false
                lockReason = null
                overlayManager?.hideGate()
            }
            saveToPrefs()
            refreshOverlayState()
        }
    }

    private fun openScrollStopApp(action: String) {
        pendingOverlayAction = action
        emitEvent(mapOf("event" to "overlay_action", "action" to action))

        val launchIntent = Intent(this, MainActivity::class.java).apply {
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP)
            putExtra("scrollstop_action", action)
        }
        try {
            startActivity(launchIntent)
        } catch (_: Exception) {
        }
    }

    private fun loadFromPrefs() {
        isEnabled = prefs.getBoolean(KEY_ENABLED, false)
        sessionLimit = max(1, prefs.getInt(KEY_SESSION_LIMIT, 30))
        dailyLimit = max(1, prefs.getInt(KEY_DAILY_LIMIT, 90))
        challengeInterval = max(1, prefs.getInt(KEY_CHALLENGE_INTERVAL, 20))
        targetPackages = prefs.getStringSet(KEY_TARGET_PACKAGES, DEFAULT_TARGET_PACKAGES) ?: DEFAULT_TARGET_PACKAGES
        sessionCount = max(0, prefs.getInt(KEY_SESSION_COUNT, 0))
        dailyCount = max(0, prefs.getInt(KEY_DAILY_COUNT, 0))
        isLocked = prefs.getBoolean(KEY_IS_LOCKED, false)
        lockReason = prefs.getString(KEY_LOCK_REASON, null)
        pendingChallenge = prefs.getBoolean(KEY_PENDING_CHALLENGE, false)
        lastChallengeAtCount = prefs.getInt(KEY_LAST_CHALLENGE_AT, 0)
        lastResetDate = prefs.getString(KEY_LAST_RESET_DATE, LocalDate.now().toString()) ?: LocalDate.now().toString()
    }

    private fun saveToPrefs() {
        prefs.edit()
            .putBoolean(KEY_ENABLED, isEnabled)
            .putInt(KEY_SESSION_LIMIT, sessionLimit)
            .putInt(KEY_DAILY_LIMIT, dailyLimit)
            .putInt(KEY_CHALLENGE_INTERVAL, challengeInterval)
            .putStringSet(KEY_TARGET_PACKAGES, targetPackages)
            .putInt(KEY_SESSION_COUNT, sessionCount)
            .putInt(KEY_DAILY_COUNT, dailyCount)
            .putBoolean(KEY_IS_LOCKED, isLocked)
            .putString(KEY_LOCK_REASON, lockReason)
            .putBoolean(KEY_PENDING_CHALLENGE, pendingChallenge)
            .putInt(KEY_LAST_CHALLENGE_AT, lastChallengeAtCount)
            .putString(KEY_LAST_RESET_DATE, lastResetDate)
            .apply()
    }
}
