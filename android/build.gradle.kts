allprojects {
    repositories {
        google()
        mavenCentral()
    }
}

val newBuildDir: Directory = rootProject.layout.buildDirectory.dir("../../build").get()
rootProject.layout.buildDirectory.value(newBuildDir)

subprojects {
    val newSubprojectBuildDir: Directory = newBuildDir.dir(project.name)
    project.layout.buildDirectory.value(newSubprojectBuildDir)
    
    afterEvaluate {
        if (project.name != "app" && project.hasProperty("android")) {
            val android = project.extensions.findByName("android")
            if (android != null) {
                try {
                    val group = project.group.toString()
                    val namespace = if (group.isNotEmpty() && group.contains(".")) group else "com.plugin.${project.name.replace("-", "_")}"
                    val namespaceMethod = android.javaClass.getMethod("setNamespace", String::class.java)
                    namespaceMethod.invoke(android, namespace)
                } catch (e: Exception) {
                    // Ignore if setNamespace is not found or fails
                }
            }
        }
    }
}
subprojects {
    project.evaluationDependsOn(":app")
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}