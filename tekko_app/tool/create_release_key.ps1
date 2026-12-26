# Purpose: create the Android release signing key once. The password is typed here
# and saved only in android/key.properties, which Git ignores.
$ErrorActionPreference = 'Stop'

$alias = 'tekko'
$store = Join-Path $HOME '.keys\tekko-release.jks'
$properties = Join-Path $PSScriptRoot '..\android\key.properties'
if ((Test-Path $store) -or (Test-Path $properties)) {
    throw "A release key or key.properties already exists. Replacing it would stop updates to installed copies."
}

$keytool = @(
    (Get-Command keytool -ErrorAction SilentlyContinue).Source
    if ($env:JAVA_HOME) { Join-Path $env:JAVA_HOME 'bin\keytool.exe' }
    'E:\Programs\Android Studio\jbr\bin\keytool.exe'
    "$env:ProgramFiles\Android\Android Studio\jbr\bin\keytool.exe"
) | Where-Object { $_ -and (Test-Path $_) } | Select-Object -First 1
if (-not $keytool) { throw 'keytool was not found. Set JAVA_HOME to a JDK.' }

function Read-Password($prompt) {
    $secure = Read-Host $prompt -AsSecureString
    [System.Net.NetworkCredential]::new('', $secure).Password
}

do {
    $password = Read-Password 'New key password (8 or more letters, digits or symbols)'
    $again = Read-Password 'Type it again'
    $isValid = $password -cmatch '^[!-~]{8,}$' -and $password -ceq $again
    if (-not $isValid) { Write-Host 'Too short, has spaces, or the two do not match. Try again.' }
} until ($isValid)

New-Item -ItemType Directory -Force (Split-Path $store) | Out-Null
$env:TEKKO_KEY_PASSWORD = $password
try {
    & $keytool -genkeypair -keystore $store -storetype PKCS12 -alias $alias `
        -keyalg RSA -keysize 4096 -validity 10000 -dname 'CN=Tekko' `
        '-storepass:env' TEKKO_KEY_PASSWORD '-keypass:env' TEKKO_KEY_PASSWORD
    if ($LASTEXITCODE -ne 0) { throw 'keytool could not create the key.' }
} finally {
    Remove-Item Env:TEKKO_KEY_PASSWORD
}

$escaped = $password.Replace('\', '\\')
@(
    "storeFile=$($store.Replace('\', '/'))"
    "storePassword=$escaped"
    "keyAlias=$alias"
    "keyPassword=$escaped"
) | Set-Content -Path $properties -Encoding ascii

Write-Host "Key created: $store"
Write-Host 'Keep a copy of that file and the password somewhere safe.'
