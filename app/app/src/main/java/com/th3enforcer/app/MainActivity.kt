package com.th3enforcer.app

import android.content.ClipData
import android.content.ClipboardManager
import android.content.Context
import android.graphics.Color
import android.os.Bundle
import android.text.InputType
import android.view.View
import android.widget.*
import androidx.appcompat.app.AlertDialog
import androidx.appcompat.app.AppCompatActivity
import androidx.core.view.setPadding
import com.google.android.material.button.MaterialButton
import com.google.android.material.switchmaterial.SwitchMaterial
import com.wlanrelay.usb.UsbCaptureController
import com.wlanrelay.usb.UsbWifiBridge

class MainActivity : AppCompatActivity() {

    private lateinit var themeSpinner: Spinner
    private lateinit var categorySpinner: Spinner
    private lateinit var moduleSpinner: Spinner
    private lateinit var argsContainer: LinearLayout
    private lateinit var moduleTitle: TextView
    private lateinit var moduleDesc: TextView
    private lateinit var commandPreview: TextView
    private lateinit var pegilentStatus: TextView
    private lateinit var textUsbStatus: TextView
    private lateinit var wifiScanButton: MaterialButton
    private lateinit var wifiScanStatus: TextView
    private lateinit var selectedWifiStatus: TextView
    private lateinit var wifiNetworkList: LinearLayout
    private lateinit var customCommandInput: EditText
    private lateinit var root: View
    private lateinit var usbCaptureController: UsbCaptureController

    private var modules: List<ModuleDef> = emptyList()
    private var filtered: List<ModuleDef> = emptyList()
    private var selected: ModuleDef? = null
    private var selectedWifi: WifiNetwork? = null
    private val argInputs = mutableMapOf<String, View>()

    private val themes = listOf("Neon (Dark)", "Amber Forge", "Ice Ops")

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        setContentView(R.layout.activity_main)

        root = findViewById(android.R.id.content)
        themeSpinner = findViewById(R.id.themeSpinner)
        categorySpinner = findViewById(R.id.categorySpinner)
        moduleSpinner = findViewById(R.id.moduleSpinner)
        argsContainer = findViewById(R.id.argsContainer)
        moduleTitle = findViewById(R.id.moduleTitle)
        moduleDesc = findViewById(R.id.moduleDesc)
        commandPreview = findViewById(R.id.commandPreview)
        pegilentStatus = findViewById(R.id.pegilentStatus)
        textUsbStatus = findViewById(R.id.textUsbStatus)
        wifiScanButton = findViewById(R.id.btnWifiScan)
        wifiScanStatus = findViewById(R.id.wifiScanStatus)
        selectedWifiStatus = findViewById(R.id.selectedWifiStatus)
        wifiNetworkList = findViewById(R.id.wifiNetworkList)
        customCommandInput = findViewById(R.id.customCommandInput)
        usbCaptureController = UsbCaptureController(this) { message ->
            textUsbStatus.text = message
        }

