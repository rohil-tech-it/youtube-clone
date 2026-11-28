allprojects {
    repositories {
        google()
        mavenCentral()
    }
}

val newBuildDir: Directory =
    rootProject.layout.buildDirectory
        .dir("../../build")
        .get()

rootProject.layout.buildDirectory.value(newBuildDir)

subprojects {
    val newSubprojectBuildDir: Directory =
        newBuildDir.dir(project.name)

    project.layout.buildDirectory.value(newSubprojectBuildDir)
}

// Some plugins (for example file_picker) are still compiled against API 34/35,
// but flutter_plugin_android_lifecycle now requires 36 or later.
// This raises compileSdk to 36 only where it is lower, and never lowers it.
// It must stay ABOVE the evaluationDependsOn block below.
subprojects {
    afterEvaluate {
        val androidExt = extensions.findByName("android") ?: return@afterEvaluate
        try {
            val current = androidExt.javaClass
                .getMethod("getCompileSdk")
                .invoke(androidExt) as? Int
            if (current == null || current < 36) {
                androidExt.javaClass
                    .getMethod("setCompileSdk", Int::class.javaObjectType)
                    .invoke(androidExt, 36)
            }
        } catch (_: Exception) {
            // Plugin without a compileSdk property: leave it unchanged
        }
    }
}

subprojects {
    project.evaluationDependsOn(":app")
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}