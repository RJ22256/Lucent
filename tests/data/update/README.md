Test fixtures for signed updates (tests/unit/UpdateVerifyTests.cpp). `test-only-public.pem` is the public
half of a throwaway RSA-3072 key made only for this test; its private half was deleted after signing
`SHA256SUMS.txt` with OpenSSL (RSA-PSS, SHA-256, 32-byte salt), exactly as `scripts/release/publish.sh`
signs a release. It has nothing to do with the real release key.

Lucent (2026-12-06): the three stand-ins in `Lucent-9.9.9-win64.zip` were made again under Lucent's names
(`Install-Lucent.ps1`, `Install-Lucent.cmd`, `Lucent-files/Lucent.exe`), so the zip, its SHA-256, the checksum
list, the throwaway key and the signature are all new. The test's expected SHA-256 changed with them.
