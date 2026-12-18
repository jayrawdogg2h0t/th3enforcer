package com.th3enforcer.app

import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.widget.Toast

object TermuxBridge {
    private const val TERMUX_PKG = "com.termux"
    private const val RUN_COMMAND_SERVICE = "com.termux.app.RunCommandService"
    private const val ACTION_RUN_COMMAND = "com.termux.RUN_COMMAND"
    private const val PERMISSION_RUN_COMMAND = "com.termux.permission.RUN_COMMAND"

    fun isTermuxInstalled(context: Context): Boolean {
        return try {
            context.packageManager.getPackageInfo(TERMUX_PKG, 0)
            true
        } catch (_: Exception) {
            false
        }
    }

    fun runInTermux(context: Context, command: String): Boolean {
        if (!isTermuxInstalled(context)) {
            Toast.makeText(context, context.getString(R.string.no_termux), Toast.LENGTH_LONG).show()
            // Open F-Droid page
            try {
                context.startActivity(Intent(Intent.ACTION_VIEW, Uri.parse("https://f-droid.org/en/packages/com.termux/")).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
            } catch (_: Exception) { }
            return false
        }
        return try {
            // Preferred: RUN_COMMAND service (background, needs permission)
            val intent = Intent(ACTION_RUN_COMMAND).apply {
                setClassName(TERMUX_PKG, RUN_COMMAND_SERVICE)
                putExtra("com.termux.RUN_COMMAND_PATH", "/data/data/com.termux/files/usr/bin/bash")
                putExtra("com.termux.RUN_COMMAND_ARGUMENTS", arrayOf("-lc", command))
                putExtra("com.termux.RUN_COMMAND_WORKDIR", "/data/data/com.termux/files/home")
                putExtra("com.termux.RUN_COMMAND_BACKGROUND", false)
                putExtra("com.termux.RUN_COMMAND_SESSION_ACTION", "0")
            }
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                context.startForegroundService(intent)
            } else {
                context.startService(intent)
            }
            Toast.makeText(context, context.getString(R.string.sent), Toast.LENGTH_SHORT).show()
            true
        } catch (se: SecurityException) {
            Toast.makeText(context, context.getString(R.string.termux_perm), Toast.LENGTH_LONG).show()
            // Fallback: open Termux with a terminal session intent if available
            openTermuxFallback(context, command)
            false
        } catch (_: Exception) {
            openTermuxFallback(context, command)
            false
        }
    }

    private fun openTermuxFallback(context: Context, command: String) {
        try {
            // Fallback: launch Termux main activity; user can paste command (copied separately).
            val launch = context.packageManager.getLaunchIntentForPackage(TERMUX_PKG)
            if (launch != null) {
                launch.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                context.startActivity(launch)
                Toast.makeText(context, "Opened Termux. Paste the copied command.", Toast.LENGTH_LONG).show()
            }
        } catch (_: Exception) { }
    }
}
