import org.gradle.api.tasks.compile.JavaCompile
import org.gradle.api.JavaVersion
import org.gradle.api.file.Directory

plugins {
    // Pastikan plugin Android dan Kotlin sudah terdefinisi di project root, jangan di sini.
}

subprojects {
    tasks.withType<JavaCompile>().configureEach {
        sourceCompatibility = org.gradle.api.JavaVersion.VERSION_11.toString()
        targetCompatibility = org.gradle.api.JavaVersion.VERSION_11.toString()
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

subprojects {
    project.evaluationDependsOn(":app")
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
