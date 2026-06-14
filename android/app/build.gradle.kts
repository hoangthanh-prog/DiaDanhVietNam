import java.util.Properties
import java.util.Base64

plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

val localProperties = Properties()
val localPropertiesFile = rootProject.file("local.properties")
if (localPropertiesFile.exists()) {
    localPropertiesFile.inputStream().use { localProperties.load(it) }
}

fun flutterDartDefines(): Map<String, String> {
    val dartDefines = project.findProperty("dart-defines") as String? ?: return emptyMap()
    if (dartDefines.isBlank()) return emptyMap()

    return dartDefines.split(",").mapNotNull { encoded ->
        try {
            val decoded = String(Base64.getDecoder().decode(encoded), Charsets.UTF_8)
            val separatorIndex = decoded.indexOf("=")
            if (separatorIndex <= 0) {
                null
            } else {
                decoded.substring(0, separatorIndex) to decoded.substring(separatorIndex + 1)
            }
        } catch (_: IllegalArgumentException) {
            null
        }
    }.toMap()
}

val dartDefines = flutterDartDefines()

android {
    namespace = "com.example.dia_danh_vietnam"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_17.toString()
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.example.dia_danh_vietnam"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        manifestPlaceholders["GOOGLE_MAPS_API_KEY"] =
            dartDefines["GOOGLE_MAPS_API_KEY"]
                ?: localProperties.getProperty("GOOGLE_MAPS_API_KEY", "")
    }

    buildTypes {
        release {
            // TODO: Add your own signing config for the release build.
            // Signing with the debug keys for now, so `flutter run --release` works.
            signingConfig = signingConfigs.getByName("debug")
        }
    }
}

flutter {
    source = "../.."
}
