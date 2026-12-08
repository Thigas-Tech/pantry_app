import java.util.Properties

plugins {
    id("com.android.application")
    id("org.jetbrains.kotlin.android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Release signing configuration — reads from android/key.properties.
// Falls back to debug signing if the file does not exist (e.g. local dev).
val keystorePropertiesFile = rootProject.file("key.properties")
val keystoreProperties = Properties()
if (keystorePropertiesFile.exists()) {
    keystoreProperties.load(keystorePropertiesFile.inputStream())
}

android {
    namespace = "com.thigas_tech.pantry_app"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = "29.0.14206865" // NDK shipped by the Nix Android SDK
    buildToolsVersion = "37.0.0" // build-tools shipped by the Nix Android SDK

    compileOptions {
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.thigas_tech.pantry_app"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        // AdMob app ID: public value from a gradle property or env var
        // (CI passes -PadMobAppId=... for release). Debug builds fall back to
        // Google's official test app ID so ads never run against production.
        val adMobAppId =
            (project.findProperty("adMobAppId") as String?)
                ?: System.getenv("ADMOB_APP_ID")
                ?: "ca-app-pub-3940256099942544~3347511713"
        manifestPlaceholders["adMobAppId"] = adMobAppId
    }

    buildTypes {
        release {
            signingConfig = if (keystorePropertiesFile.exists()) {
                signingConfigs.create("release") {
                    keyAlias = keystoreProperties.getProperty("keyAlias", "upload")
                    keyPassword = keystoreProperties.getProperty("keyPassword", "")
                    storeFile = rootProject.file(
                        keystoreProperties.getProperty("storeFile", "upload-keystore.jks")
                    )
                    storePassword = keystoreProperties.getProperty("storePassword", "")
                }
            } else {
                signingConfigs.getByName("debug")
            }
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro"
            )
        }
    }
}
dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.5")
}

tasks.withType<org.jetbrains.kotlin.gradle.tasks.KotlinCompile>().configureEach {
    compilerOptions.jvmTarget.set(org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17)
}

flutter {
    source = "../.."
}
