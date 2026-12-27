package com.th3enforcer.cellular

enum class CellularTechnology {
    GSM,
    UMTS,
    LTE,
    NR,
    UNKNOWN
}

enum class SignalLevel {
    VERY_WEAK,
    WEAK,
    MODERATE,
    STRONG,
    UNKNOWN
}

data class SignalPresenceSummary(
    val technology: CellularTechnology,
    val signalLevel: SignalLevel,
    val observedAtEpochMillis: Long
)

interface CellularSignalSource {
    fun start(onSummary: (SignalPresenceSummary) -> Unit): AutoCloseable
}
