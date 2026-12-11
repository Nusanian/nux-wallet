import java.io.File

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
    // Firebase (Fase 3): baca google-services.json.
    id("com.google.gms.google-services")
}

// Penandatanganan rilis dibaca dari environment: di CI, workflow mengisi
// RELEASE_KEYSTORE_PATH (file hasil decode GitHub Secrets di runner) beserta
// password dan alias-nya. Tanpa env itu (build lokal), rilis memakai signing
// debug seperti sebelumnya.
val jalurKeystoreRilis = System.getenv("RELEASE_KEYSTORE_PATH")
val pakaiSigningRilis =
    jalurKeystoreRilis != null && File(jalurKeystoreRilis).exists()

android {
    namespace = "com.example.nux_wallet"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.example.nux_wallet"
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
        if (pakaiSigningRilis) {
            create("release") {
                storeFile = file(jalurKeystoreRilis!!)
                storePassword = System.getenv("RELEASE_KEYSTORE_PASSWORD")
                keyAlias = System.getenv("RELEASE_KEY_ALIAS")
                keyPassword = System.getenv("RELEASE_KEY_PASSWORD")
            }
        }
    }

    buildTypes {
        release {
            // Di CI memakai keystore release tetap dari Secrets (identitas
            // update permanen); di lokal tanpa env, jatuh ke debug.
            signingConfig = if (pakaiSigningRilis) {
                signingConfigs.getByName("release")
            } else {
                signingConfigs.getByName("debug")
            }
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
