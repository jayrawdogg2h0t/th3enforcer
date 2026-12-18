package com.th3enforcer.app

import android.content.Context
import org.json.JSONArray
import org.json.JSONObject
import java.io.BufferedReader

object ModuleRepo {
    fun loadModules(context: Context): List<ModuleDef> {
        val assetModules = loadFromAssets(context)
        val discovered = discoverFromPegilent(context)
        // Merge by id, discovered can add "data" modules
        val byId = linkedMapOf<String, ModuleDef>()
        assetModules.forEach { byId[it.id] = it }
        discovered.forEach { if (!byId.containsKey(it.id)) byId[it.id] = it }
        return byId.values.toList().sortedWith(compareBy({ it.category.lowercase() }, { it.name.lowercase() }))
    }

    private fun loadFromAssets(context: Context): List<ModuleDef> {
        val out = mutableListOf<ModuleDef>()
        val files = try { context.assets.list("modules")?.toList().orEmpty() } catch (_: Exception) { emptyList() }
        for (f in files) {
            if (!f.endsWith(".json")) continue
            try {
                val text = context.assets.open("modules/$f").bufferedReader().use(BufferedReader::readText)
                parseModule(JSONObject(text))?.let { out.add(it) }
            } catch (_: Exception) { }
        }
        return out
    }

    private fun parseModule(o: JSONObject): ModuleDef? {
        val id = o.optString("id").ifBlank { return null }
        val argsArr = o.optJSONArray("args") ?: JSONArray()
        val args = mutableListOf<ArgSpec>()
        for (i in 0 until argsArr.length()) {
            val a = argsArr.optJSONObject(i) ?: continue
            val optsArr = a.optJSONArray("options") ?: JSONArray()
            val opts = mutableListOf<String>()
            for (j in 0 until optsArr.length()) opts.add(optsArr.optString(j))
            args.add(
                ArgSpec(
                    key = a.optString("key"),
                    label = a.optString("label", a.optString("key")),
                    type = a.optString("type", "text"),
                    flag = a.optString("flag", ""),
                    placeholder = a.optString("placeholder", ""),
                    required = a.optBoolean("required", false),
                    options = opts,
                    default = a.optString("default", "")
                )
            )
        }
        return ModuleDef(
            id = id,
            name = o.optString("name", id),
            category = o.optString("category", "General"),
            description = o.optString("description", ""),
            exec = o.optString("exec", id),
            args = args
        )
    }

    /**
     * Reads $HOME/.pegilent or $HOME/.penligent (if accessible to app) and turns any JSON-ish
     * content into user-selectable modules. On Android this path is normally not directly readable,
     * but we still expose a "Data Source" module showing status and import instructions.
     */
    private fun discoverFromPegilent(context: Context): List<ModuleDef> {
        val homes = listOf("/data/data/com.termux/files/home/.pegilent", "/data/data/com.termux/files/home/.penligent")
        val existing = homes.filter { java.io.File(it).exists() }
        val status = if (existing.isEmpty()) {
            "No HOME/.pegilent or HOME/.penligent found (or not accessible). Place JSON module defs in Termux: ~/.pegilent/modules/*.json and they will be picked up by the Termux-side th3enforcer CLI."
        } else {
            val parts = existing.map { p ->
                val f = java.io.File(p)
                val count = f.listFiles()?.size ?: 0
                "$p (${count} entries)"
            }
            "Found: ${parts.joinToString("; ")}. Tip: add module JSON files under ~/.pegilent/modules/ for auto-discovery by Termux CLI."
        }

        val infoMod = ModuleDef(
            id = "pegilent-data-source",
            name = "Pegilent Data Source",
            category = "Data/ML",
            description = status,
            exec = "echo",
            args = listOf(
                ArgSpec(
                    key = "msg",
                    label = "Show status message",
                    type = "text",
                    flag = "",
                    placeholder = "Pegilent data source status",
                    default = "Pegilent data source scanned. See description above."
                )
            )
        )

        // Also provide a generic "ML data browser" module that runs in Termux to inspect common locations.
        val browser = ModuleDef(
            id = "pegilent-browser",
            name = "Data Browser (Termux)",
            category = "Data/ML",
            description = "Scans ~/.pegilent and ~/.penligent in Termux and prints a human-readable summary (files, sizes, JSON keys).",
            exec = "bash",
            args = listOf(
                ArgSpec(
                    key = "script",
                    label = "Scan command",
                    type = "select",
                    flag = "-lc",
                    options = listOf(
                        "ls -la ~/.pegilent ~/.penligent 2>/dev/null || true; echo '---'; find ~/.pegilent ~/.penligent -maxdepth 2 -type f 2>/dev/null | head -50",
                        "for d in ~/.pegilent ~/.penligent; do [ -d \"${'$'}d\" ] && echo \"== ${'$'}d\" && find \"${'$'}d\" -maxdepth 2 -type f -print -exec sh -c 'echo size: ${'$'}(wc -c < \"${'$'}1\") bytes' _ {} \\; ; done | head -80"
                    ),
                    default = "ls -la ~/.pegilent ~/.penligent 2>/dev/null || true; echo '---'; find ~/.pegilent ~/.penligent -maxdepth 2 -type f 2>/dev/null | head -50",
                    required = true
                )
            )
        )
        return listOf(infoMod, browser)
    }
}
