plugins {
    id("com.android.application")
    kotlin("android")
    id("com.google.gms.google-services") // Firebase plugin
}

android {
    namespace = "com.example.lifelink_plus" // Your package name
    compileSdk = 34

    defaultConfig {
        applicationId = "com.example.lifelink_plus"
        minSdk = 21
        targetSdk = 34
        versionCode = 1
        versionName = "1.0.0"
    }

    buildTypes {
        release {
            isMinifyEnabled = false
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro"
            )
        }
    }
}

dependencies {
    implementation("org.jetbrains.kotlin:kotlin-stdlib:1.9.0")

    // Firebase BoM (ensures compatible versions)
    implementation(platform("com.google.firebase:firebase-bom:34.7.0"))

    // Firebase SDKs you need
    implementation("com.google.firebase:firebase-auth")
    implementation("com.google.firebase:firebase-firestore")
}

// Google Services plugin is applied via plugins block, no need to repeat apply()
