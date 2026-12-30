{
  lib,
  fetchPypi,
  python3Packages,
}:

let
  # small libraries missing from nixpkgs, none ships tests in its sdist
  mkPypi =
    {
      pname,
      version,
      hash,
      module,
      sdistName ? pname,
      license ? lib.licenses.mit,
      build-system ? [ python3Packages.setuptools ],
      ...
    }@args:
    python3Packages.buildPythonPackage (
      {
        inherit pname version build-system;
        pyproject = true;
        src = fetchPypi {
          pname = sdistName;
          inherit version hash;
        };
        pythonImportsCheck = [ module ];
        meta = { inherit license; };
      }
      // removeAttrs args [
        "pname"
        "version"
        "hash"
        "module"
        "sdistName"
        "license"
        "build-system"
      ]
    );

  # 4.0 dropped the CSP_* settings and the @csp(SANDBOX=...) decorator used by label-studio
  django-csp = mkPypi {
    pname = "django-csp";
    sdistName = "django_csp";
    version = "3.7";
    hash = "sha256-Ae2gKtPxAmHHQTHNwLWmpit8etT9AX+++3oUd24Klyc=";
    module = "csp";
    license = lib.licenses.bsd3;
    dependencies = [ python3Packages.django ];
  };

  django-migration-linter = mkPypi {
    pname = "django-migration-linter";
    sdistName = "django_migration_linter";
    version = "7.0.0";
    hash = "sha256-5lmqwvxfckG8TloI6A63ZENdqffMfRJpvYQiL1VQuiI=";
    module = "django_migration_linter";
    license = lib.licenses.asl20;
    dependencies = with python3Packages; [
      appdirs
      django
    ];
  };

  django-ranged-fileresponse = mkPypi {
    pname = "django-ranged-fileresponse";
    version = "0.1.2";
    hash = "sha256-r6/BsLur/oRX6QPgYTnxsYuaGVGoCjdFN0m4r9WmOnM=";
    module = "ranged_fileresponse";
    dependencies = [ python3Packages.django ];
  };

  django-user-agents = mkPypi {
    pname = "django-user-agents";
    sdistName = "django-user_agents";
    version = "0.4.0";
    hash = "sha256-zaiuIUbO4w5oZ6B5Q/VuzFcLQ5HXJatTCZAaiz5KNRQ=";
    module = "django_user_agents";
    dependencies = with python3Packages; [
      django
      user-agents
    ];
  };

  drf-dynamic-fields = mkPypi {
    pname = "drf-dynamic-fields";
    sdistName = "drf_dynamic_fields";
    version = "0.3.0";
    hash = "sha256-JF7tQWZJdkUbUaubWa8XlpKrbY7iYKa4WsLUTSsG9bQ=";
    module = "drf_dynamic_fields";
    dependencies = [ python3Packages.djangorestframework ];
  };

  drf-generators = mkPypi {
    pname = "drf-generators";
    version = "0.3.0";
    hash = "sha256-mCTc8UfhixM27EHA6QXUUpCyKGLWLufxssQMfHVDXnc=";
    module = "drf_generators";
    dependencies = [ python3Packages.djangorestframework ];
  };

  jsf = mkPypi {
    pname = "jsf";
    version = "0.11.2";
    hash = "sha256-BwVbNjKB04zocaklagBYfYRygCxRCHIaf+WIRGUQS10=";
    module = "jsf";
    dependencies = with python3Packages; [
      faker
      jsonschema
      pydantic
      requests # smart-open[http]
      rstr
      smart-open
      typing-extensions
    ];
  };

  launchdarkly-server-sdk = mkPypi {
    pname = "launchdarkly-server-sdk";
    version = "8.2.1";
    hash = "sha256-lK29UvY1rS8ai0qDXLvkzneRmmkVE2swPqyj4qVJA74=";
    module = "ldclient";
    license = lib.licenses.asl20;
    dependencies = with python3Packages; [
      certifi
      expiringdict
      pyrfc3339
      semver
      urllib3
    ];
  };

  pyboxen = mkPypi {
    pname = "pyboxen";
    version = "1.3.0";
    hash = "sha256-8S5sZWdp+daqHdXRFoimLtEtqdzr+iKiQhA8YQEwuUg=";
    module = "pyboxen";
    build-system = [ python3Packages.poetry-core ];
    dependencies = [ python3Packages.rich ];
  };

  # label-studio pins the exact version, bump them together
  label-studio-sdk = mkPypi {
    pname = "label-studio-sdk";
    sdistName = "label_studio_sdk";
    version = "2.1.2";
    hash = "sha256-RPGzS+Il4wvQp2rv7PeioinO5jmEO19O8YjVha3LQGk=";
    module = "label_studio_sdk";
    build-system = [ python3Packages.poetry-core ];
    license = lib.licenses.asl20;
    pythonRelaxDeps = true;
    dependencies = with python3Packages; [
      appdirs
      datamodel-code-generator
      doclang
      httpx
      ijson
      jsf
      jsonschema
      lxml
      nltk
      numpy
      opencv-python-headless
      pandas
      pillow
      pydantic
      pydantic-core
      pyjwt
      requests
      requests-mock
      typer
      typing-extensions
      ujson
      urllib3
      watchfiles
      xmljson
    ];
  };
