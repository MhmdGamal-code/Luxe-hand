import java.util.Properties

plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

val releaseSigningPropertiesFile = rootProject.file("key.properties")
val releaseSigningProperties = Properties().apply {
    if (releaseSigningPropertiesFile.exists()) {
        releaseSigningPropertiesFile.inputStream().use(::load)
    }
}

val releaseStoreFile = releaseSigningProperties.getProperty("storeFile")?.let(::file)
val releaseKeyAlias = releaseSigningProperties.getProperty("keyAlias")
val releaseStorePassword = releaseSigningProperties.getProperty("storePassword")
val releaseKeyPassword = releaseSigningProperties.getProperty("keyPassword")

android {
    namespace = "com.example.luxe_hand"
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
        applicationId = "com.example.luxe_hand"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        create("release") {
            keyAlias = releaseKeyAlias
            keyPassword = releaseKeyPassword
            storeFile = releaseStoreFile
            storePassword = releaseStorePassword
        }
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName("release")
        }
    }
}

tasks.register("validateReleaseSigning") {
    doLast {
        val missingProperties = listOf(
            "storeFile" to releaseStoreFile,
            "keyAlias" to releaseKeyAlias,
            "storePassword" to releaseStorePassword,
            "keyPassword" to releaseKeyPassword,
        ).filter { (_, value) -> value == null || (value is String && value.isBlank()) }
            .map { (name, _) -> name }

        require(missingProperties.isEmpty()) {
            "Android release signing is not configured. Add ${releaseSigningPropertiesFile.path} with: storeFile, keyAlias, storePassword, and keyPassword."
        }
        require(releaseStoreFile?.isFile == true) {
            "Android release keystore was not found at the storeFile path in ${releaseSigningPropertiesFile.path}."
        }
    }
}

tasks.matching { it.name == "assembleRelease" || it.name == "bundleRelease" }.configureEach {
    dependsOn("validateReleaseSigning")
}

flutter {
    source = "../.."
}
