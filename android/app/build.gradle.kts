import java.awt.AlphaComposite
import java.awt.Color
import java.awt.RenderingHints
import java.awt.geom.RoundRectangle2D
import java.awt.image.BufferedImage
import java.io.ByteArrayInputStream
import java.io.FileInputStream
import java.util.Base64
import java.util.Properties
import javax.imageio.ImageIO

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Release signing key: written by the GitHub build from secrets (android/key.properties + app/upload.jks).
// Without it the build falls back to a temporary debug key.
val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
if (keystorePropertiesFile.exists()) {
    keystoreProperties.load(FileInputStream(keystorePropertiesFile))
}

// ---- App icon -------------------------------------------------------------------
// The icon artwork is kept as text (icon/icon_source.b64, a JPEG) and every launcher
// icon size is drawn from it here, before the build. Output: build/generated/ncs_icon/res
val iconResDir: File = layout.buildDirectory.dir("generated/ncs_icon/res").get().asFile

fun smoothGraphics(g: java.awt.Graphics2D) {
    g.setRenderingHint(RenderingHints.KEY_INTERPOLATION, RenderingHints.VALUE_INTERPOLATION_BICUBIC)
    g.setRenderingHint(RenderingHints.KEY_RENDERING, RenderingHints.VALUE_RENDER_QUALITY)
    g.setRenderingHint(RenderingHints.KEY_ANTIALIASING, RenderingHints.VALUE_ANTIALIAS_ON)
}

/** high quality resize (halves step by step when making it much smaller) */
fun resizeIcon(src: BufferedImage, size: Int): BufferedImage {
    var img = src
    var w = img.width
    while (w / 2 >= size) {
        w /= 2
        val next = BufferedImage(w, w, BufferedImage.TYPE_INT_RGB)
        val g = next.createGraphics(); smoothGraphics(g); g.drawImage(img, 0, 0, w, w, null); g.dispose()
        img = next
    }
    val out = BufferedImage(size, size, BufferedImage.TYPE_INT_RGB)
    val g = out.createGraphics(); smoothGraphics(g); g.drawImage(img, 0, 0, size, size, null); g.dispose()
    return out
}

fun makeLauncherIcons() {
    System.setProperty("java.awt.headless", "true")
    val src = file("icon/icon_source.b64")
    if (!src.exists()) return
    val art = ImageIO.read(ByteArrayInputStream(Base64.getMimeDecoder().decode(src.readText().trim())))
        ?: throw GradleException("icon/icon_source.b64 is not a readable image")
    val densities = linkedMapOf("mdpi" to 1.0, "hdpi" to 1.5, "xhdpi" to 2.0, "xxhdpi" to 3.0, "xxxhdpi" to 4.0)
    for ((name, scale) in densities) {
        val dir = File(iconResDir, "mipmap-$name")
        dir.mkdirs()

        // older phones: rounded square
        val n = Math.round(48 * scale).toInt()
        val pad = Math.round(n * 0.04).toInt()
        val inner = n - 2 * pad
        val legacy = BufferedImage(n, n, BufferedImage.TYPE_INT_ARGB)
        var g = legacy.createGraphics(); smoothGraphics(g)
        g.color = Color.WHITE
        g.fill(RoundRectangle2D.Double(pad.toDouble(), pad.toDouble(), inner.toDouble(), inner.toDouble(), inner * 0.4, inner * 0.4))
        g.composite = AlphaComposite.SrcIn
        g.drawImage(resizeIcon(art, inner), pad, pad, null)
        g.dispose()
        ImageIO.write(legacy, "png", File(dir, "ic_launcher.png"))

        // Android 8+: 108dp layers, the phone shows the middle 72dp in its own shape
        val layer = Math.round(108 * scale).toInt()
        val background = BufferedImage(layer, layer, BufferedImage.TYPE_INT_RGB)
        g = background.createGraphics(); smoothGraphics(g)
        g.drawImage(resizeIcon(art, 8), 0, 0, layer, layer, null) // soft colours of the artwork
        g.dispose()
        ImageIO.write(background, "png", File(dir, "ic_launcher_background.png"))

        val a = Math.round(76 * scale).toInt()
        val foreground = BufferedImage(layer, layer, BufferedImage.TYPE_INT_ARGB)
        g = foreground.createGraphics(); smoothGraphics(g)
        g.drawImage(resizeIcon(art, a), (layer - a) / 2, (layer - a) / 2, null)
        g.dispose()
        ImageIO.write(foreground, "png", File(dir, "ic_launcher_foreground.png"))
    }
}
makeLauncherIcons()

android {
    namespace = "com.meetcross.nepalichristiansongs"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.meetcross.nepalichristiansongs"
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

    signingConfigs {
        create("release") {
            if (keystorePropertiesFile.exists()) {
                keyAlias = keystoreProperties["keyAlias"] as String
                keyPassword = keystoreProperties["keyPassword"] as String
                storeFile = file(keystoreProperties["storeFile"] as String)
                storePassword = keystoreProperties["storePassword"] as String
            }
        }
    }

    sourceSets {
        getByName("main") {
            res.srcDir(iconResDir)
        }
    }

    buildTypes {
        release {
            // Same key for every build, so new test builds install over the old one.
            signingConfig = if (keystorePropertiesFile.exists()) signingConfigs.getByName("release") else signingConfigs.getByName("debug")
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