in
python3Packages.buildPythonApplication rec {
  pname = "label-studio";
  version = "1.23.2";
  pyproject = true;

  # unlike the git repository, the sdist contains the prebuilt frontend
  src = fetchPypi {
    pname = "label_studio";
    inherit version;
    hash = "sha256-kEJnLTDncy8mD03gznURNdXaHB4+pn7ZDf1K8gVtasg=";
  };

  # the dummy signature of truncated tokens must be canonical base64url since pyjwt 2.14,
  # else revoking an API token fails with a 404
  postPatch = ''
    substituteInPlace label_studio/jwt_auth/models.py \
      --replace-fail "('x' * 43)" "('A' * 43)"
  '';

  build-system = [ python3Packages.poetry-core ];

  # upstream pins nearly everything to exact (old) versions
  pythonRelaxDeps = true;

  # never imported
  pythonRemoveDeps = [
    "attr"
    "openai"
  ];

  dependencies =
    with python3Packages;
    [
      appdirs
      attrs
      azure-storage-blob
      bleach
      boto3
      botocore
      colorama
      cryptography
      defusedxml
      django
      django-annoying
      django-cors-headers
      django-debug-toolbar
      django-environ
      django-extensions
      django-filter
      django-rq
      django-storages
      djangorestframework
      djangorestframework-simplejwt
      drf-flex-fields
      drf-spectacular
      google-cloud-logging
      google-cloud-storage
      ijson
      lxml
      lxml-html-clean
      numpy
      ordered-set
      pandas
      psycopg
      pyarrow
      pydantic
      python-dateutil
      python-json-logger
      pytz
      pyyaml
      redis
      requests
      rq
      rules
      sentry-sdk
      setuptools
      tldextract
      ujson
      uuid-utils
      wheel
      xmljson
    ]
    ++ [
      django-csp
      django-migration-linter
      django-ranged-fileresponse
      django-user-agents
      drf-dynamic-fields
      drf-generators
      label-studio-sdk
      launchdarkly-server-sdk
      pyboxen
    ];

  # loads the whole django app, to catch incompatible dependencies
  doInstallCheck = true;
  installCheckPhase = ''
    runHook preInstallCheck
    HOME="$TMPDIR" LATEST_VERSION_CHECK=false COLLECT_ANALYTICS=false \
      "$out/bin/label-studio" version | grep -F "${version}"
    runHook postInstallCheck
  '';

  passthru = { inherit label-studio-sdk; };

  meta = {
    description = "Multi-type data labeling and annotation tool with standardized output format";
    homepage = "https://labelstud.io/";
    changelog = "https://github.com/HumanSignal/label-studio/releases/tag/${version}";
    license = lib.licenses.asl20;
    maintainers = with lib.maintainers; [ teto ];
    mainProgram = "label-studio";
  };
}
