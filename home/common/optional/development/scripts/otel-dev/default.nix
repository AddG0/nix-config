# otel-dev: runs a Node, JVM or Python dev command with OpenTelemetry auto-instrumentation to the local collector; logic in otel-dev.sh.
{
  lib,
  runCommand,
  python3,
  coreutils,
  gnugrep,
  gnused,
  gawk,
  findutils,
  opentelemetry-node,
  opentelemetry-javaagent,
  opentelemetry-method-args,
  writeShellApplication,
}: let
  # Derives OTEL_INSTRUMENTATION_METHODS_INCLUDE from compiled classes so the app's own methods get spans; javap comes from the project's JDK.
  otelJavaMethods = writeShellApplication {
    name = "otel-java-methods";
    runtimeInputs = [coreutils gnugrep gnused gawk findutils];
    text = builtins.readFile ./otel-java-methods.sh;
  };
  # OTLP/HTTP, not gRPC: compiled grpcio breaks across interpreter versions.
  otelPython = python3.withPackages (ps:
    with ps; [
      opentelemetry-distro
      opentelemetry-exporter-otlp-proto-http
      opentelemetry-instrumentation-asgi
      opentelemetry-instrumentation-wsgi
      opentelemetry-instrumentation-dbapi
      opentelemetry-instrumentation-django
      opentelemetry-instrumentation-fastapi
      opentelemetry-instrumentation-flask
      opentelemetry-instrumentation-httpx
      opentelemetry-instrumentation-logging
      opentelemetry-instrumentation-psycopg2
      opentelemetry-instrumentation-redis
      opentelemetry-instrumentation-requests
      opentelemetry-instrumentation-sqlalchemy
      opentelemetry-instrumentation-sqlite3
      opentelemetry-instrumentation-urllib3
      opentelemetry-instrumentation-celery
      # No system-metrics (compiled psutil); pure chardet spares requests the compiled charset-normalizer.
      chardet
    ]);
  otelPythonSite = "${otelPython}/${python3.sitePackages}";
  # Allowlist: PYTHONPATH outranks the app venv, so anything else would shadow the app's own libs.
  otelPythonKeep = [
    "opentelemetry"
    "sitecustomize.py"
    "deprecated"
    "Deprecated"
    "wrapt"
    "importlib_metadata"
    "zipp"
    "packaging"
    "typing_extensions"
    "google"
    "protobuf"
    "googleapis_common_protos"
    "six"
    "toml"
    "setuptools"
    "pkg_resources"
    "_distutils_hack"
    "_sysconfigdata"
    "requests" # imported by the OTLP/HTTP exporter
    "urllib3"
    "certifi"
    "idna"
    "chardet"
  ];
  otelPythonPath = runCommand "otel-python-path" {} ''
    mkdir -p "$out"
    cd "${otelPythonSite}"
    shopt -s nullglob
    for prefix in ${lib.escapeShellArgs otelPythonKeep}; do
      for entry in "$prefix"*; do
        # -fn so overlapping prefixes (google vs googleapis_*) relink instead of
        # descending into an already-linked dir.
        ln -sfn "${otelPythonSite}/$entry" "$out/$entry"
      done
    done
  '';
in
  writeShellApplication {
    name = "otel-dev";
    runtimeInputs = [coreutils];
    text =
      ''
        OTEL_NODE_BUNDLE="${opentelemetry-node}/lib/node_modules"
        OTEL_NODE_REGISTER="${opentelemetry-node}/lib/register.js"
        OTEL_JAVAAGENT_JAR="${opentelemetry-javaagent}/share/java/opentelemetry-javaagent.jar"
        OTEL_METHOD_ARGS_JAR="${opentelemetry-method-args}/share/java/opentelemetry-method-args.jar"
        OTEL_JAVA_METHODS_GEN="${otelJavaMethods}/bin/otel-java-methods"
        OTEL_PYTHON_AUTO="${otelPythonPath}/opentelemetry/instrumentation/auto_instrumentation"
        OTEL_PYTHON_SITE="${otelPythonPath}"
      ''
      + builtins.readFile ./otel-dev.sh;
  }
