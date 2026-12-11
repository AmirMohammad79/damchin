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

subprojects {
    if (name != "app") {
        afterEvaluate {
            extensions.findByName("android")?.let { androidExt ->
                try {
                    val getCompileSdk = androidExt.javaClass.methods.firstOrNull {
                        it.name == "getCompileSdk" && it.parameterCount == 0
                    }
                    val currentSdk = getCompileSdk?.invoke(androidExt) as? Int
                    if (currentSdk == null || currentSdk < 36) {
                        val setCompileSdk = androidExt.javaClass.methods.firstOrNull {
                            it.name == "setCompileSdk" &&
                                    it.parameterCount == 1 &&
                                    (it.parameterTypes[0] == Int::class.java ||
                                            it.parameterTypes[0] == Int::class.javaObjectType)
                        }
                        if (setCompileSdk != null) {
                            setCompileSdk.invoke(androidExt, 36)
                        } else {
                            val compileSdkVersion = androidExt.javaClass.methods.firstOrNull {
                                it.name == "compileSdkVersion" &&
                                        it.parameterCount == 1 &&
                                        it.parameterTypes[0] == Int::class.java
                            }
                            compileSdkVersion?.invoke(androidExt, 36)
                        }
                    }
                } catch (e: Exception) {
                    // نادیده گرفتن زیرپروژه‌هایی که ماژول اندروید نیستند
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