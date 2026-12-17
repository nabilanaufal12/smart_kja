import java.io.FileInputStream
import java.util.Properties
import org.gradle.api.GradleException

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

val keystorePropertiesFile = rootProject.file("key.properties")
val keystoreProperties = Properties()
if (keystorePropertiesFile.exists()) {
    keystoreProperties.load(FileInputStream(keystorePropertiesFile))
}

android {
    namespace = "com.smartkja.smart_kja"
    compileSdk = flutter.compileSdkVersion
    // ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.smartkja.smart_kja"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        create("release") {
            val alias = keystoreProperties.getProperty("keyAlias")?.trim()
            val kPass = keystoreProperties.getProperty("keyPassword")?.trim()
            val sFile = keystoreProperties.getProperty("storeFile")?.trim()
            val sPass = keystoreProperties.getProperty("storePassword")?.trim()
            if (keystorePropertiesFile.exists() &&
                !alias.isNullOrEmpty() &&
                !kPass.isNullOrEmpty() &&
                !sFile.isNullOrEmpty() &&
                !sPass.isNullOrEmpty()
            ) {
                keyAlias = alias
                keyPassword = kPass
                storeFile = file(sFile)
                storePassword = sPass
            }
        }
    }

    buildTypes {
        release {
            ndk {
                debugSymbolLevel = "NONE"
            }
            signingConfig = signingConfigs.getByName("release")
        }
    }

    packaging {
        jniLibs {
            // Hindari kegagalan task stripReleaseDebugSymbols jika NDK llvm-strip lokal tidak lengkap
            keepDebugSymbols.add("**/*.so")
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

flutter {
    source = "../.."
}

gradle.taskGraph.whenReady {
    val isReleaseTask = allTasks.any { task ->
        task.name.contains("Release", ignoreCase = false) &&
            (task.name.startsWith("assemble") ||
                task.name.startsWith("bundle") ||
                task.name.startsWith("package") ||
                task.name.startsWith("validateSigning"))
    }
    if (isReleaseTask) {
        if (!keystorePropertiesFile.exists()) {
            throw GradleException(
                "Release build dibatalkan: android/key.properties tidak ditemukan. " +
                    "Konfigurasikan keystore release sebelum membangun APK/AAB release."
            )
        }
        val requiredKeys = listOf("keyAlias", "keyPassword", "storeFile", "storePassword")
        val missingKeys = requiredKeys.filter { keystoreProperties.getProperty(it).isNullOrBlank() }
        if (missingKeys.isNotEmpty()) {
            throw GradleException(
                "Release build dibatalkan: properti signing berikut belum diisi di android/key.properties: " +
                    missingKeys.joinToString(", ")
            )
        }
        val resolvedStoreFile = file(keystoreProperties.getProperty("storeFile").trim())
        if (!resolvedStoreFile.exists()) {
            throw GradleException(
                "Release build dibatalkan: file keystore tidak ditemukan di ${resolvedStoreFile.absolutePath}"
            )
        }
    }
}
