import com.android.build.api.variant.VariantOutputConfiguration
import org.gradle.api.tasks.compile.JavaCompile
import java.io.File
import java.io.FileInputStream
import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android Gradle plugin.
    id("dev.flutter.flutter-gradle-plugin")
}

// Release keeps the canonical id; development build types get their own ids
// so they install side by side instead of replacing a release install.
val baseApplicationId = "app.tithi.pro"

// ABI split digits for the *10 version-code scheme (fdroiddata !62619):
// final code = base * 10 + digit. x86_64 is 3 here (not Flutter's native
// 4) — the fdroiddata recipe's VercodeOperation must match these. The
// armeabi-v7a entry is kept for scheme completeness; no such build
// block is shipped (32-bit-only devices unsupported, as in GitHub).
val abiCodes = mapOf("armeabi-v7a" to 1, "arm64-v8a" to 2, "x86_64" to 3)

// F-Droid reproducible builds compile this module unsigned; F-Droid copies
// the signature from the published GitHub APK only after its rebuild is
// byte-identical (see docs/FDROID_REPRODUCIBLE_BUILD.md). The fdroiddata
// recipe passes -Ptithi.fdroid=true (FDROID_BUILD=true also works).
val fdroidBuild =
    providers.gradleProperty("tithi.fdroid").orNull == "true" ||
        System.getenv("FDROID_BUILD") == "true"

val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
if (keystorePropertiesFile.exists()) {
    keystoreProperties.load(FileInputStream(keystorePropertiesFile))
}

fun signingValue(propertyName: String, environmentName: String): String? {
    return (keystoreProperties[propertyName] as String?)?.takeIf { it.isNotBlank() }
        ?: System.getenv(environmentName)?.takeIf { it.isNotBlank() }
}

fun signingFile(path: String): File {
    val candidate = File(path)
    return if (candidate.isAbsolute) candidate else rootProject.file(path)
}

val releaseStoreFile = signingValue("storeFile", "TITHI_RELEASE_STORE_FILE")
val releaseStorePassword = signingValue("storePassword", "TITHI_RELEASE_STORE_PASSWORD")
val releaseKeyAlias = signingValue("keyAlias", "TITHI_RELEASE_KEY_ALIAS")
val releaseKeyPassword = signingValue("keyPassword", "TITHI_RELEASE_KEY_PASSWORD")

fun missingReleaseSigningValues(): List<String> {
    return buildList {
        if (releaseStoreFile == null) {
            add("storeFile or TITHI_RELEASE_STORE_FILE")
        } else if (!signingFile(releaseStoreFile).isFile) {
            add("existing keystore file at $releaseStoreFile")
        }
        if (releaseStorePassword == null) {
            add("storePassword or TITHI_RELEASE_STORE_PASSWORD")
        }
        if (releaseKeyAlias == null) {
            add("keyAlias or TITHI_RELEASE_KEY_ALIAS")
        }
        if (releaseKeyPassword == null) {
            add("keyPassword or TITHI_RELEASE_KEY_PASSWORD")
        }
    }
}

android {
    // Keep this a string literal: Flutter's tool parses the namespace with a
    // regex and cannot resolve a variable reference here.
    namespace = "app.tithi.pro"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
        isCoreLibraryDesugaringEnabled = true
    }

    defaultConfig {
        // Also a literal for the same reason (Flutter reads this too).
        applicationId = "app.tithi.pro"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        create("release") {
            releaseStoreFile?.let { storeFile = signingFile(it) }
            storePassword = releaseStorePassword
            keyAlias = releaseKeyAlias
            keyPassword = releaseKeyPassword
        }
    }

    // F-Droid: AGP otherwise writes a Google-encrypted "Dependency metadata"
    // block (0x504B4453) into the APK/AAB signing block for Play. Nobody but
    // Google can read it, and fdroid's scanner counts it as an extra
    // signing-block problem, failing fdroiddata's check-apk job. Keep it
    // out of both. Guarded by test/no_play_core_dependency_test.dart.
    dependenciesInfo {
        includeInApk = false
        includeInBundle = false
    }

    buildTypes {
        create("staging") {
            initWith(getByName("debug"))
            // Flutter 3.50 propagates applicationIdSuffix to native library
            // modules, which AGP correctly rejects for library projects.
            versionNameSuffix = "-staging"
            matchingFallbacks += listOf("debug")
        }

        release {
            // Enable R8/ProGuard code shrinking
            isMinifyEnabled = true
            isShrinkResources = true
            isDebuggable = false
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro"
            )
            // Unsigned only for the F-Droid verification rebuild; every other
            // release build must be signed (validateSigningRelease enforces it).
            if (!fdroidBuild) {
                signingConfig = signingConfigs.getByName("release")
            }

            ndk {
                debugSymbolLevel = "SYMBOL_TABLE"
            }
        }
    }

}

