package com.qxyhappy.readingbook

import android.content.Intent
import android.content.pm.PackageInfo
import android.content.pm.PackageManager
import android.content.pm.Signature
import android.net.Uri
import android.os.Build
import android.provider.Settings
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.security.MessageDigest

class MainActivity : FlutterActivity() {
    private val channelName = "com.qxyhappy.readingbook/update"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "canInstallPackages" -> result.success(canInstallPackages())
                    "openInstallSettings" -> {
                        openInstallSettings()
                        result.success(null)
                    }

                    "supportedAbis" -> result.success(Build.SUPPORTED_ABIS.toList())
                    "sdkInt" -> result.success(Build.VERSION.SDK_INT)
                    "inspectApk" -> {
                        val path = call.argument<String>("path")
                        if (path == null) {
                            result.error("bad_args", "缺少安装包路径", null)
                        } else {
                            try {
                                result.success(inspectApk(path))
                            } catch (error: Exception) {
                                result.error("inspect_failed", error.message, null)
                            }
                        }
                    }

                    "installApk" -> {
                        val path = call.argument<String>("path")
                        if (path == null) {
                            result.error("bad_args", "缺少安装包路径", null)
                        } else {
                            try {
                                installApk(path)
                                result.success(null)
                            } catch (error: Exception) {
                                result.error("install_failed", error.message, null)
                            }
                        }
                    }

                    else -> result.notImplemented()
                }
            }
    }

    private fun canInstallPackages(): Boolean {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            packageManager.canRequestPackageInstalls()
        } else {
            true
        }
    }

    private fun openInstallSettings() {
        val packageUri = Uri.parse("package:$packageName")
        val intent = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Intent(Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES, packageUri)
        } else {
            Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, packageUri)
        }
        intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        try {
            startActivity(intent)
        } catch (_: Exception) {
            startActivity(
                Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, packageUri)
                    .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK),
            )
        }
    }

    private fun inspectApk(path: String): Map<String, Any> {
        val file = File(path)
        if (!file.exists()) {
            throw IllegalArgumentException("安装包不存在")
        }
        val flags = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            PackageManager.GET_SIGNING_CERTIFICATES
        } else {
            @Suppress("DEPRECATION")
            PackageManager.GET_SIGNATURES
        }
        val archive = packageInfo(path, flags)
            ?: throw IllegalArgumentException("无法解析安装包")
        val current = packageInfo(packageName, flags)
            ?: throw IllegalArgumentException("无法读取当前应用信息")
        val archiveDigest = signers(archive).firstOrNull()?.let { sha256(it.toByteArray()) }
        val currentDigest = signers(current).firstOrNull()?.let { sha256(it.toByteArray()) }
        val versionCode = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            archive.longVersionCode
        } else {
            @Suppress("DEPRECATION")
            archive.versionCode.toLong()
        }
        return mapOf(
            "packageName" to (archive.packageName ?: ""),
            "versionCode" to versionCode,
            "signatureMatches" to (archiveDigest != null && archiveDigest == currentDigest),
        )
    }

    private fun packageInfo(pathOrPackage: String, flags: Int): PackageInfo? {
        val isPath = pathOrPackage.contains('/')
        return if (Build.VERSION.SDK_INT >= 33) {
            val packageFlags = PackageManager.PackageInfoFlags.of(flags.toLong())
            if (isPath) {
                packageManager.getPackageArchiveInfo(pathOrPackage, packageFlags)
            } else {
                packageManager.getPackageInfo(pathOrPackage, packageFlags)
            }
        } else {
            @Suppress("DEPRECATION")
            if (isPath) {
                packageManager.getPackageArchiveInfo(pathOrPackage, flags)
            } else {
                packageManager.getPackageInfo(pathOrPackage, flags)
            }
        }
    }

    private fun signers(info: PackageInfo): Array<Signature> {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            val signingInfo = info.signingInfo
            signingInfo?.apkContentsSigners
                ?: signingInfo?.signingCertificateHistory
                ?: emptyArray()
        } else {
            @Suppress("DEPRECATION")
            info.signatures ?: emptyArray()
        }
    }

    private fun installApk(path: String) {
        val file = File(path)
        if (!file.exists()) {
            throw IllegalArgumentException("安装包不存在")
        }
        if (!canInstallPackages()) {
            throw IllegalStateException("未授予安装未知应用权限")
        }
        val uri = FileProvider.getUriForFile(this, "$packageName.fileprovider", file)
        val intent = Intent(Intent.ACTION_VIEW).apply {
            setDataAndType(uri, "application/vnd.android.package-archive")
            addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        }
        startActivity(intent)
    }

    private fun sha256(bytes: ByteArray): String {
        return MessageDigest.getInstance("SHA-256")
            .digest(bytes)
            .joinToString("") { "%02x".format(it.toInt() and 0xff) }
    }
}
