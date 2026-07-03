AppReopen License Server 1.0.0
Platform: appreopen-license-server-macos-universal-v1.0.0

Quick start:
  1. Put Ed25519 private key at keys/private.pem
  2. ./generate-code 1          # create activation code
  3. ./license-server           # listen on :8787

Environment:
  PORT=8787
  APPREOPEN_SERVER_ROOT=<dir containing keys/ and data/>

