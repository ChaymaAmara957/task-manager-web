STAGE_STATUS = [:]
RUNTIME_VERSIONS = ['1.28']

def mark(String status) {
    STAGE_STATUS[env.STAGE_NAME] = status
}

def runLogged(String command, String logFile) {
    bat """
${command} > "${logFile}" 2>&1
set RC=%ERRORLEVEL%
type "${logFile}"
exit /b %RC%
"""
}

def forEachRuntime(Closure body) {
    def branches = [:]
    for (v in RUNTIME_VERSIONS) {
        def rv = v
        branches["Nginx ${rv}"] = { body(rv) }
    }
    parallel branches
}

def imageTag(String rv)      { return "task-manager-web:${env.APP_VERSION}-nginx${rv}" }
def containerName(String rv) { return "tmw-${env.BUILD_TAG}-nginx${rv.replace('.', '')}" }

def dockerCleanup() {
    for (v in RUNTIME_VERSIONS) {
        bat "if exist reports docker logs ${containerName(v)} > reports\\container-nginx${v}.log 2>&1 || exit /b 0"
        bat "docker rm -f ${containerName(v)} 2>nul || exit /b 0"
    }
    bat "docker network rm ${env.NET_NAME} 2>nul || exit /b 0"
    if (env.PIPELINE_TYPE == 'PR') {
        for (v in RUNTIME_VERSIONS) {
            bat "docker rmi ${imageTag(v)} 2>nul || exit /b 0"
        }
    }
}

def writeReport() {
    def order = ['Checkout', 'Setup', 'Build', 'Run Docker', 'Smoke Test', 'Archive Artifacts', 'Cleanup']
    def lines = []
    lines << '================ RAPPORT DE PIPELINE ================'
    lines << "Pipeline       : ${env.PIPELINE_TYPE ?: '?'}  (${env.JOB_NAME} #${env.BUILD_NUMBER})"
    lines << "Reference Git  : ${env.GIT_REF ?: '?'}"
    lines << "Commit         : ${env.GIT_COMMIT_SHORT ?: '?'}"
    lines << "Version        : ${env.APP_VERSION ?: '?'}"
    lines << "Nginx          : ${RUNTIME_VERSIONS.join(', ')}"
    lines << "Date           : ${new Date().toString()}"
    lines << '-----------------------------------------------------'
    for (s in order) {
        lines << "${s.padRight(20)} : ${STAGE_STATUS[s] ?: 'SKIPPED'}"
    }
    lines << '-----------------------------------------------------'
    lines << "RESULTAT GLOBAL : ${currentBuild.currentResult == 'SUCCESS' ? 'PASSED' : 'FAILED'}"
    lines << '====================================================='
    def text = lines.join('\r\n')
    writeFile file: 'reports/pipeline_report.txt', text: text
    echo text
}