        modules = ModuleRepo.loadModules(this)
        setupThemes()
        setupCategories()
        setupWifiScanner()
        setupCustomCommand()
        setupRunButtons()
        updatePegilentStatus()
    }

    override fun onStart() {
        super.onStart()
        usbCaptureController.register()
    }

    override fun onStop() {
        usbCaptureController.unregister()
        super.onStop()
    }

    private fun updatePegilentStatus() {
        val homes = listOf("/data/data/com.termux/files/home/.pegilent", "/data/data/com.termux/files/home/.penligent")
        val found = homes.filter { java.io.File(it).exists() }
        pegilentStatus.text = if (found.isEmpty()) {
            "Data source: HOME/.pegilent not visible to app. Use the 'Data Browser (Termux)' module or place module JSONs in ~/.pegilent/modules/ (Termux)."
        } else {
            "Data source: " + found.joinToString { p -> "$p (${java.io.File(p).listFiles()?.size ?: 0} items)" }
        }
    }

    private fun setupThemes() {
        themeSpinner.adapter = ArrayAdapter(this, android.R.layout.simple_spinner_dropdown_item, themes)
        themeSpinner.onItemSelectedListener = simpleListener { pos ->
            applyTheme(pos)
        }
    }

    private fun applyTheme(pos: Int) {
        val bg = when (pos) { 1 -> "#120E0A"; 2 -> "#0A1018"; else -> "#0B0F14" }
        val surface = when (pos) { 1 -> "#1E1711"; 2 -> "#121B29"; else -> "#151D28" }
        val accent = when (pos) { 1 -> "#FFB454"; 2 -> "#7DD3FC"; else -> "#39FF88" }
        val accent2 = when (pos) { 1 -> "#FF6A3D"; 2 -> "#A78BFA"; else -> "#00D4FF" }
        window.statusBarColor = Color.parseColor(bg)
        window.navigationBarColor = Color.parseColor(bg)
        root.setBackgroundColor(Color.parseColor(bg))
        // Tint key views
        findViewById<TextView>(R.id.badge).setTextColor(Color.parseColor(accent))
        commandPreview.setTextColor(Color.parseColor(accent))
        findViewById<MaterialButton>(R.id.btnRun).backgroundTintList = android.content.res.ColorStateList.valueOf(Color.parseColor(accent))
        findViewById<MaterialButton>(R.id.btnRun).setTextColor(Color.parseColor(bg))
        findViewById<MaterialButton>(R.id.btnCopy).strokeColor = android.content.res.ColorStateList.valueOf(Color.parseColor(accent2))
        findViewById<MaterialButton>(R.id.btnCopy).setTextColor(Color.parseColor(accent2))
        // soften card tints by walking a few known containers
        val title = findViewById<TextView>(R.id.title)
        title.setTextColor(Color.parseColor("#E6EDF3"))
        // store for reference (avoid unused warnings)
        surface.hashCode()
    }

    private fun setupCategories() {
        val cats = mutableListOf("All")
        cats.addAll(modules.map { it.category }.distinct().sorted())
        categorySpinner.adapter = ArrayAdapter(this, android.R.layout.simple_spinner_dropdown_item, cats)
        categorySpinner.onItemSelectedListener = simpleListener { pos ->
            val cat = cats[pos]
            filtered = if (cat == "All") modules else modules.filter { it.category == cat }
            setupModuleSpinner()
        }
        // trigger initial
        filtered = modules
        setupModuleSpinner()
    }

    private fun setupModuleSpinner() {
        val names = filtered.map { "${it.name}  ·  ${it.category}" }
        moduleSpinner.adapter = ArrayAdapter(this, android.R.layout.simple_spinner_dropdown_item, names)
        moduleSpinner.onItemSelectedListener = simpleListener { pos ->
            if (pos in filtered.indices) selectModule(filtered[pos])
        }
        if (filtered.isNotEmpty()) selectModule(filtered[0])
    }

    private fun setupWifiScanner() {
        wifiScanButton.setOnClickListener {
            wifiNetworkList.removeAllViews()
            selectedWifi = null
            selectedWifiStatus.setText(R.string.no_wifi_selected)
            wifiScanStatus.setText(R.string.wifi_scan_running)
            wifiScanButton.isEnabled = false

            if (!TermuxBridge.isTermuxInstalled(this)) {
                showWifiScanError(getString(R.string.wifi_scan_termux_missing))
                return@setOnClickListener
            }
            if (!TermuxBridge.isTermuxApiInstalled(this)) {
                showWifiScanError(getString(R.string.wifi_scan_api_missing))
                return@setOnClickListener
            }

            val started = TermuxBridge.runInTermuxWithResult(
                this,
                "/data/data/com.termux/files/usr/bin/termux-wifi-scaninfo",
                emptyArray()
            ) { result ->
                wifiScanButton.isEnabled = true
                if (result.error != null || result.exitCode != 0) {
                    val detail = result.error
                        ?: result.stderr.trim().ifEmpty {
                            result.stdout.trim().ifEmpty {
                                getString(R.string.wifi_scan_command_missing)
                            }
                        }
                    showWifiScanError(detail)
                    return@runInTermuxWithResult
                }

                val networks = try {
                    WifiNetworkParser.parse(result.stdout)
                } catch (error: org.json.JSONException) {
                    showWifiScanError(error.message ?: getString(R.string.wifi_scan_command_missing))
                    return@runInTermuxWithResult
                }
                if (networks.isEmpty()) {
                    wifiScanStatus.setText(R.string.wifi_scan_empty)
                    return@runInTermuxWithResult
                }

                wifiScanStatus.text = getString(R.string.wifi_scan_count, networks.size)
                networks.forEach(::addWifiNetwork)
            }
            if (!started) {
                wifiScanButton.isEnabled = true
                showWifiScanError(getString(R.string.wifi_scan_command_missing))
            }
        }
    }

    private fun addWifiNetwork(network: WifiNetwork) {
        val details = buildList {
            add(network.bssid)
            network.signalDbm?.let { add("$it dBm") }
            network.frequencyMhz?.let { add("$it MHz") }
        }
        val row = MaterialButton(this).apply {
            text = "${network.ssid}\n${details.joinToString(" · ")}"
            isAllCaps = false
            textAlignment = View.TEXT_ALIGNMENT_VIEW_START
            setOnClickListener {
                selectedWifi = network
                selectedWifiStatus.text = getString(
                    R.string.selected_wifi,
                    network.ssid,
                    network.bssid
                ) + "\n" + getString(R.string.wifi_selection_note)
            }
        }
        wifiNetworkList.addView(
            row,
            LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                LinearLayout.LayoutParams.WRAP_CONTENT
            )
        )
    }

    private fun showWifiScanError(message: String) {
        wifiScanStatus.text = getString(R.string.wifi_scan_error, message)
        wifiScanButton.isEnabled = true
    }

    private fun setupCustomCommand() {
        findViewById<MaterialButton>(R.id.btnCopyCustomCommand).setOnClickListener {
            val command = customCommandInput.text?.toString()?.trim().orEmpty()
            if (command.isEmpty()) {
                Toast.makeText(this, R.string.custom_command_empty, Toast.LENGTH_SHORT).show()
            } else {
                copyToClipboard(command)
                Toast.makeText(this, R.string.copied, Toast.LENGTH_SHORT).show()
            }
        }
        findViewById<MaterialButton>(R.id.btnRunCustomCommand).setOnClickListener {
            val command = customCommandInput.text?.toString()?.trim().orEmpty()
            if (command.isEmpty()) {
                Toast.makeText(this, R.string.custom_command_empty, Toast.LENGTH_SHORT).show()
                return@setOnClickListener
            }
            AlertDialog.Builder(this)
                .setTitle(R.string.custom_command_confirm_title)
                .setMessage(R.string.custom_command_confirm_message)
                .setNegativeButton(android.R.string.cancel, null)
                .setPositiveButton(R.string.run_in_termux) { _, _ ->
                    copyToClipboard(command)
                    TermuxBridge.runInTermux(this, command)
                }
                .show()
        }
    }

    private fun selectModule(m: ModuleDef) {
        selected = m
        moduleTitle.text = m.name
        moduleDesc.text = m.description
        buildArgs(m)
        refreshPreview()
    }

    private fun buildArgs(m: ModuleDef) {
        argsContainer.removeAllViews()
        argInputs.clear()
        if (m.args.isEmpty()) {
            val tv = TextView(this).apply {
                text = "No arguments. This module runs with defaults."
                setTextColor(Color.parseColor("#9AA7B4"))
                textSize = 13f
            }
            argsContainer.addView(tv)
            return
        }
        for (spec in m.args) {
            val label = TextView(this).apply {
                text = spec.label + if (spec.required) " *" else ""
                setTextColor(Color.parseColor("#C7D3DF"))
                textSize = 12f
                setPadding(0, dp(8), 0, dp(4))
            }
            argsContainer.addView(label)
            val input: View = when (spec.type) {
                "select" -> {
                    Spinner(this).apply {
                        val opts = spec.options.ifEmpty { listOf(spec.default).filter { it.isNotBlank() } }
                        adapter = ArrayAdapter(this@MainActivity, android.R.layout.simple_spinner_dropdown_item, opts)
                        val defIdx = opts.indexOf(spec.default).let { if (it >= 0) it else 0 }
                        setSelection(defIdx)
                        onItemSelectedListener = simpleListener { refreshPreview() }
                    }
                }
                "bool" -> {
                    SwitchMaterial(this).apply {
                        text = spec.placeholder.ifBlank { "Enable" }
                        isChecked = spec.default == "true" || spec.default == "1"
                        setTextColor(Color.parseColor("#E6EDF3"))
                        setOnCheckedChangeListener { _, _ -> refreshPreview() }
                    }
                }
                "number" -> {
                    EditText(this).apply {
                        hint = spec.placeholder
                        setTextColor(Color.parseColor("#E6EDF3"))
                        setHintTextColor(Color.parseColor("#6B7A88"))
                        inputType = InputType.TYPE_CLASS_NUMBER
                        setText(spec.default)
                        setBackgroundResource(R.drawable.card_bg_alt)
                        setPadding(dp(10))
                        addTextChangedListener(SimpleWatcher { refreshPreview() })
                    }
                }
                else -> { // text/file
                    EditText(this).apply {
                        hint = spec.placeholder
                        setTextColor(Color.parseColor("#E6EDF3"))
                        setHintTextColor(Color.parseColor("#6B7A88"))
                        inputType = InputType.TYPE_CLASS_TEXT or InputType.TYPE_TEXT_FLAG_NO_SUGGESTIONS
                        setText(spec.default)
                        setBackgroundResource(R.drawable.card_bg_alt)
                        setPadding(dp(10))
                        addTextChangedListener(SimpleWatcher { refreshPreview() })
                    }
                }
            }
            argsContainer.addView(input)
            argInputs[spec.key] = input
        }
    }

    private fun refreshPreview() {
        val m = selected ?: return
        commandPreview.text = buildCommand(m)
    }

    private fun buildCommand(m: ModuleDef): String {
        val parts = mutableListOf<String>()
        parts.add("th3enforcer")
        parts.add("run")
        parts.add(m.id)
        for (spec in m.args) {
            val v = readArg(spec) ?: continue
            if (spec.type == "bool") {
                if (v == "true") {
                    if (spec.flag.isNotBlank()) parts.add(spec.flag)
                }
                continue
            }
            if (v.isBlank()) continue
            if (spec.flag.isNotBlank()) parts.add(spec.flag)
            parts.add(v)
        }
        return parts.joinToString(" ") { shellQuote(it) }
    }

    private fun readArg(spec: ArgSpec): String? {
        val view = argInputs[spec.key] ?: return spec.default.ifBlank { null }
        return when (spec.type) {
            "select" -> (view as Spinner).selectedItem?.toString() ?: spec.default
            "bool" -> if ((view as SwitchMaterial).isChecked) "true" else "false"
            else -> (view as EditText).text?.toString()?.trim().orEmpty()
        }
    }

    private fun runLocalUsbCapture(module: ModuleDef) {
        val channel = module.args.firstOrNull { it.key == "channel" }
            ?.let { readArg(it)?.toIntOrNull() } ?: 6
        val band = module.args.firstOrNull { it.key == "band" }
            ?.let { readArg(it) } ?: "HT20"
        usbCaptureController.start(
            channel,
            UsbWifiBridge.widthFromBand(band),
            "${filesDir}/local-usb-capture"
        )
    }

    private fun setupRunButtons() {
        findViewById<MaterialButton>(R.id.btnUsbCapture).setOnClickListener {
            selected?.let { runLocalUsbCapture(it) }
        }
        findViewById<MaterialButton>(R.id.btnUsbStop).setOnClickListener {
            usbCaptureController.stop()
        }
        findViewById<MaterialButton>(R.id.btnRun).setOnClickListener {
            val m = selected ?: return@setOnClickListener
            if (m.id == "wlan-usb-capture") {
                runLocalUsbCapture(m)
                return@setOnClickListener
            }
            val missing = m.args.filter { it.required }.firstOrNull { spec ->
                val v = readArg(spec); v.isNullOrBlank() || v == "false" && spec.type != "bool"
            }
            if (missing != null && missing.type != "bool") {
                Toast.makeText(this, "Required: ${missing.label}", Toast.LENGTH_SHORT).show()
                return@setOnClickListener
            }
            val cmd = buildCommandForExec(m)
            // Copy too for fallback
            copyToClipboard(cmd)
            TermuxBridge.runInTermux(this, cmd)
        }
        findViewById<MaterialButton>(R.id.btnCopy).setOnClickListener {
            val m = selected ?: return@setOnClickListener
            copyToClipboard(buildCommandForExec(m))
            Toast.makeText(this, "Copied", Toast.LENGTH_SHORT).show()
        }
    }

    // Exec version: don't over-quote the command tokens in a way that breaks bash -lc; we pass as a single shell line.
    private fun buildCommandForExec(m: ModuleDef): String {
        val parts = mutableListOf<String>()
        parts.add("th3enforcer")
        parts.add("run")
        parts.add(m.id)
        for (spec in m.args) {
            val v = readArg(spec) ?: continue
            if (spec.type == "bool") {
                if (v == "true" && spec.flag.isNotBlank()) parts.add(spec.flag)
                continue
            }
            if (v.isBlank()) continue
            if (spec.flag.isNotBlank()) parts.add(spec.flag)
            parts.add(v)
        }
        // Quote each token safely for bash -lc
        return parts.joinToString(" ") { shellQuote(it) }
    }

    private fun copyToClipboard(text: String) {
        val cm = getSystemService(Context.CLIPBOARD_SERVICE) as ClipboardManager
        cm.setPrimaryClip(ClipData.newPlainText("th3enforcer", text))
    }

    private fun shellQuote(s: String): String {
        if (s.isEmpty()) return "''"
        // safe chars
        if (Regex("^[A-Za-z0-9_./:@=+,-]+$").matches(s)) return s
        return "'" + s.replace("'", "'\"'\"'") + "'"
    }

    private fun dp(v: Int): Int = (v * resources.displayMetrics.density).toInt()

    private fun simpleListener(onSelect: (Int) -> Unit) = object : AdapterView.OnItemSelectedListener {
        override fun onItemSelected(parent: AdapterView<*>?, view: View?, position: Int, id: Long) { onSelect(position) }
        override fun onNothingSelected(parent: AdapterView<*>?) {}
    }

    private class SimpleWatcher(val onChange: () -> Unit) : android.text.TextWatcher {
        override fun beforeTextChanged(s: CharSequence?, start: Int, count: Int, after: Int) {}
        override fun onTextChanged(s: CharSequence?, start: Int, before: Int, count: Int) { onChange() }
        override fun afterTextChanged(s: android.text.Editable?) {}
    }
}
