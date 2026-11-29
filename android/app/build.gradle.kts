import java.util.Properties
import java.security.KeyStore
import java.security.cert.X509Certificate

plugins {
    id("com.android.application")
    // Built-in Kotlin is disabled in gradle.properties; apply KGP explicitly.
    id("org.jetbrains.kotlin.android")
    id("dev.flutter.flutter-gradle-plugin")
}

// Never fall back to a debug key for a release build. The file is local-only;
// CI uses environment secrets and a temporary keystore outside the checkout.
val releaseProperties = Properties()
val releasePropertiesFile = rootProject.file("key.properties")
if (releasePropertiesFile.isFile) {
    releasePropertiesFile.inputStream().use { releaseProperties.load(it) }
}
fun signingValue(environment: String, property: String): String? =
    System.getenv(environment)?.takeIf { it.isNotBlank() }
        ?: releaseProperties.getProperty(property)?.takeIf { it.isNotBlank() }

val releaseStorePath = signingValue("ANDROID_KEYSTORE_PATH", "storeFile")
val releaseStorePassword = signingValue("ANDROID_KEYSTORE_PASSWORD", "storePassword")
val releaseKeyAlias = signingValue("ANDROID_KEY_ALIAS", "keyAlias")
val releaseKeyPassword = signingValue("ANDROID_KEY_PASSWORD", "keyPassword")
val releaseSigningReady = listOf(releaseStorePath, releaseStorePassword, releaseKeyAlias, releaseKeyPassword).all { it != null }
val releaseStore = releaseStorePath?.let { rootProject.file(it) }

// Covers direct assembleRelease/bundleRelease and custom tasks depending on
// release tasks. Debug builds remain usable without production credentials.
gradle.taskGraph.whenReady {
    if (allTasks.any { it.project == project && it.name.contains("Release", ignoreCase = true) }) {
        if (!releaseSigningReady || releaseStore?.isFile != true) {
            throw GradleException("RELEASE_SIGNING_REQUIRED: Configure a private release keystore using android/key.properties or ANDROID_* signing environment variables. Debug signing fallback is disabled. See docs/commercial/SIGNING_AR.md.")
        }
        val keyStore = KeyStore.getInstance(releaseStore!!, releaseStorePassword!!.toCharArray())
        if (!keyStore.isKeyEntry(releaseKeyAlias)) {
            throw GradleException("RELEASE_SIGNING_INVALID: The configured alias is not a private key entry.")
        }
        val certificate = keyStore.getCertificate(releaseKeyAlias) as? X509Certificate
            ?: throw GradleException("RELEASE_SIGNING_INVALID: Missing X509 signing certificate.")
        certificate.checkValidity()
        if (certificate.subjectX500Principal.name.replace(" ", "").contains("CN=AndroidDebug", ignoreCase = true)) {
            throw GradleException("RELEASE_SIGNING_DEBUG_KEY: Android's default debug certificate cannot sign a commercial release.")
        }
    }
}

android {
    namespace = "com.storedesk.pos"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = providers.gradleProperty("posApplicationId").orElse("com.storedesk.pos").get()
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (releaseSigningReady) {
            create("release") {
                storeFile = releaseStore
                storePassword = releaseStorePassword
                keyAlias = releaseKeyAlias
                keyPassword = releaseKeyPassword
            }
        }
    }

    buildTypes {
        release {
            signingConfig = if (releaseSigningReady) signingConfigs.getByName("release") else null
            isMinifyEnabled = true
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro"
            )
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