// APK output naming is configured through the public variant API in AGP 9.
androidComponents {
    onVariants { variant ->
        // Set the id on the variant itself instead of using build-type
        // applicationIdSuffix: Flutter copies app build types onto plugin
        // library modules with initWith(), and suffixes are invalid there.
        // The Kotlin namespace stays `app.tithi.pro`.
        when (variant.name) {
            "debug" -> variant.applicationId.set("$baseApplicationId.debug")
            "profile" -> variant.applicationId.set("$baseApplicationId.profile")
        }

        variant.outputs.forEach { output ->
            // ABI split scheme: override Flutter's *1000 split codes with
            // base * 10 + abiDigit. This callback is registered after the
            // Flutter plugin's (plugins block above), so it runs last and
            // output.versionCode already holds Flutter's encoded value
            // (flutterDigit * 1000 + base) — strip back to the base.
            // AGP 9's variant API has no FilterType enum or
            // ApplicationVariant.versionCode, hence the identifier match
            // against abiCodes and the division above.
            val abi =
                output.filters.firstOrNull { abiCodes.containsKey(it.identifier) }
                    ?.identifier
            val abiCode = abiCodes[abi]
            if (abiCode != null) {
                output.versionCode.set(output.versionCode.get() % 1000 * 10 + abiCode)
            }

            if (output.outputType == VariantOutputConfiguration.OutputType.SINGLE) {
                val outputName =
                    "tithi-${output.versionName.get()}+${output.versionCode.get()}-${variant.name}.apk"
                output.outputFileName.set(outputName)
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

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
    // No com.google.android.play:* Play Core libraries: they are proprietary,
    // nothing in the app references them (Flutter deferred components are not
    // used), and F-Droid rejects proprietary dependencies. Do not re-add.
}

// F-Droid: Flutter's embedding transitively pulls Google Play Core
// (deferred components / split install — com.google.android.play.core.*),
// which F-Droid's check-apk scanner rejects as a proprietary Google
// dependency. This app uses no deferred components and its Application
// class is plain android.app.Application, so drop the whole
// com.google.android.play group; those code paths are never reached.
// Exclusion (not just shrinking) is what removes the classes: R8 keeps
// referenced classes otherwise. See android/app/proguard-rules.pro
// (-dontwarn for the embedding's dangling references).
configurations.all {
    exclude(group = "com.google.android.play")
}

tasks.matching {
    it.name in setOf(
        "validateSigningRelease",
        "packageRelease",
        "bundleRelease",
    )
}.configureEach {
    doFirst {
        if (fdroidBuild) {
            return@doFirst
        }
        val missingValues = missingReleaseSigningValues()
        if (missingValues.isNotEmpty()) {
            throw GradleException(
                "Release signing is not configured. Add android/key.properties " +
                    "from android/key.properties.example or set the TITHI_RELEASE_* " +
                    "environment variables. Missing: ${missingValues.joinToString(", ")}"
            )
        }
    }
}

// Work around Gradle state tracking issue where AGP sometimes does not materialize
// manifest merger blame output for release variants.
tasks.matching { it.name == "processReleaseMainManifest" }.configureEach {
    doNotTrackState("manifest merger blame file can be absent in some AGP/Gradle combinations")
}

tasks.withType<JavaCompile>().configureEach {
    if (name == "compileReleaseJavaWithJavac") {
        doFirst {
            val registrantFile = file("src/main/java/io/flutter/plugins/GeneratedPluginRegistrant.java")

            if (registrantFile.exists()) {
                val filteredLines = registrantFile.readLines()
                    .filterNot { line -> line.contains("integration_test") }
                registrantFile.writeText(filteredLines.joinToString("\n"))
            }
        }
    }
}
