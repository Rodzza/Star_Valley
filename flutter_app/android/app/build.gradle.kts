plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.rodzza.stardew_notes"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // ID definitivo na Google Play: NÃO mude depois de publicar.
        applicationId = "com.rodzza.stvalleytracker"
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

    flavorDimensions += "canal"
    productFlavors {
        // APK de teste: outro ID e outro nome, para conviver com o app atual no mesmo celular.
        create("previa") {
            dimension = "canal"
            applicationIdSuffix = ".flutter"
            manifestPlaceholders["appLabel"] = "Notes Flutter"
            signingConfig = signingConfigs.getByName("debug")
        }
        // Versão da loja: ainda sem assinatura configurada, de propósito.
        create("loja") {
            dimension = "canal"
            manifestPlaceholders["appLabel"] = "Stardew Notes"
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