pipeline {
    agent any

    options {
        timestamps()
        timeout(time: 20, unit: 'MINUTES')
        disableConcurrentBuilds()
        buildDiscarder(logRotator(numToKeepStr: '20'))
        skipDefaultCheckout(true)
    }

    stages {

        stage('Checkout') {
            steps {
                script {
                    def scmVars = checkout scm
                    env.GIT_REF = scmVars.GIT_BRANCH ?: ''
                    env.GIT_COMMIT_SHORT = (scmVars.GIT_COMMIT ?: 'unknown000').substring(0, 7)
                    echo "Reference : ${env.GIT_REF} (commit ${env.GIT_COMMIT_SHORT})"
                }
            }
            post { success { script { mark('PASSED') } }
                   failure { script { mark('FAILED') } } }
        }

        stage('Setup') {
            steps {
                script {
                    def ref = env.GIT_REF
                    if (ref.contains('tags/')) {
                        env.PIPELINE_TYPE = 'RELEASE'
                        def tag = ref.substring(ref.lastIndexOf('/') + 1)
                        if (!tag.matches(/v\d+\.\d+\.\d+/)) {
                            error "Tag '${tag}' invalide : format attendu vX.Y.Z"
                        }
                        env.APP_VERSION = tag.substring(1)
                        RUNTIME_VERSIONS = ['1.27', '1.28']
                    } else if (ref.contains('pr/')) {
                        env.PIPELINE_TYPE = 'PR'
                        env.APP_VERSION = "pr-${ref.substring(ref.lastIndexOf('/') + 1)}-b${env.BUILD_NUMBER}"
                    } else {
                        env.PIPELINE_TYPE = 'DEV'
                        env.APP_VERSION = "dev-b${env.BUILD_NUMBER}"
                    }
                    env.NET_NAME = "tmw-net-${env.BUILD_TAG}"
                    currentBuild.displayName = "#${env.BUILD_NUMBER} ${env.PIPELINE_TYPE} ${env.APP_VERSION}"
                    echo "Type de pipeline : ${env.PIPELINE_TYPE}"
                    echo "Version          : ${env.APP_VERSION}"
                    echo "Nginx            : ${RUNTIME_VERSIONS.join(', ')}"
                }
                bat 'if exist reports rmdir /s /q reports'
                bat 'mkdir reports'
                writeFile file: 'reports/version.txt', text:
                    "version=${env.APP_VERSION}\r\npipeline=${env.PIPELINE_TYPE}\r\ngit_ref=${env.GIT_REF}\r\ncommit=${env.GIT_COMMIT_SHORT}\r\nbuild=${env.BUILD_NUMBER}\r\nnginx=${RUNTIME_VERSIONS.join(',')}\r\n"
                bat 'docker version --format "Docker Engine {{.Server.Version}}"'
                bat "docker network create ${env.NET_NAME}"
            }
            post { success { script { mark('PASSED') } }
                   failure { script { mark('FAILED') } } }
        }

        stage('Build') {
            steps {
                script {
                    forEachRuntime { rv ->
                        runLogged("docker build --build-arg NGINX_VERSION=${rv} --build-arg APP_VERSION=${env.APP_VERSION} -t ${imageTag(rv)} .",
                                  "reports\\build-nginx${rv}.log")
                    }
                }
            }
            post { success { script { mark('PASSED') } }
                   failure { script { mark('FAILED') } } }
        }

        stage('Run Docker') {
            steps {
                script {
                    forEachRuntime { rv ->
                        def name = containerName(rv)
                        bat "docker run -d --name ${name} --network ${env.NET_NAME} ${imageTag(rv)}"
                        bat "docker inspect -f \"Container ${name} running={{.State.Running}}\" ${name}"
                    }
                }
            }
            post { success { script { mark('PASSED') } }
                   failure { script { mark('FAILED') } } }
        }

        stage('Smoke Test') {
            steps {
                script {
                    forEachRuntime { rv ->
                        def name = containerName(rv)
                        runLogged("type tests\\smoke_test.sh | docker run --rm -i --network ${env.NET_NAME} --entrypoint sh curlimages/curl -c \"tr -d '\\r' | sh -s http://${name}\"",
                                  "reports\\smoke-nginx${rv}.txt")
                    }
                }
            }
            post { success { script { mark('PASSED') } }
                   failure { script { mark('FAILED') } } }
        }

        stage('Archive Artifacts') {
            steps {
                archiveArtifacts artifacts: 'reports/**', fingerprint: true
            }
            post { success { script { mark('PASSED') } }
                   failure { script { mark('FAILED') } } }
        }

        stage('Cleanup') {
            steps {
                script { dockerCleanup() }
            }
            post { success { script { mark('PASSED') } }
                   failure { script { mark('FAILED') } } }
        }
    }

    post {
        always {
            script {
                if (currentBuild.currentResult != 'SUCCESS') { dockerCleanup() }
                writeReport()
            }
            archiveArtifacts artifacts: 'reports/**', allowEmptyArchive: true
        }
        success { echo 'PIPELINE : PASSED' }
        failure { echo 'PIPELINE : FAILED' }
    }
}
