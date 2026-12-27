package com.th3enforcer.app

import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.widget.Toast
import android.app.PendingIntent
import android.content.pm.PackageManager
import java.util.concurrent.ConcurrentHashMap
import java.util.concurrent.atomic.AtomicInteger

data class TermuxCommandResult(
    val stdout: String,
    val stderr: String,
    val exitCode: Int,
    val error: String?
)

object TermuxBridge {
    private const val TERMUX_PKG = "com.termux"
    private const val TERMUX_API_PKG = "com.termux.api"
    private const val RUN_COMMAND_SERVICE = "com.termux.app.RunCommandService"
    private const val ACTION_RUN_COMMAND = "com.termux.RUN_COMMAND"
    private const val PERMISSION_RUN_COMMAND = "com.termux.permission.RUN_COMMAND"
    private const val EXTRA_COMMAND_PATH = "com.termux.RUN_COMMAND_PATH"
    private const val EXTRA_ARGUMENTS = "com.termux.RUN_COMMAND_ARGUMENTS"
    private const val EXTRA_WORKDIR = "com.termux.RUN_COMMAND_WORKDIR"
    private const val EXTRA_BACKGROUND = "com.termux.RUN_COMMAND_BACKGROUND"
    private const val EXTRA_PENDING_INTENT = "com.termux.RUN_COMMAND_PENDING_INTENT"
    private const val EXTRA_RESULT_BUNDLE = "result"
    private const val EXTRA_STDOUT = "stdout"
    private const val EXTRA_STDERR = "stderr"
    private const val EXTRA_EXIT_CODE = "exitCode"
    private const val EXTRA_ERROR = "err"
    private const val EXTRA_ERROR_MESSAGE = "errmsg"
    private const val EXTRA_EXECUTION_ID = "th3enforcer.execution_id"
    private const val TERMUX_SUCCESS = -1

    private val nextExecutionId = AtomicInteger(1)
    private val resultCallbacks =
        ConcurrentHashMap<Int, (TermuxCommandResult) -> Unit>()

    fun isTermuxInstalled(context: Context): Boolean {
        return try {
            context.packageManager.getPackageInfo(TERMUX_PKG, 0)
            true
        } catch (_: Exception) {
            false
        }
    }

    fun isTermuxApiInstalled(context: Context): Boolean =
        try {
            context.packageManager.getPackageInfo(TERMUX_API_PKG, 0)
            true
        } catch (_: PackageManager.NameNotFoundException) {
            false
        }

    fun runInTermuxWithResult(
        context: Context,
        commandPath: String,
        arguments: Array<String>,
        onResult: (TermuxCommandResult) -> Unit
    ): Boolean {
        if (!isTermuxInstalled(context) || !isTermuxApiInstalled(context)) return false

        val executionId = nextExecutionId.getAndIncrement()
        resultCallbacks[executionId] = onResult
        val resultIntent = Intent(context, TermuxCommandResultReceiver::class.java)
            .putExtra(EXTRA_EXECUTION_ID, executionId)
        val pendingIntent = PendingIntent.getBroadcast(
            context,
            executionId,
            resultIntent,
            PendingIntent.FLAG_ONE_SHOT or PendingIntent.FLAG_MUTABLE
        )
        val intent = Intent(ACTION_RUN_COMMAND).apply {
            setClassName(TERMUX_PKG, RUN_COMMAND_SERVICE)
            putExtra(EXTRA_COMMAND_PATH, commandPath)
            putExtra(EXTRA_ARGUMENTS, arguments)
            putExtra(EXTRA_WORKDIR, "/data/data/com.termux/files/home")
            putExtra(EXTRA_BACKGROUND, true)
            putExtra(EXTRA_PENDING_INTENT, pendingIntent)
        }

        return try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                context.startForegroundService(intent)
            } else {
                context.startService(intent)
            }
            true
        } catch (_: SecurityException) {
            resultCallbacks.remove(executionId)
            false
        } catch (_: IllegalStateException) {
            resultCallbacks.remove(executionId)
            false
        }
    }

    internal fun deliverCommandResult(intent: Intent) {
        val executionId = intent.getIntExtra(EXTRA_EXECUTION_ID, 0)
        val callback = resultCallbacks.remove(executionId) ?: return
        val bundle = intent.getBundleExtra(EXTRA_RESULT_BUNDLE)
        if (bundle == null) {
            callback(TermuxCommandResult("", "", -1, "Termux returned no command result"))
            return
        }

        val internalError = bundle.getInt(EXTRA_ERROR, TERMUX_SUCCESS)
        val error = if (internalError != TERMUX_SUCCESS) {
            bundle.getString(EXTRA_ERROR_MESSAGE) ?: "Termux could not start the command"
        } else {
            null
        }
        callback(
            TermuxCommandResult(
                stdout = bundle.getString(EXTRA_STDOUT).orEmpty(),
                stderr = bundle.getString(EXTRA_STDERR).orEmpty(),
                exitCode = bundle.getInt(EXTRA_EXIT_CODE, -1),
                error = error
            )
        )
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
