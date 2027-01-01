plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

val betaStoreFile = providers.environmentVariable("BETA_KEYSTORE_PATH").orNull
val betaStorePassword = providers.environmentVariable("BETA_KEYSTORE_PASSWORD").orNull
val betaKeyAlias = providers.environmentVariable("BETA_KEY_ALIAS").orNull
val betaKeyPassword = providers.environmentVariable("BETA_KEY_PASSWORD").orNull
val betaSigningValues = listOf(
    betaStoreFile,
    betaStorePassword,
    betaKeyAlias,
    betaKeyPassword,
)
val betaSigningConfigured = betaSigningValues.all { !it.isNullOrBlank() }
val releaseTaskRequested = gradle.startParameter.taskNames.any {
    it.contains("release", ignoreCase = true)
}

if (betaSigningValues.any { !it.isNullOrBlank() } && !betaSigningConfigured) {
    throw GradleException(
        "Set BETA_KEYSTORE_PATH, BETA_KEYSTORE_PASSWORD, BETA_KEY_ALIAS, and BETA_KEY_PASSWORD together.",
    )
}
if (releaseTaskRequested && !betaSigningConfigured) {
    throw GradleException(
        "Release APKs must be signed. Configure the beta signing environment variables; never use the debug key.",
    )
}

android {
    namespace = "com.safarbag.safarbag_mobile"
    compileSdk = 37
    ndkVersion = flutter.ndkVersion

    compileOptions {
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.safarbag.safarbag_mobile"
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

    if (betaSigningConfigured) {
        signingConfigs {
            create("beta") {
                storeFile = file(requireNotNull(betaStoreFile))
                storePassword = requireNotNull(betaStorePassword)
                keyAlias = requireNotNull(betaKeyAlias)
                keyPassword = requireNotNull(betaKeyPassword)
            }
        }
    }

    buildTypes {
        release {
            if (betaSigningConfigured) {
                signingConfig = signingConfigs.getByName("beta")
            }
        }
    }
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
    implementation("com.stripe:connect:24.3.0")
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

flutter {
    source = "../.."
}
