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
    val newSubprojectBuildDir: Directory = newBuildDir.dir(project.name)
    project.layout.buildDirectory.value(newSubprojectBuildDir)
}

// Some plugins (file_picker, ...) are built against an older Android API than Flutter's
// own libraries need. Compile every plugin against API 36 so the build is accepted.
// This must stay ABOVE the evaluationDependsOn block below.
subprojects {
    afterEvaluate {
        val ext = extensions.findByName("android") ?: return@afterEvaluate
        val setter = ext.javaClass.methods.firstOrNull { it.name == "setCompileSdk" && it.parameterCount == 1 }
        if (setter != null) {
            setter.invoke(ext, 36)
        } else {
            ext.javaClass.methods
                .firstOrNull { it.name == "compileSdkVersion" && it.parameterTypes.singleOrNull() == Int::class.javaPrimitiveType }
                ?.invoke(ext, 36)
        }
    }
}

subprojects {
    project.evaluationDependsOn(":app")
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}