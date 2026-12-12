pluginManagement {
    val flutterSdkPath =
        run {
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
    id("com.android.application") version "9.1.0" apply false
    id("org.jetbrains.kotlin.android") version "2.4.0" apply false
}

include(":app")

gradle.beforeProject {
    if (path == ":android_file_picker") {
        // The picker declares an older buildscript toolchain than the app.
        // Keep its Kotlin DSL on the same AGP and Kotlin classpath.
        buildscript.configurations.named("classpath") {
            resolutionStrategy.force(
                "com.android.tools.build:gradle:9.1.0",
                "org.jetbrains.kotlin:kotlin-gradle-plugin:2.4.0",
            )
        }
    }
}

gradle.projectsEvaluated {
    rootProject.subprojects {
        // Kotlin's incremental cache cannot relativize plugin sources on another drive.
        if (projectDir.toPath().root != rootProject.projectDir.toPath().root) {
            tasks.withType<org.jetbrains.kotlin.gradle.tasks.KotlinCompile>().configureEach {
                incremental = false
            }
        }
    }
}
