import java.util.Properties
import java.util.Base64
import org.gradle.api.GradleException

plugins {
    id("com.android.application")
    // START: FlutterFire Configuration
    id("com.google.gms.google-services")
    // END: FlutterFire Configuration
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

val keystorePropertiesFile = rootProject.file("key.properties")
val keystoreProperties = Properties()
if (keystorePropertiesFile.isFile) {
    keystorePropertiesFile.inputStream().use { keystoreProperties.load(it) }
}

val officialRecoveryHost = "safra-travel-dz.vercel.app"
val flutterDefines = providers.gradleProperty("dart-defines").orNull.orEmpty()
    .split(',')
    .filter { it.isNotEmpty() }
    .map { String(Base64.getDecoder().decode(it), Charsets.UTF_8) }
    .associate { it.substringBefore('=') to it.substringAfter('=', "") }
val testRecoveryHost = flutterDefines["SAFRA_RECOVERY_TEST_HOST"]
if (testRecoveryHost != null) {
    val dnsHost = Regex("[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?(?:\\.[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?)*\\.[a-z]{2,63}")
    require(testRecoveryHost.length <= 253 && dnsHost.matches(testRecoveryHost) && testRecoveryHost != officialRecoveryHost) {
        "SAFRA_RECOVERY_TEST_HOST must be a separate staging hostname without a scheme, path, or port."
    }
    require(flutterDefines["SAFRA_API_URL"] == "http://127.0.0.1:8005/api/v1") {
        "An App Links staging build must use the isolated loopback API on port 8005."
    }
}

android {
    namespace = "com.safra.app"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    buildFeatures {
        resValues = true
    }

    compileOptions {
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.safra.app"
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
        // Match native plugin libraries to the single ABI Flutter compiles for.
        val singleFlutterAbi = when (providers.gradleProperty("target-platform").orNull) {
            "android-arm" -> "armeabi-v7a"
            "android-arm64" -> "arm64-v8a"
            "android-x64" -> "x86_64"
            else -> null
        }
        val splitPerAbi = providers.gradleProperty("split-per-abi").orNull.toBoolean()
        if (singleFlutterAbi != null && !splitPerAbi) {
            ndk {
                abiFilters.clear()
                abiFilters.add(singleFlutterAbi)
            }
        }
        val recoveryHost = testRecoveryHost ?: officialRecoveryHost
        manifestPlaceholders["safraRecoveryHost"] = recoveryHost
        resValue("string", "safra_recovery_host", recoveryHost)
        manifestPlaceholders["safraApplicationLabel"] =
            if (testRecoveryHost == null) "@string/app_name" else "Safra Recovery Test"
        manifestPlaceholders["safraNetworkSecurityConfig"] =
            if (testRecoveryHost == null) "@null" else "@xml/recovery_test_network_security"
    }

    signingConfigs {
        create("release") {
            keyAlias = keystoreProperties.getProperty("keyAlias")
            keyPassword = keystoreProperties.getProperty("keyPassword")
            storeFile = keystoreProperties.getProperty("storeFile")
                ?.takeIf { it.isNotBlank() }
                ?.let { file(it) }
            storePassword = keystoreProperties.getProperty("storePassword")
        }
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName("release")
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro"
            )
        }
    }
}

val verifyReleaseSigning by tasks.registering {
    doLast {
        val required = listOf("storeFile", "storePassword", "keyAlias", "keyPassword")
        val missing = required.filter { keystoreProperties.getProperty(it).isNullOrBlank() }
        if (missing.isNotEmpty()) {
            throw GradleException(
                "Release signing requires mobile/android/key.properties with: ${missing.joinToString()}. " +
                    "Copy key.properties.example and fill it in locally."
            )
        }

        val keystoreFile = file(keystoreProperties.getProperty("storeFile"))
        if (!keystoreFile.isFile) {
            throw GradleException("Release keystore not found: ${keystoreFile.absolutePath}")
        }
    }
}

tasks.matching { it.name == "preReleaseBuild" }.configureEach {
    dependsOn(verifyReleaseSigning)
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

flutter {
    source = "../.."
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}
