import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

val signingFile = rootProject.file("key.properties")
val releaseKeys = Properties()
if (signingFile.isFile) {
    signingFile.inputStream().use { releaseKeys.load(it) }
}
val allowDebugSigning = providers.gradleProperty("hiredrill.debugSigning").orNull == "true"

android {
    signingConfigs {
        if (signingFile.isFile) {
            create("upload") {
                fun requiredKey(name: String): String =
                    requireNotNull(releaseKeys.getProperty(name)?.takeIf { it.isNotBlank() }) {
                        "Missing $name in android/key.properties"
                    }

                storeFile = rootProject.file(requiredKey("storeFile"))
                storePassword = requiredKey("storePassword")
                keyAlias = requiredKey("keyAlias")
                keyPassword = requiredKey("keyPassword")
            }
        }
    }

    namespace = "com.haradoni.hiredrill"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.haradoni.hiredrill"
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

    buildTypes {
        release {
            signingConfig = signingConfigs.findByName("upload")
                ?: if (allowDebugSigning) signingConfigs.getByName("debug") else null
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

// Prevent an unsigned bundle or APK from being mistaken for a store release.
tasks.register("verifyReleaseSigning") {
    doLast {
        check(signingFile.isFile || allowDebugSigning) {
            "Configure android/key.properties with an upload key before building an Android release."
        }
    }
}
tasks.matching { it.name == "preReleaseBuild" }.configureEach {
    dependsOn("verifyReleaseSigning")
}
