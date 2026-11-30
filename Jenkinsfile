def eachNginx(body) {
    def jobs = [:]
    for (v in env.NGINX.split(',')) {
        def n = v
        jobs["Nginx ${n}"] = { body(n) }
    }
    parallel jobs
}

def run(cmd, log) {
    bat """
${cmd} > ${log} 2>&1
set RC=%ERRORLEVEL%
type ${log}
exit /b %RC%
"""
}

pipeline {
    agent any
    options { skipDefaultCheckout(true) }

    stages {

        stage('Checkout') {
            steps {
                script {
                    def git = checkout scm
                    env.REF = git.GIT_BRANCH
                    env.COMMIT = git.GIT_COMMIT.substring(0, 7)
                }
            }
        }

        stage('Setup') {
            steps {
                script {
                    if (env.REF.contains('tags/v')) {
                        env.TYPE = 'RELEASE'
                        env.VERSION = env.REF.substring(env.REF.lastIndexOf('/v') + 2)
                        env.NGINX = '1.27,1.28'
                    } else if (env.REF.contains('pr/')) {
                        env.TYPE = 'PR'
                        env.VERSION = "pr-${env.BUILD_NUMBER}"
                        env.NGINX = '1.28'
                    } else {
                        env.TYPE = 'DEV'
                        env.VERSION = "dev-${env.BUILD_NUMBER}"
                        env.NGINX = '1.28'
                    }
                    env.NET = "net-${env.BUILD_TAG}"
                    currentBuild.displayName = "#${env.BUILD_NUMBER} ${env.TYPE} ${env.VERSION}"
                }
                bat 'if exist reports rmdir /s /q reports'
                bat 'mkdir reports'
                bat 'echo version=%VERSION% type=%TYPE% commit=%COMMIT% nginx=%NGINX% > reports\\version.txt'
                bat 'docker network create %NET%'
            }
        }

        stage('Build') {
            steps {
                script {
                    eachNginx { n ->
                        run("docker build --build-arg NGINX_VERSION=${n} --build-arg APP_VERSION=${env.VERSION} -t task-manager-web:${env.VERSION}-nginx${n} .", "reports\\build-nginx${n}.log")
                    }
                }
            }
        }

        stage('Run Docker') {
            steps {
                script {
                    eachNginx { n ->
                        bat "docker run -d --name app-${env.BUILD_TAG}-${n} --network ${env.NET} task-manager-web:${env.VERSION}-nginx${n}"
                    }
                }
            }
        }

        stage('Smoke Test') {
            steps {
                script {
                    eachNginx { n ->
                        run("type tests\\smoke_test.sh | docker run --rm -i --network ${env.NET} --entrypoint sh curlimages/curl -c \"tr -d '\\r' | sh -s http://app-${env.BUILD_TAG}-${n}\"", "reports\\smoke-nginx${n}.txt")
                    }
                }
            }
        }

        stage('Archive Artifacts') {
            steps {
                archiveArtifacts artifacts: 'reports/**'
            }
        }
    }

    post {
        always {
            script {
                def result = currentBuild.currentResult == 'SUCCESS' ? 'PASSED' : 'FAILED'
                writeFile file: 'reports/pipeline_report.txt', text: "Pipeline : ${env.TYPE}\r\nVersion : ${env.VERSION}\r\nCommit : ${env.COMMIT}\r\nResultat : ${result}\r\n"
                if (env.NGINX) {
                    for (n in env.NGINX.split(',')) {
                        bat "docker rm -f app-${env.BUILD_TAG}-${n} || exit /b 0"
                    }
                    bat "docker network rm ${env.NET} || exit /b 0"
                }
            }
            archiveArtifacts artifacts: 'reports/**', allowEmptyArchive: true
        }
    }
}
