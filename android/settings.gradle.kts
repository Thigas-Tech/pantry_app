pluginManagement {
    val flutterSdkPath =
        run {
            // Nix dev shells export PANTRY_FLUTTER_SDK pointing at a writable
            // copy of the Flutter SDK (the /nix/store one is read-only and
            // Gradle needs to write into packages/flutter_tools/gradle).
            System.getenv("PANTRY_FLUTTER_SDK")?.let { return@run it }
            val properties = java.util.Properties()
            file("local.properties").inputStream().use { properties.load(it) }
            val flutterSdkPath = properties.getProperty("flutter.sdk")
            require(flutterSdkPath != null) { "flutter.sdk not set in local.properties" }
            flutterSdkPath
        }

    includeBuild("$flutterSdkPath/packages/flutter_tools/gradle")

    repositories {
        google()
        mavenCentral()
        gradlePluginPortal()
    }
}

plugins {
    id("dev.flutter.flutter-plugin-loader") version "1.0.0"
    id("com.android.application") version "8.11.1" apply false
    id("org.jetbrains.kotlin.android") version "2.2.20" apply false
}

include(":app")
